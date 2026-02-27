//
//  EmployeeFormView.swift
//  StefaniniForms
//
//
import SwiftUI

struct EmployeeFormView: View {
  @ObservedObject var store: EmployeeStore
  let employee: Employee?
  
  @Environment(\.dismiss) private var dismiss
  
  @State private var nombre: String
  @State private var apellido: String
  @State private var fechaNacimiento: Date
  @State private var puesto: String
  @State private var sueldo: Double
  @State private var submitted = false
  @State private var showSuccess = false
  @State private var showDeleteConfirmation = false
  @State private var isSaving = false
  
  init(store: EmployeeStore, employee: Employee? = nil) {
    self.store = store
    self.employee = employee
    _nombre = State(initialValue: employee?.nombre ?? "")
    _apellido = State(initialValue: employee?.apellido ?? "")
    _fechaNacimiento = State(initialValue: employee?.fechaNacimiento ?? Date())
    _puesto = State(initialValue: employee?.puesto ?? "")
    _sueldo = State(initialValue: employee?.sueldo ?? 0)
  }
  
  private var nombreValido: Bool {
    nombreLimpio.count >= 2
  }
  
  private var apellidoValido: Bool {
    apellidoLimpio.count >= 2
  }
  
  private var fechaValida: Bool {
    fechaNacimiento <= Date()
  }
  
  private var puestoValido: Bool {
    !puestoLimpio.isEmpty
  }
  
  private var sueldoValido: Bool {
    sueldo > 0
  }
  
  private var nombreLimpio: String {
    nombre.trimmingCharacters(in: .whitespacesAndNewlines)
  }
  
  private var apellidoLimpio: String {
    apellido.trimmingCharacters(in: .whitespacesAndNewlines)
  }
  
  private var puestoLimpio: String {
    puesto.trimmingCharacters(in: .whitespacesAndNewlines)
  }
  
  private var formularioValido: Bool {
    nombreValido && apellidoValido && fechaValida && puestoValido && sueldoValido
  }
  
  private var isEditing: Bool {
    employee != nil
  }
  
  var body: some View {
    Form {
      Section("Datos personales") {
        TextField("Nombre", text: $nombre)
        if submitted && !nombreValido {
          errorLabel("El nombre debe tener al menos 2 caracteres.")
        }
        
        TextField("Apellido", text: $apellido)
        if submitted && !apellidoValido {
          errorLabel("El apellido debe tener al menos 2 caracteres.")
        }
        
        DatePicker("Fecha de nacimiento", selection: $fechaNacimiento, in: ...Date(), displayedComponents: .date)
        if submitted && !fechaValida {
          errorLabel("La fecha de nacimiento no puede ser futura.")
        }
      }
      
      Section("Datos laborales") {
        TextField("Puesto", text: $puesto)
        if submitted && !puestoValido {
          errorLabel("El puesto es obligatorio.")
        }
        
        TextField("Sueldo", value: $sueldo, format: .number.precision(.fractionLength(2)))
#if os(iOS)
          .keyboardType(.decimalPad)
#endif
        if submitted && !sueldoValido {
          errorLabel("El sueldo debe ser un numero mayor a 0.")
        }
      }
      
      Section {
        Button {
          submit()
        } label: {
          if isSaving {
            HStack {
              ProgressView()
              Text(isEditing ? "Actualizando..." : "Guardando...")
            }
          } else {
            Text(isEditing ? "Actualizar" : "Guardar")
          }
        }
        .disabled(isSaving)
      }
      
      if isEditing {
        Section {
          Button("Eliminar", role: .destructive) {
            showDeleteConfirmation = true
          }
        }
      }
    }
    .navigationTitle(isEditing ? "Detalle" : "Formulario")
    .disabled(isSaving)
    .alert("Operacion exitosa", isPresented: $showSuccess) {
      Button("OK", role: .cancel) {}
    } message: {
      Text("Registro guardado correctamente.")
    }
    .alert("Eliminar registro", isPresented: $showDeleteConfirmation) {
      Button("Eliminar", role: .destructive) {
        deleteEmployee()
      }
      Button("Cancelar", role: .cancel) {}
    } message: {
      Text("Esta accion no se puede deshacer.")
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
  
  @ViewBuilder
  private func errorLabel(_ message: String) -> some View {
    Text(message)
      .font(.caption)
      .foregroundStyle(.red)
  }
  
  private func submit() {
    submitted = true
    guard formularioValido, !isSaving else { return }
    
    isSaving = true
    Task { @MainActor in
      try? await Task.sleep(nanoseconds: 2_000_000_000)
      defer { isSaving = false }
      
      if var current = employee {
        current.nombre = nombreLimpio
        current.apellido = apellidoLimpio
        current.fechaNacimiento = fechaNacimiento
        current.puesto = puestoLimpio
        current.sueldo = sueldo
        
        if store.update(employee: current) {
          dismiss()
        }
        return
      }
      
      let draft = EmployeeDraft(
        nombre: nombreLimpio,
        apellido: apellidoLimpio,
        fechaNacimiento: fechaNacimiento,
        puesto: puestoLimpio,
        sueldo: sueldo
      )
      
      if store.create(draft: draft) {
        showSuccess = true
        clearForm()
      }
    }
  }
  
  private func deleteEmployee() {
    guard let employee else { return }
    if store.delete(employee: employee) {
      dismiss()
    }
  }
  
  private func clearForm() {
    nombre = ""
    apellido = ""
    fechaNacimiento = Date()
    puesto = ""
    sueldo = 0
    submitted = false
  }
}

#Preview {
  NavigationStack {
    EmployeeFormView(store: EmployeeStore())
  }
}
