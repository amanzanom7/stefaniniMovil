//
//  ContentView.swift
//  StefaniniForms
//
//

import SwiftUI

struct ContentView: View {
  @StateObject private var store = EmployeeStore()
  
  var body: some View {
    TabView {
      NavigationStack {
        EmployeeFormView(store: store)
      }
      .tabItem {
        Label("Formulario", systemImage: "square.and.pencil")
      }
      
      EmployeeListView(store: store)
        .tabItem {
          Label("Listado", systemImage: "list.bullet.rectangle")
        }
    }
  }
}

#Preview {
  ContentView()
}
