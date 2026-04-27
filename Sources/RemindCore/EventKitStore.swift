import EventKit
import Foundation

public actor RemindersStore: ReminderStoring {
  private let eventStore = EKEventStore()
  private let calendar: Calendar

  public init(calendar: Calendar = .current) {
    self.calendar = calendar
  }

  public func requestAccess() async throws {
    let status = try await requestAuthorization()
    switch status {
    case .fullAccess:
      break
    case .writeOnly:
      throw RemindCoreError.writeOnlyAccess
    case .denied, .restricted, .notDetermined:
      throw RemindCoreError.accessDenied
    }
  }

  public func authorizationStatus() -> RemindersAuthorizationStatus {
    RemindersAuthorizationStatus(eventKitStatus: EKEventStore.authorizationStatus(for: .reminder))
  }

  public func requestAuthorization() async throws -> RemindersAuthorizationStatus {
    let status = authorizationStatus()
    guard status == .notDetermined else { return status }
    let granted = try await requestFullAccess()
    return granted ? .fullAccess : .denied
  }

  public func lists() async -> [ReminderList] {
    eventStore.calendars(for: .reminder).map { calendar in
      ReminderList(id: calendar.calendarIdentifier, title: calendar.title)
    }
  }

  public func defaultListName() -> String? {
    eventStore.defaultCalendarForNewReminders()?.title
  }

  public func reminders(in listName: String? = nil) async throws -> [ReminderItem] {
    let calendars: [EKCalendar]
    if let listName {
      calendars = eventStore.calendars(for: .reminder).filter { $0.title == listName }
      if calendars.isEmpty {
        throw RemindCoreError.listNotFound(listName)
      }
    } else {
      calendars = eventStore.calendars(for: .reminder)
    }

    return await fetchReminders(in: calendars)
  }

  public func createList(name: String) async throws -> ReminderList {
    let list = EKCalendar(for: .reminder, eventStore: eventStore)
    list.title = name
    guard let source = eventStore.defaultCalendarForNewReminders()?.source else {
      throw RemindCoreError.operationFailed("Unable to determine default reminder source")
    }
    list.source = source
    try eventStore.saveCalendar(list, commit: true)
    return ReminderList(id: list.calendarIdentifier, title: list.title)
  }

  public func renameList(oldName: String, newName: String) async throws {
    let calendar = try calendar(named: oldName)
    guard calendar.allowsContentModifications else {
      throw RemindCoreError.operationFailed("Cannot modify system list")
    }
    calendar.title = newName
    try eventStore.saveCalendar(calendar, commit: true)
  }

  public func deleteList(name: String) async throws {
    let calendar = try calendar(named: name)
    guard calendar.allowsContentModifications else {
      throw RemindCoreError.operationFailed("Cannot delete system list")
    }
    try eventStore.removeCalendar(calendar, commit: true)
  }

  public func createReminder(_ draft: ReminderDraft, listName: String) async throws -> ReminderItem {
    let calendar = try calendar(named: listName)
    let reminder = EKReminder(eventStore: eventStore)
    reminder.title = draft.title
    reminder.notes = draft.notes
    reminder.calendar = calendar
    reminder.priority = draft.priority.eventKitValue
    if let dueDate = draft.dueDate {
      reminder.dueDateComponents = calendarComponents(from: dueDate)
    }
    if let rule = draft.recurrenceRule {
      reminder.recurrenceRules = [ekRecurrenceRule(from: rule)]
    }
    try eventStore.save(reminder, commit: true)
    return item(from: reminder)
  }

  public func updateReminder(id: String, update: ReminderUpdate) async throws -> ReminderItem {
    let reminder = try reminder(withID: id)

    if let title = update.title {
      reminder.title = title
    }
    if let notes = update.notes {
      reminder.notes = notes
    }
    switch update.dueDate {
    case .set(let dueDate):
      reminder.dueDateComponents = calendarComponents(from: dueDate)
    case .clear:
      reminder.dueDateComponents = nil
    case .unchanged:
      break
    }
    if let priority = update.priority {
      reminder.priority = priority.eventKitValue
    }
    if let listName = update.listName {
      reminder.calendar = try calendar(named: listName)
    }
    if let isCompleted = update.isCompleted {
      reminder.isCompleted = isCompleted
    }
    switch update.recurrenceRule {
    case .unchanged:
      break
    case .set(let rule):
      reminder.recurrenceRules = [ekRecurrenceRule(from: rule)]
    case .clear:
      reminder.recurrenceRules = nil
    }

    try eventStore.save(reminder, commit: true)

    return item(from: reminder)
  }

  public func completeReminders(ids: [String]) async throws -> [ReminderItem] {
    var updated: [ReminderItem] = []
    for id in ids {
      let reminder = try reminder(withID: id)
      reminder.isCompleted = true
      try eventStore.save(reminder, commit: false)
      updated.append(item(from: reminder))
    }
    try eventStore.commit()
    return updated
  }

  public func deleteReminders(ids: [String]) async throws {
    for id in ids {
      let reminder = try reminder(withID: id)
      try eventStore.remove(reminder, commit: false)
    }
    try eventStore.commit()
  }

  private func requestFullAccess() async throws -> Bool {
    try await eventStore.requestFullAccessToReminders()
  }

  private func fetchReminders(in calendars: [EKCalendar]) async -> [ReminderItem] {
    struct ReminderData: Sendable {
      let id: String
      let title: String
      let notes: String?
      let isCompleted: Bool
      let completionDate: Date?
      let priority: Int
      let dueDateComponents: DateComponents?
      let recurrenceFrequency: Int?
      let recurrenceInterval: Int?
      let recurrenceEnd: Date?
      let listID: String
      let listName: String
    }

    let reminderData = await withCheckedContinuation { (continuation: CheckedContinuation<[ReminderData], Never>) in
      let predicate = eventStore.predicateForReminders(in: calendars)
      eventStore.fetchReminders(matching: predicate) { reminders in
        let data = (reminders ?? []).map { reminder in
          let ekRule = reminder.recurrenceRules?.first
          return ReminderData(
            id: reminder.calendarItemIdentifier,
            title: reminder.title ?? "",
            notes: reminder.notes,
            isCompleted: reminder.isCompleted,
            completionDate: reminder.completionDate,
            priority: Int(reminder.priority),
            dueDateComponents: reminder.dueDateComponents,
            recurrenceFrequency: ekRule.map { $0.frequency.rawValue },
            recurrenceInterval: ekRule.map { $0.interval },
            recurrenceEnd: ekRule?.recurrenceEnd?.endDate,
            listID: reminder.calendar.calendarIdentifier,
            listName: reminder.calendar.title
          )
        }
        continuation.resume(returning: data)
      }
    }

    return reminderData.map { data in
      let recurrenceRule = data.recurrenceFrequency.flatMap { freq in
        RecurrenceRule(
          eventKitFrequencyRawValue: freq,
          interval: data.recurrenceInterval ?? 1,
          end: data.recurrenceEnd
        )
      }
      return ReminderItem(
        id: data.id,
        title: data.title,
        notes: data.notes,
        isCompleted: data.isCompleted,
        completionDate: data.completionDate,
        priority: ReminderPriority(eventKitValue: data.priority),
        dueDate: date(from: data.dueDateComponents),
        recurrenceRule: recurrenceRule,
        listID: data.listID,
        listName: data.listName
      )
    }
  }

  private func reminder(withID id: String) throws -> EKReminder {
    guard let item = eventStore.calendarItem(withIdentifier: id) as? EKReminder else {
      throw RemindCoreError.reminderNotFound(id)
    }
    return item
  }

  private func calendar(named name: String) throws -> EKCalendar {
    let calendars = eventStore.calendars(for: .reminder).filter { $0.title == name }
    guard let calendar = calendars.first else {
      throw RemindCoreError.listNotFound(name)
    }
    return calendar
  }

  private func calendarComponents(from date: Date) -> DateComponents {
    calendar.dateComponents([.year, .month, .day, .hour, .minute], from: date)
  }

  private func date(from components: DateComponents?) -> Date? {
    guard let components else { return nil }
    return calendar.date(from: components)
  }

  private func item(from reminder: EKReminder) -> ReminderItem {
    let ekRule = reminder.recurrenceRules?.first
    let recurrenceRule = ekRule.flatMap {
      RecurrenceRule(
        eventKitFrequencyRawValue: $0.frequency.rawValue,
        interval: $0.interval,
        end: $0.recurrenceEnd?.endDate
      )
    }
    return ReminderItem(
      id: reminder.calendarItemIdentifier,
      title: reminder.title ?? "",
      notes: reminder.notes,
      isCompleted: reminder.isCompleted,
      completionDate: reminder.completionDate,
      priority: ReminderPriority(eventKitValue: Int(reminder.priority)),
      dueDate: date(from: reminder.dueDateComponents),
      recurrenceRule: recurrenceRule,
      listID: reminder.calendar.calendarIdentifier,
      listName: reminder.calendar.title
    )
  }

  private func ekRecurrenceRule(from rule: RecurrenceRule) -> EKRecurrenceRule {
    let frequency = EKRecurrenceFrequency(rawValue: rule.frequency.eventKitRawValue) ?? .daily
    let end = rule.end.map { EKRecurrenceEnd(end: $0) }
    return EKRecurrenceRule(
      recurrenceWith: frequency,
      interval: rule.interval,
      end: end
    )
  }
}
