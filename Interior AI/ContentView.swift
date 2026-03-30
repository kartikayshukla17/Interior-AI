//
//  ContentView.swift
//  Interior AI
//
//  Created by Kartikay Shukla on 23/03/26.
//

import SwiftUI

struct ContentView: View {
    @Environment(AppState.self) private var appState
    @Environment(AppRouter.self) private var router
    @Environment(AppEnvironment.self) private var env

    @State private var authVM: AuthViewModel?

    var body: some View {
        Group {
            if appState.isAuthenticated {
                MainTabView()
            } else {
                onboardingLayer
            }
        }
        .onAppear {
            if authVM == nil {
                authVM = AuthViewModel(supabaseService: env.supabaseService)
            }
        }
        .onChange(of: appState.isAuthenticated) { _, isAuthenticated in
            if !isAuthenticated {
                authVM = AuthViewModel(supabaseService: env.supabaseService)
            }
        }
        // Global toast overlay
        .toast(
            message: Binding(
                get: { appState.toastMessage },
                set: { appState.toastMessage = $0 }
            ),
            isError: appState.toastIsError
        )
    }

    // MARK: - Onboarding

    private var onboardingLayer: some View {
        Group {
            if let vm = authVM {
                OnboardingView(authVM: vm)
                    .onChange(of: vm.authState) { _, state in
                        if state == .authenticated {
                            appState.currentUser = vm.currentUser
                            appState.isAuthenticated = true
                        }
                    }
            } else {
                Color.backgroundPrimary.ignoresSafeArea()
            }
        }
    }
}