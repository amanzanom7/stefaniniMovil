//
//  EmployeeStore.swift
//  StefaniniForms
//
//
import Foundation
import Combine

@MainActor
final class EmployeeStore: ObservableObject {
  @Published private(set) var employees: [Employee] = []
  @Published var errorMessage: String?
  @Published private(set) var usingLocalFallback = true
  
  private let repository: EmployeeRepository
  
  init(repository: EmployeeRepository) {
    self.repository = repository
    loadEmployees()
  }
  
  init() {
    let remote = MockEmployeeRemoteDataSource(networkAvailable: false)
    self.repository = EmployeeRepository(remote: remote, local: .shared)
    loadEmployees()
  }
  
  func loadEmployees() {
    do {
      employees = try repository.fetchEmployees()
      usingLocalFallback = repository.lastSource == .localFallback
      errorMessage = nil
    } catch {
      errorMessage = "No se pudo cargar el listado: \(error.localizedDescription)"
    }
  }
  
  @discardableResult
  func create(draft: EmployeeDraft) -> Bool {
    do {
      try repository.createEmployee(draft)
      loadEmployees()
      return true
    } catch {
      errorMessage = "No se pudo guardar: \(error.localizedDescription)"
      return false
    }
  }
  
  @discardableResult
  func update(employee: Employee) -> Bool {
    do {
      try repository.updateEmployee(employee)
      loadEmployees()
      return true
    } catch {
      errorMessage = "No se pudo actualizar: \(error.localizedDescription)"
      return false
    }
  }
  
  @discardableResult
  func delete(employee: Employee) -> Bool {
    do {
      try repository.deleteEmployee(id: employee.id)
      loadEmployees()
      return true
    } catch {
      errorMessage = "No se pudo eliminar: \(error.localizedDescription)"
      return false
    }
  }
  
  func clearError() {
    errorMessage = nil
  }
}
