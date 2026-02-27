//
//  DatabaseError.swift
//  StefaniniForms
//
//
import Foundation
import SQLite3

enum DatabaseError: LocalizedError {
  case openDatabase(String)
  case prepare(String)
  case execute(String)
  case step(String)
  case invalidData(String)
  
  var errorDescription: String? {
    switch self {
      case .openDatabase(let message):
        return "Error al abrir la base de datos: \(message)"
      case .prepare(let message):
        return "Error al preparar consulta SQL: \(message)"
      case .execute(let message):
        return "Error al ejecutar SQL: \(message)"
      case .step(let message):
        return "Error al procesar resultados SQL: \(message)"
      case .invalidData(let message):
        return "Datos invalidos en base de datos: \(message)"
    }
  }
}

final class EmployeeDatabase {
  static let shared = EmployeeDatabase()
  
  private var db: OpaquePointer?
  private let iso8601 = ISO8601DateFormatter()
  
  private init() {
    do {
      try openDatabase()
      try createTableIfNeeded()
    } catch {
      assertionFailure("No se pudo inicializar la base de datos: \(error)")
    }
  }
  
  deinit {
    sqlite3_close(db)
  }
  
  func fetchEmployees() throws -> [Employee] {
    let query = """
        SELECT id, nombre, apellido, fecha_nacimiento, puesto, sueldo
        FROM employees
        ORDER BY id DESC;
        """
    
    var statement: OpaquePointer?
    try prepare(query: query, statement: &statement)
    defer { sqlite3_finalize(statement) }
    
    var employees: [Employee] = []
    
    while sqlite3_step(statement) == SQLITE_ROW {
      let id = sqlite3_column_int64(statement, 0)
      guard
        let nombre = stringValue(from: statement, index: 1),
        let apellido = stringValue(from: statement, index: 2),
        let fechaString = stringValue(from: statement, index: 3),
        let puesto = stringValue(from: statement, index: 4)
      else {
        throw DatabaseError.invalidData("Fila de empleado con datos nulos inesperados")
      }
      
      guard let fecha = iso8601.date(from: fechaString) else {
        throw DatabaseError.invalidData("Fecha invalida en DB: \(fechaString)")
      }
      
      let sueldo = sqlite3_column_double(statement, 5)
      
      employees.append(
        Employee(
          id: id,
          nombre: nombre,
          apellido: apellido,
          fechaNacimiento: fecha,
          puesto: puesto,
          sueldo: sueldo
        )
      )
    }
    
    let stepResult = sqlite3_errcode(db)
    if stepResult != SQLITE_DONE && stepResult != SQLITE_OK {
      throw DatabaseError.step(lastErrorMessage())
    }
    
    return employees
  }
  
  func insertEmployee(_ draft: EmployeeDraft) throws {
    let query = """
        INSERT INTO employees (nombre, apellido, fecha_nacimiento, puesto, sueldo)
        VALUES (?, ?, ?, ?, ?);
        """
    
    var statement: OpaquePointer?
    try prepare(query: query, statement: &statement)
    defer { sqlite3_finalize(statement) }
    
    try bindText(draft.nombre, to: 1, in: statement)
    try bindText(draft.apellido, to: 2, in: statement)
    try bindText(iso8601.string(from: draft.fechaNacimiento), to: 3, in: statement)
    try bindText(draft.puesto, to: 4, in: statement)
    
    if sqlite3_bind_double(statement, 5, draft.sueldo) != SQLITE_OK {
      throw DatabaseError.execute(lastErrorMessage())
    }
    
    if sqlite3_step(statement) != SQLITE_DONE {
      throw DatabaseError.step(lastErrorMessage())
    }
  }
  
  func updateEmployee(_ employee: Employee) throws {
    let query = """
        UPDATE employees
        SET nombre = ?, apellido = ?, fecha_nacimiento = ?, puesto = ?, sueldo = ?
        WHERE id = ?;
        """
    
    var statement: OpaquePointer?
    try prepare(query: query, statement: &statement)
    defer { sqlite3_finalize(statement) }
    
    try bindText(employee.nombre, to: 1, in: statement)
    try bindText(employee.apellido, to: 2, in: statement)
    try bindText(iso8601.string(from: employee.fechaNacimiento), to: 3, in: statement)
    try bindText(employee.puesto, to: 4, in: statement)
    
    if sqlite3_bind_double(statement, 5, employee.sueldo) != SQLITE_OK {
      throw DatabaseError.execute(lastErrorMessage())
    }
    
    if sqlite3_bind_int64(statement, 6, employee.id) != SQLITE_OK {
      throw DatabaseError.execute(lastErrorMessage())
    }
    
    if sqlite3_step(statement) != SQLITE_DONE {
      throw DatabaseError.step(lastErrorMessage())
    }
  }
  
