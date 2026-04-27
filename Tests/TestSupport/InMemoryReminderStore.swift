import Foundation
import RemindCore

public actor InMemoryReminderStore: ReminderStoring {
  private var _lists: [ReminderList]
  private var _reminders: [ReminderItem]
  private var _authStatus: RemindersAuthorizationStatus
  private var _defaultListName: String?

  public init(
    lists: [ReminderList] = [],
    reminders: [ReminderItem] = [],
    authorizationStatus: RemindersAuthorizationStatus = .fullAccess,
    defaultListName: String? = nil
  ) {
    self._lists = lists
    self._reminders = reminders
    self._authStatus = authorizationStatus
    self._defaultListName = defaultListName
  }

  public func requestAccess() async throws {
    switch _authStatus {
    case .fullAccess:
      break
    case .writeOnly:
      throw RemindCoreError.writeOnlyAccess
    case .denied, .restricted, .notDetermined:
      throw RemindCoreError.accessDenied
    }
  }

  public func authorizationStatus() -> RemindersAuthorizationStatus {
    _authStatus
  }

  public func requestAuthorization() async throws -> RemindersAuthorizationStatus {
    if _authStatus == .notDetermined {
      _authStatus = .fullAccess
    }
    return _authStatus
  }

  public func lists() async -> [ReminderList] {
    _lists
  }

  public func defaultListName() -> String? {
    _defaultListName
  }

  public func reminders(in listName: String?) async throws -> [ReminderItem] {
    if let listName {
      guard _lists.contains(where: { $0.title == listName }) else {
        throw RemindCoreError.listNotFound(listName)
      }
      return _reminders.filter { $0.listName == listName }
    }
    return _reminders
  }

  public func createList(name: String) async throws -> ReminderList {
    let list = ReminderList(id: UUID().uuidString, title: name)
    _lists.append(list)
    return list
  }

  public func renameList(oldName: String, newName: String) async throws {
    guard let index = _lists.firstIndex(where: { $0.title == oldName }) else {
      throw RemindCoreError.listNotFound(oldName)
    }
    let old = _lists[index]
    _lists[index] = ReminderList(id: old.id, title: newName)
    _reminders = _reminders.map { reminder in
      guard reminder.listName == oldName else { return reminder }
      return ReminderItem(
        id: reminder.id,
        title: reminder.title,
        notes: reminder.notes,
        isCompleted: reminder.isCompleted,
        completionDate: reminder.completionDate,
        priority: reminder.priority,
        dueDate: reminder.dueDate,
        recurrenceRule: reminder.recurrenceRule,
        listID: reminder.listID,
        listName: newName
      )
    }
  }

  public func deleteList(name: String) async throws {
    guard let index = _lists.firstIndex(where: { $0.title == name }) else {
      throw RemindCoreError.listNotFound(name)
    }
    let listID = _lists[index].id
    _lists.remove(at: index)
    _reminders.removeAll { $0.listID == listID }
  }

  public func createReminder(_ draft: ReminderDraft, listName: String) async throws -> ReminderItem {
    guard let list = _lists.first(where: { $0.title == listName }) else {
      throw RemindCoreError.listNotFound(listName)
    }
    let item = ReminderItem(
      id: UUID().uuidString,
      title: draft.title,
      notes: draft.notes,
      isCompleted: false,
      completionDate: nil,
      priority: draft.priority,
      dueDate: draft.dueDate,
      recurrenceRule: draft.recurrenceRule,
      listID: list.id,
      listName: list.title
    )
    _reminders.append(item)
    return item
  }

  public func updateReminder(id: String, update: ReminderUpdate) async throws -> ReminderItem {
    guard let index = _reminders.firstIndex(where: { $0.id == id }) else {
      throw RemindCoreError.reminderNotFound(id)
    }
    let old = _reminders[index]

    var newListID = old.listID
    var newListName = old.listName
    if let listName = update.listName {
      guard let list = _lists.first(where: { $0.title == listName }) else {
        throw RemindCoreError.listNotFound(listName)
      }
      newListID = list.id
      newListName = list.title
    }

    let newDueDate: Date?
    switch update.dueDate {
    case .unchanged: newDueDate = old.dueDate
    case .set(let date): newDueDate = date
    case .clear: newDueDate = nil
    }

    let newCompleted = update.isCompleted ?? old.isCompleted

    let newRecurrence: RecurrenceRule?
    switch update.recurrenceRule {
    case .unchanged: newRecurrence = old.recurrenceRule
    case .set(let rule): newRecurrence = rule
    case .clear: newRecurrence = nil
    }

    let updated = ReminderItem(
      id: old.id,
      title: update.title ?? old.title,
      notes: update.notes ?? old.notes,
      isCompleted: newCompleted,
      completionDate: newCompleted && !old.isCompleted ? Date() : old.completionDate,
      priority: update.priority ?? old.priority,
      dueDate: newDueDate,
      recurrenceRule: newRecurrence,
      listID: newListID,
      listName: newListName
    )
    _reminders[index] = updated
    return updated
  }

  public func completeReminders(ids: [String]) async throws -> [ReminderItem] {
    var completed: [ReminderItem] = []
    for id in ids {
      guard let index = _reminders.firstIndex(where: { $0.id == id }) else {
        throw RemindCoreError.reminderNotFound(id)
      }
      let old = _reminders[index]
      let updated = ReminderItem(
        id: old.id,
        title: old.title,
        notes: old.notes,
        isCompleted: true,
        completionDate: Date(),
        priority: old.priority,
        dueDate: old.dueDate,
        recurrenceRule: old.recurrenceRule,
        listID: old.listID,
        listName: old.listName
      )
      _reminders[index] = updated
      completed.append(updated)
    }
    return completed
  }

  public func deleteReminders(ids: [String]) async throws {
    for id in ids {
      guard _reminders.contains(where: { $0.id == id }) else {
        throw RemindCoreError.reminderNotFound(id)
      }
      _reminders.removeAll { $0.id == id }
    }
  }
}
