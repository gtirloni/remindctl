import Foundation
import RemindCore
import TestSupport
import Testing

@Suite("InMemoryReminderStore")
struct InMemoryReminderStoreTests {

  private func makeStore(
    lists: [ReminderList] = [],
    reminders: [ReminderItem] = [],
    authorizationStatus: RemindersAuthorizationStatus = .fullAccess,
    defaultListName: String? = nil
  ) -> any ReminderStoring {
    InMemoryReminderStore(
      lists: lists,
      reminders: reminders,
      authorizationStatus: authorizationStatus,
      defaultListName: defaultListName
    )
  }

  private static let workList = ReminderList(id: "list-1", title: "Work")
  private static let personalList = ReminderList(id: "list-2", title: "Personal")

  private static func reminder(
    id: String = UUID().uuidString,
    title: String,
    listID: String = "list-1",
    listName: String = "Work",
    isCompleted: Bool = false,
    dueDate: Date? = nil,
    priority: ReminderPriority = .none
  ) -> ReminderItem {
    ReminderItem(
      id: id,
      title: title,
      notes: nil,
      isCompleted: isCompleted,
      completionDate: nil,
      priority: priority,
      dueDate: dueDate,
      listID: listID,
      listName: listName
    )
  }

  // MARK: - Authorization

  @Test func requestAccessSucceedsWithFullAccess() async throws {
    let store = makeStore()
    try await store.requestAccess()
  }

