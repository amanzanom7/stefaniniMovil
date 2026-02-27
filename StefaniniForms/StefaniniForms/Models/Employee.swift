//
//  Employee.swift
//  StefaniniForms
//
//
import Foundation

struct Employee: Identifiable, Equatable {
  let id: Int64
  var nombre: String
  var apellido: String
  var fechaNacimiento: Date
  var puesto: String
  var sueldo: Double
}

struct EmployeeDraft {
  var nombre: String
  var apellido: String
  var fechaNacimiento: Date
  var puesto: String
  var sueldo: Double
}
