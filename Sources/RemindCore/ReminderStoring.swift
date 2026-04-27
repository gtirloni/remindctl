import Foundation

public protocol ReminderStoring: Sendable {
  func requestAccess() async throws
  func authorizationStatus() async -> RemindersAuthorizationStatus
  func requestAuthorization() async throws -> RemindersAuthorizationStatus
  func lists() async -> [ReminderList]
  func defaultListName() async -> String?
  func reminders(in listName: String?) async throws -> [ReminderItem]
  func createList(name: String) async throws -> ReminderList
  func renameList(oldName: String, newName: String) async throws
  func deleteList(name: String) async throws
  func createReminder(_ draft: ReminderDraft, listName: String) async throws -> ReminderItem
  func updateReminder(id: String, update: ReminderUpdate) async throws -> ReminderItem
  func completeReminders(ids: [String]) async throws -> [ReminderItem]
  func deleteReminders(ids: [String]) async throws
}
