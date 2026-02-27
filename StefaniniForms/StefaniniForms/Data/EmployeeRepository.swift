import Foundation

enum SyncSource {
  case remote
  case localFallback
}

final class EmployeeRepository {
  private let remote: EmployeeRemoteDataSource
  private let local: EmployeeDatabase
  
  private(set) var lastSource: SyncSource = .localFallback
  
  init(remote: EmployeeRemoteDataSource, local: EmployeeDatabase) {
    self.remote = remote
    self.local = local
  }
  
  func fetchEmployees() throws -> [Employee] {
    do {
      let remoteEmployees = try remote.fetchEmployees()
      try local.replaceAllEmployees(with: remoteEmployees)
      lastSource = .remote
      return remoteEmployees
    } catch {
      let localEmployees = try local.fetchEmployees()
      lastSource = .localFallback
      return localEmployees
    }
  }
  
  func createEmployee(_ draft: EmployeeDraft) throws {
    do {
      let created = try remote.createEmployee(draft)
      try local.upsertEmployee(created)
      lastSource = .remote
    } catch {
      try local.insertEmployee(draft)
      lastSource = .localFallback
    }
  }
  
  func updateEmployee(_ employee: Employee) throws {
    do {
      let updated = try remote.updateEmployee(employee)
      try local.upsertEmployee(updated)
      lastSource = .remote
    } catch {
      try local.updateEmployee(employee)
      lastSource = .localFallback
    }
  }
  
  func deleteEmployee(id: Int64) throws {
    do {
      try remote.deleteEmployee(id: id)
      try local.deleteEmployee(id: id)
      lastSource = .remote
    } catch {
      try local.deleteEmployee(id: id)
      lastSource = .localFallback
    }
  }
}
