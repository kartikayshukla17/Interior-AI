//
//  Interior_AIApp.swift
//  Interior AI
//
//  Created by Kartikay Shukla on 23/03/26.
//

import SwiftUI

@main
struct Interior_AIApp: App {

    @State private var appState   = AppState()
    @State private var appRouter  = AppRouter()
    @State private var appEnv     = AppEnvironment()
    @State private var authVM: AuthViewModel?

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(appState)
                .environment(appRouter)
                .environment(appEnv)
                .task {
                    let vm = AuthViewModel(supabaseService: appEnv.supabaseService)
                    authVM = vm
                    await vm.restoreSession()
                    if let user = vm.currentUser {
                        appState.currentUser = user
                        appState.isAuthenticated = true
                    }
                }
        }
    }
}
