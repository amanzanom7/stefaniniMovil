//
//  EmployeeListView.swift
//  StefaniniForms
//
//
import SwiftUI

struct EmployeeListView: View {
  @ObservedObject var store: EmployeeStore
  
  private let dateFormatter: DateFormatter = {
    let formatter = DateFormatter()
    formatter.dateStyle = .medium
    formatter.timeStyle = .none
    return formatter
  }()
  
  private let currencyFormatter: NumberFormatter = {
    let formatter = NumberFormatter()
    formatter.numberStyle = .currency
    formatter.locale = Locale(identifier: "es_MX")
    return formatter
  }()
  
  var body: some View {
    NavigationStack {
      List {
        if store.employees.isEmpty {
          Text("No hay registros guardados.")
            .foregroundStyle(.secondary)
        } else {
          ForEach(store.employees) { employee in
            NavigationLink {
              EmployeeFormView(store: store, employee: employee)
            } label: {
              VStack(alignment: .leading, spacing: 4) {
                Text("\(employee.nombre) \(employee.apellido)")
                  .font(.headline)
                Text(employee.puesto)
                  .font(.subheadline)
                  .foregroundStyle(.secondary)
                Text("Nacimiento: \(dateFormatter.string(from: employee.fechaNacimiento))")
                  .font(.caption)
                  .foregroundStyle(.secondary)
                Text("Sueldo: \(currencyFormatter.string(from: NSNumber(value: employee.sueldo)) ?? "\(employee.sueldo)")")
                  .font(.caption)
              }
              .padding(.vertical, 4)
            }
          }
        }
      }
      .navigationTitle("Listado")
      .toolbar {
        ToolbarItem(placement: .topBarTrailing) {
          Button {
            store.loadEmployees()
          } label: {
            Image(systemName: "arrow.clockwise")
          }
        }
      }
      .onAppear {
        store.loadEmployees()
      }
      .alert("Error", isPresented: Binding(
        get: { store.errorMessage != nil },
        set: { show in
          if !show { store.clearError() }
        }
      )) {
        Button("OK", role: .cancel) {
          store.clearError()
        }
      } message: {
        Text(store.errorMessage ?? "Ocurrio un error")
      }
    }
  }
}

#Preview {
  EmployeeListView(store: EmployeeStore())
}