  func upsertEmployee(_ employee: Employee) throws {
    let query = """
        INSERT INTO employees (id, nombre, apellido, fecha_nacimiento, puesto, sueldo)
        VALUES (?, ?, ?, ?, ?, ?)
        ON CONFLICT(id) DO UPDATE SET
            nombre = excluded.nombre,
            apellido = excluded.apellido,
            fecha_nacimiento = excluded.fecha_nacimiento,
            puesto = excluded.puesto,
            sueldo = excluded.sueldo;
        """
    
    var statement: OpaquePointer?
    try prepare(query: query, statement: &statement)
    defer { sqlite3_finalize(statement) }
    
    if sqlite3_bind_int64(statement, 1, employee.id) != SQLITE_OK {
      throw DatabaseError.execute(lastErrorMessage())
    }
    
    try bindText(employee.nombre, to: 2, in: statement)
    try bindText(employee.apellido, to: 3, in: statement)
    try bindText(iso8601.string(from: employee.fechaNacimiento), to: 4, in: statement)
    try bindText(employee.puesto, to: 5, in: statement)
    
    if sqlite3_bind_double(statement, 6, employee.sueldo) != SQLITE_OK {
      throw DatabaseError.execute(lastErrorMessage())
    }
    
    if sqlite3_step(statement) != SQLITE_DONE {
      throw DatabaseError.step(lastErrorMessage())
    }
  }
  
  func replaceAllEmployees(with employees: [Employee]) throws {
    try execute(query: "BEGIN IMMEDIATE TRANSACTION;")
    
    do {
      try execute(query: "DELETE FROM employees;")
      for employee in employees {
        try upsertEmployee(employee)
      }
      try execute(query: "COMMIT;")
    } catch {
      _ = sqlite3_exec(db, "ROLLBACK;", nil, nil, nil)
      throw error
    }
  }
  
  func deleteEmployee(id: Int64) throws {
    let query = "DELETE FROM employees WHERE id = ?;"
    
    var statement: OpaquePointer?
    try prepare(query: query, statement: &statement)
    defer { sqlite3_finalize(statement) }
    
    if sqlite3_bind_int64(statement, 1, id) != SQLITE_OK {
      throw DatabaseError.execute(lastErrorMessage())
    }
    
    if sqlite3_step(statement) != SQLITE_DONE {
      throw DatabaseError.step(lastErrorMessage())
    }
  }
  
  private func openDatabase() throws {
    let url = try databaseURL()
    
    if sqlite3_open(url.path, &db) != SQLITE_OK {
      throw DatabaseError.openDatabase(lastErrorMessage())
    }
  }
  
  private func createTableIfNeeded() throws {
    let query = """
        CREATE TABLE IF NOT EXISTS employees (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            nombre TEXT NOT NULL,
            apellido TEXT NOT NULL,
            fecha_nacimiento TEXT NOT NULL,
            puesto TEXT NOT NULL,
            sueldo REAL NOT NULL
        );
        """
    
    try execute(query: query)
  }
  
  private func prepare(query: String, statement: inout OpaquePointer?) throws {
    guard db != nil else {
      throw DatabaseError.openDatabase("Conexion SQLite no disponible")
    }
    if sqlite3_prepare_v2(db, query, -1, &statement, nil) != SQLITE_OK {
      throw DatabaseError.prepare(lastErrorMessage())
    }
  }
  
  private func execute(query: String) throws {
    if sqlite3_exec(db, query, nil, nil, nil) != SQLITE_OK {
      throw DatabaseError.execute(lastErrorMessage())
    }
  }
  
  private func bindText(_ value: String, to index: Int32, in statement: OpaquePointer?) throws {
    let transient = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
    if sqlite3_bind_text(statement, index, value, -1, transient) != SQLITE_OK {
      throw DatabaseError.execute(lastErrorMessage())
    }
  }
  
  private func stringValue(from statement: OpaquePointer?, index: Int32) -> String? {
    guard let raw = sqlite3_column_text(statement, index) else { return nil }
    return String(cString: raw)
  }
  
  private func lastErrorMessage() -> String {
    guard let db else { return "Sin conexion SQLite" }
    guard let message = sqlite3_errmsg(db) else { return "Error SQLite desconocido" }
    return String(cString: message)
  }
  
  private func databaseURL() throws -> URL {
    guard let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else {
      throw DatabaseError.openDatabase("No se pudo ubicar el directorio de documentos")
    }
    
    return documents.appendingPathComponent("stefanini_forms.sqlite")
  }
}
