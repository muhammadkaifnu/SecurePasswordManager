//
//  ContentView.swift
//  SecurePasswordManager
//
//  Main view with biometric authentication gate
//

import SwiftUI

struct ContentView: View {
    @StateObject private var biometricAuth = BiometricAuthManager.shared
    @StateObject private var viewModel = PasswordViewModel()
    
    @State private var showingAuthError = false
    @State private var authErrorMessage = ""
    @State private var showFirstTimeInfo = false
    
    var body: some View {
        ZStack {
            if biometricAuth.isAuthenticated {
                // Main app content
                PasswordListView()
                    .environmentObject(viewModel)
                    .transition(.opacity)
            } else {
                // Authentication screen
                AuthenticationView(
                    onAuthenticate: authenticate,
                    biometricType: biometricAuth.biometricTypeString(),
                    useFaceID: biometricAuth.isBiometricAvailable() && biometricAuth.hasLaunchedBefore
                )
                .transition(.opacity)
            }
        }
        .animation(.easeInOut, value: biometricAuth.isAuthenticated)
        .alert("Authentication Failed", isPresented: $showingAuthError) {
            Button("Try Again", role: .none) {
                authenticate()
            }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text(authErrorMessage)
        }
        .alert("First Time Setup", isPresented: $showFirstTimeInfo) {
            Button("Continue") {
                performFirstTimeAuth()
            }
            Button("Cancel", role: .cancel) { }
        } message: {
            if biometricAuth.isBiometricAvailable() {
                Text("For security, please use your device passcode for first-time setup.\n\nWhen \(biometricAuth.biometricTypeString()) appears, tap 'Enter Passcode' to use your passcode instead.\n\nAfter setup, \(biometricAuth.biometricTypeString()) will be used automatically.")
            } else {
                Text("For security, please enter your device passcode to set up the app.\n\nYour device does not have biometric authentication available.")
            }
        }
        .onAppear {
            // Show Face ID setup on first launch after authentication
            if !biometricAuth.hasLaunchedBefore && biometricAuth.isBiometricAvailable() {
                // Will show after first authentication
            }
        }
    }
    
    private func authenticate() {
        // First time: show info alert
        if !biometricAuth.hasLaunchedBefore {
            // FIRST TIME: Show informational alert
            showFirstTimeInfo = true
        } else if biometricAuth.isBiometricAvailable() {
            // Device has biometrics (Face ID or Touch ID) - use it
            biometricAuth.authenticate { success, error in
                if !success, let error = error {
                    authErrorMessage = error.localizedDescription
                    showingAuthError = true
                }
            }
        } else {
            // No biometrics available - use passcode only
            biometricAuth.authenticateWithPasscode { success, error in
                if !success, let error = error {
                    authErrorMessage = error.localizedDescription
                    showingAuthError = true
                }
            }
        }
    }
    
    private func performFirstTimeAuth() {
        // FIRST TIME ONLY: Use passcode-only authentication
        biometricAuth.authenticateWithPasscodeOnly { success, error in
            if success {
                // Mark as launched - biometrics will be used automatically next time
                biometricAuth.markAsLaunched()
            } else if let error = error {
                authErrorMessage = error.localizedDescription
                showingAuthError = true
            }
        }
    }
}

// MARK: - Authentication View

struct AuthenticationView: View {
    let onAuthenticate: () -> Void
    let biometricType: String
    let useFaceID: Bool
    
    var body: some View {
        ZStack {
            // Gradient background
            LinearGradient(
                gradient: Gradient(colors: [Color.blue.opacity(0.6), Color.purple.opacity(0.6)]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
            
            VStack(spacing: 30) {
                Spacer()
                
                // App icon/logo
                Image(systemName: "lock.shield.fill")
                    .font(.system(size: 80))
                    .foregroundColor(.white)
                    .shadow(radius: 10)
                
                // App title
                Text("Secure Password Manager")
                    .font(.title)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
                    .multilineTextAlignment(.center)
                
                Text("Your passwords, protected")
                    .font(.subheadline)
                    .foregroundColor(.white.opacity(0.9))
                
                Spacer()
                
                // Authenticate button
                Button(action: onAuthenticate) {
                    HStack(spacing: 12) {
                        if useFaceID {
                            Image(systemName: biometricType == "Face ID" ? "faceid" : "touchid")
                                .font(.title2)
                            
                            Text("Unlock with \(biometricType)")
                                .fontWeight(.semibold)
                        } else {
                            Image(systemName: "lock.fill")
                                .font(.title2)
                            
                            Text("Unlock with Passcode")
                                .fontWeight(.semibold)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.white)
                    .foregroundColor(.blue)
                    .cornerRadius(15)
                    .shadow(radius: 5)
                }
                .padding(.horizontal, 40)
                
                Spacer()
                    .frame(height: 50)
            }
            .padding()
        }
    }
}

// MARK: - Face ID Setup View

struct FaceIDSetupView: View {
    @EnvironmentObject var biometricAuth: BiometricAuthManager
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationView {
            ZStack {
                // Background gradient
                LinearGradient(
                    gradient: Gradient(colors: [Color.blue.opacity(0.1), Color.purple.opacity(0.1)]),
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()
                
                VStack(spacing: 30) {
                    Spacer()
                    
                    // Face ID Icon
                    Image(systemName: biometricAuth.biometricType() == .faceID ? "faceid" : "touchid")
                        .font(.system(size: 80))
                        .foregroundColor(.blue)
                    
                    // Title
                    Text("Enable \(biometricAuth.biometricTypeString())?")
                        .font(.title)
                        .fontWeight(.bold)
                        .multilineTextAlignment(.center)
                    
                    // Description
                    Text("Use \(biometricAuth.biometricTypeString()) to quickly and securely unlock your password manager instead of entering your passcode every time.")
                        .font(.body)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 30)
                    
                    Spacer()
                    
                    // Enable Button
                    Button(action: {
                        biometricAuth.enableFaceID()
                        dismiss()
                    }) {
                        HStack {
                            Image(systemName: "checkmark.circle.fill")
                            Text("Enable \(biometricAuth.biometricTypeString())")
                                .fontWeight(.semibold)
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(
                            LinearGradient(
                                gradient: Gradient(colors: [Color.blue, Color.purple]),
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .foregroundColor(.white)
                        .cornerRadius(15)
                        .shadow(radius: 5)
                    }
                    .padding(.horizontal, 30)
                    
                    // Skip Button
                    Button(action: {
                        dismiss()
                    }) {
                        Text("Not Now")
                            .fontWeight(.medium)
                            .foregroundColor(.secondary)
                            .padding()
                    }
                    
                    Spacer()
                        .frame(height: 30)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Skip") {
                        dismiss()
                    }
                }
            }
        }
    }
}

// MARK: - Preview

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
    }
}
