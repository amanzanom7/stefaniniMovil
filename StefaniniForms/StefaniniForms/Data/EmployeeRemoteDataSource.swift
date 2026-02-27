import Foundation

enum RemoteDataError: LocalizedError {
  case noConnection
  case notFound
  
  var errorDescription: String? {
    switch self {
      case .noConnection:
        return "Sin conexion con el servicio remoto"
      case .notFound:
        return "Registro no encontrado en servicio remoto"
    }
  }
}

protocol EmployeeRemoteDataSource {
  func fetchEmployees() throws -> [Employee]
  func createEmployee(_ draft: EmployeeDraft) throws -> Employee
  func updateEmployee(_ employee: Employee) throws -> Employee
  func deleteEmployee(id: Int64) throws
}

final class MockEmployeeRemoteDataSource: EmployeeRemoteDataSource {
  private var networkAvailable: Bool
  private var employees: [Employee]
  private var nextID: Int64
  
  init(networkAvailable: Bool = false, seed: [Employee] = []) {
    self.networkAvailable = networkAvailable
    self.employees = seed
    self.nextID = (seed.map(\.id).max() ?? 0) + 1
  }
  
  func setNetworkAvailable(_ available: Bool) {
    networkAvailable = available
  }
  
  func fetchEmployees() throws -> [Employee] {
    try requireConnection()
    return employees.sorted { $0.id > $1.id }
  }
  
  func createEmployee(_ draft: EmployeeDraft) throws -> Employee {
    try requireConnection()
    
    let employee = Employee(
      id: nextID,
      nombre: draft.nombre,
      apellido: draft.apellido,
      fechaNacimiento: draft.fechaNacimiento,
      puesto: draft.puesto,
      sueldo: draft.sueldo
    )
    
    nextID += 1
    employees.append(employee)
    return employee
  }
  
  func updateEmployee(_ employee: Employee) throws -> Employee {
    try requireConnection()
    
    guard let index = employees.firstIndex(where: { $0.id == employee.id }) else {
      throw RemoteDataError.notFound
    }
    
    employees[index] = employee
    return employee
  }
  
  func deleteEmployee(id: Int64) throws {
    try requireConnection()
    
    guard let index = employees.firstIndex(where: { $0.id == id }) else {
      throw RemoteDataError.notFound
    }
    
    employees.remove(at: index)
  }
  
  private func requireConnection() throws {
    guard networkAvailable else {
      throw RemoteDataError.noConnection
    }
  }
}