  @Test func requestAccessThrowsWhenDenied() async {
    let store = makeStore(authorizationStatus: .denied)
    await #expect(throws: RemindCoreError.accessDenied) {
      try await store.requestAccess()
    }
  }

  @Test func requestAccessThrowsForWriteOnly() async {
    let store = makeStore(authorizationStatus: .writeOnly)
    await #expect(throws: RemindCoreError.writeOnlyAccess) {
      try await store.requestAccess()
    }
  }

  @Test func requestAuthorizationGrantsAccessFromNotDetermined() async throws {
    let store = makeStore(authorizationStatus: .notDetermined)
    let status = try await store.requestAuthorization()
    #expect(status == .fullAccess)
  }

  @Test func requestAuthorizationReturnsCurrentIfAlreadyDetermined() async throws {
    let store = makeStore(authorizationStatus: .denied)
    let status = try await store.requestAuthorization()
    #expect(status == .denied)
  }

  @Test func authorizationStatusReturnsConfiguredValue() async {
    let store = makeStore(authorizationStatus: .restricted)
    let status = await store.authorizationStatus()
    #expect(status == .restricted)
  }

  // MARK: - Lists

  @Test func listsReturnsConfiguredLists() async {
    let store = makeStore(lists: [Self.workList, Self.personalList])
    let lists = await store.lists()
    #expect(lists.count == 2)
    #expect(lists.map(\.title).sorted() == ["Personal", "Work"])
  }

  @Test func defaultListNameReturnsConfiguredValue() async {
    let store = makeStore(defaultListName: "Work")
    let name = await store.defaultListName()
    #expect(name == "Work")
  }

  @Test func createListAddsNewList() async throws {
    let store = makeStore()
    let list = try await store.createList(name: "Projects")
    #expect(list.title == "Projects")
    #expect(!list.id.isEmpty)

    let lists = await store.lists()
    #expect(lists.count == 1)
    #expect(lists[0].title == "Projects")
  }

  @Test func renameListUpdatesTitle() async throws {
    let store = makeStore(lists: [Self.workList])
    try await store.renameList(oldName: "Work", newName: "Office")
    let lists = await store.lists()
    #expect(lists[0].title == "Office")
  }

  @Test func renameListUpdatesRemindersListName() async throws {
    let r = Self.reminder(title: "Task", listID: "list-1", listName: "Work")
    let store = makeStore(lists: [Self.workList], reminders: [r])
    try await store.renameList(oldName: "Work", newName: "Office")
    let reminders = try await store.reminders(in: String?.none)
    #expect(reminders[0].listName == "Office")
  }

  @Test func renameListThrowsForMissingList() async {
    let store = makeStore()
    await #expect(throws: RemindCoreError.listNotFound("Nope")) {
      try await store.renameList(oldName: "Nope", newName: "Whatever")
    }
  }

  @Test func deleteListRemovesListAndReminders() async throws {
    let r = Self.reminder(title: "Task", listID: "list-1", listName: "Work")
    let store = makeStore(lists: [Self.workList, Self.personalList], reminders: [r])
    try await store.deleteList(name: "Work")

    let lists = await store.lists()
    #expect(lists.count == 1)
    #expect(lists[0].title == "Personal")

    let reminders = try await store.reminders(in: String?.none)
    #expect(reminders.isEmpty)
  }

  // MARK: - Reminders CRUD

  @Test func remindersReturnsAll() async throws {
    let r1 = Self.reminder(title: "A", listName: "Work")
    let r2 = Self.reminder(title: "B", listID: "list-2", listName: "Personal")
    let store = makeStore(lists: [Self.workList, Self.personalList], reminders: [r1, r2])

    let all = try await store.reminders(in: String?.none)
    #expect(all.count == 2)
  }

  @Test func remindersFiltersbyList() async throws {
    let r1 = Self.reminder(title: "A", listID: "list-1", listName: "Work")
    let r2 = Self.reminder(title: "B", listID: "list-2", listName: "Personal")
    let store = makeStore(lists: [Self.workList, Self.personalList], reminders: [r1, r2])

    let work = try await store.reminders(in: "Work")
    #expect(work.count == 1)
    #expect(work[0].title == "A")
  }

  @Test func remindersThrowsForMissingList() async {
    let store = makeStore()
    await #expect(throws: RemindCoreError.listNotFound("Nope")) {
      try await store.reminders(in: "Nope")
    }
  }

  @Test func createReminderAddsToStore() async throws {
    let store = makeStore(lists: [Self.workList])
    let draft = ReminderDraft(title: "Buy milk", notes: "2%", dueDate: nil, priority: .low)
    let created = try await store.createReminder(draft, listName: "Work")

    #expect(created.title == "Buy milk")
    #expect(created.notes == "2%")
    #expect(created.priority == .low)
    #expect(!created.isCompleted)
    #expect(created.listName == "Work")

    let all = try await store.reminders(in: String?.none)
    #expect(all.count == 1)
  }

  @Test func createReminderThrowsForMissingList() async {
    let store = makeStore()
    let draft = ReminderDraft(title: "Task", notes: nil, dueDate: nil, priority: .none)
    await #expect(throws: RemindCoreError.listNotFound("Ghost")) {
      try await store.createReminder(draft, listName: "Ghost")
    }
  }

  @Test func updateReminderChangesFields() async throws {
    let r = Self.reminder(id: "r-1", title: "Old", listID: "list-1", listName: "Work")
    let store = makeStore(lists: [Self.workList], reminders: [r])

    let dueDate = Date()
    let update = ReminderUpdate(
      title: "New",
      notes: "Updated notes",
      dueDate: .set(dueDate),
      priority: .high
    )
    let updated = try await store.updateReminder(id: "r-1", update: update)

    #expect(updated.title == "New")
    #expect(updated.notes == "Updated notes")
    #expect(updated.priority == .high)
    #expect(updated.dueDate != nil)
  }

  @Test func updateReminderClearsDueDate() async throws {
    let r = Self.reminder(id: "r-1", title: "Task", dueDate: Date())
    let store = makeStore(lists: [Self.workList], reminders: [r])

    let update = ReminderUpdate(dueDate: .clear)
    let updated = try await store.updateReminder(id: "r-1", update: update)
    #expect(updated.dueDate == nil)
  }

  @Test func updateReminderMovesBetweenLists() async throws {
    let r = Self.reminder(id: "r-1", title: "Task", listID: "list-1", listName: "Work")
    let store = makeStore(lists: [Self.workList, Self.personalList], reminders: [r])

    let update = ReminderUpdate(listName: "Personal")
    let updated = try await store.updateReminder(id: "r-1", update: update)
    #expect(updated.listName == "Personal")
    #expect(updated.listID == "list-2")
  }

  // MARK: - Complete and Delete

  @Test func completeRemindersMarksComplete() async throws {
    let r1 = Self.reminder(id: "r-1", title: "A")
    let r2 = Self.reminder(id: "r-2", title: "B")
    let store = makeStore(lists: [Self.workList], reminders: [r1, r2])

    let completed = try await store.completeReminders(ids: ["r-1", "r-2"])
    #expect(completed.count == 2)
    for item in completed { #expect(item.isCompleted) }

    let all = try await store.reminders(in: String?.none)
    for item in all { #expect(item.isCompleted) }
  }

  @Test func completeRemindersThrowsForMissingID() async {
    let store = makeStore(lists: [Self.workList])
    await #expect(throws: RemindCoreError.reminderNotFound("ghost")) {
      try await store.completeReminders(ids: ["ghost"])
    }
  }

  @Test func deleteRemindersRemovesFromStore() async throws {
    let r1 = Self.reminder(id: "r-1", title: "A")
    let r2 = Self.reminder(id: "r-2", title: "B")
    let store = makeStore(lists: [Self.workList], reminders: [r1, r2])

    try await store.deleteReminders(ids: ["r-1"])
    let remaining = try await store.reminders(in: String?.none)
    #expect(remaining.count == 1)
    #expect(remaining[0].id == "r-2")
  }

  @Test func deleteRemindersThrowsForMissingID() async {
    let store = makeStore(lists: [Self.workList])
    await #expect(throws: RemindCoreError.reminderNotFound("ghost")) {
      try await store.deleteReminders(ids: ["ghost"])
    }
  }
}
