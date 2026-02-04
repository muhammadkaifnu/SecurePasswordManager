//
//  PasswordListView.swift
//  SecurePasswordManager
//
//  Main list view displaying all stored passwords
//

import SwiftUI

struct PasswordListView: View {
    @EnvironmentObject var viewModel: PasswordViewModel
    @StateObject private var biometricAuth = BiometricAuthManager.shared
    
    @State private var showingAddPassword = false
    @State private var searchText = ""
    @State private var showingLogoutAlert = false
    
    var filteredPasswords: [PasswordItem] {
        if searchText.isEmpty {
            return viewModel.passwordItems
        } else {
            return viewModel.searchPasswordItems(query: searchText)
        }
    }
    
    var body: some View {
        NavigationView {
            ZStack {
                // Background gradient
                LinearGradient(
                    gradient: Gradient(colors: [Color(.systemBackground), Color.blue.opacity(0.05)]),
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()
                
                VStack(spacing: 0) {
                    if viewModel.passwordItems.isEmpty {
                        // Empty state
                        emptyStateView
                    } else {
                        // Password list
                        List {
                            ForEach(filteredPasswords) { item in
                                NavigationLink(destination: PasswordDetailView(passwordItem: item)) {
                                    PasswordRowView(item: item)
                                }
                                .listRowBackground(Color(.systemBackground).opacity(0.8))
                            }
                            .onDelete(perform: deletePasswords)
                        }
                        .listStyle(.insetGrouped)
                        .searchable(text: $searchText, prompt: "Search accounts")
                    }
                }
            }
            .navigationTitle("Passwords")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(action: { showingLogoutAlert = true }) {
                        Image(systemName: "lock.fill")
                            .foregroundColor(.red)
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: { showingAddPassword = true }) {
                        Image(systemName: "plus.circle.fill")
                            .font(.title2)
                            .foregroundColor(.blue)
                    }
                }
            }
            .sheet(isPresented: $showingAddPassword) {
                AddPasswordView()
                    .environmentObject(viewModel)
            }
            .alert("Lock App", isPresented: $showingLogoutAlert) {
                Button("Cancel", role: .cancel) { }
                Button("Lock", role: .destructive) {
                    biometricAuth.logout()
                }
            } message: {
                Text("Are you sure you want to lock the app? You'll need to authenticate again to access your passwords.")
            }
            .overlay(alignment: .top) {
                if let errorMessage = viewModel.errorMessage {
                    MessageBanner(message: errorMessage, type: .error)
                        .transition(.move(edge: .top).combined(with: .opacity))
                        .onAppear {
                            DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
                                viewModel.clearMessages()
                            }
                        }
                } else if let successMessage = viewModel.successMessage {
                    MessageBanner(message: successMessage, type: .success)
                        .transition(.move(edge: .top).combined(with: .opacity))
                        .onAppear {
                            DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                                viewModel.clearMessages()
                            }
                        }
                }
            }
            .animation(.easeInOut, value: viewModel.errorMessage)
            .animation(.easeInOut, value: viewModel.successMessage)
        }
    }
    
    // MARK: - Empty State View
    
    private var emptyStateView: some View {
        VStack(spacing: 20) {
            Image(systemName: "key.fill")
                .font(.system(size: 70))
                .foregroundColor(.gray.opacity(0.5))
            
            Text("No Passwords Yet")
                .font(.title2)
                .fontWeight(.semibold)
                .foregroundColor(.primary)
            
            Text("Tap the + button to add your first password")
                .font(.body)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
            
            Button(action: { showingAddPassword = true }) {
                HStack {
                    Image(systemName: "plus.circle.fill")
                    Text("Add Password")
                }
                .fontWeight(.semibold)
                .foregroundColor(.white)
                .padding(.horizontal, 30)
                .padding(.vertical, 12)
                .background(Color.blue)
                .cornerRadius(10)
            }
            .padding(.top, 10)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    // MARK: - Delete Passwords
    
    private func deletePasswords(at offsets: IndexSet) {
        for index in offsets {
            let item = filteredPasswords[index]
            viewModel.deletePassword(item)
        }
    }
}

// MARK: - Password Row View

struct PasswordRowView: View {
    let item: PasswordItem
    
    var body: some View {
        HStack(spacing: 15) {
            // Icon
            ZStack {
                Circle()
                    .fill(LinearGradient(
                        gradient: Gradient(colors: [Color.blue.opacity(0.7), Color.purple.opacity(0.7)]),
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ))
                    .frame(width: 45, height: 45)
                
                Text(item.accountName.prefix(1).uppercased())
                    .font(.title3)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
            }
            
            // Account info
            VStack(alignment: .leading, spacing: 4) {
                Text(item.accountName)
                    .font(.headline)
                    .foregroundColor(.primary)
                
                Text("Modified \(PasswordItem.relativeDate(item.dateModified))")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            // Chevron
            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding(.vertical, 8)
    }
}

// MARK: - Message Banner

struct MessageBanner: View {
    let message: String
    let type: MessageType
    
    enum MessageType {
        case success, error
        
        var color: Color {
            switch self {
            case .success: return .green
            case .error: return .red
            }
        }
        
        var icon: String {
            switch self {
            case .success: return "checkmark.circle.fill"
            case .error: return "exclamationmark.triangle.fill"
            }
        }
    }
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: type.icon)
                .foregroundColor(.white)
            
            Text(message)
                .font(.subheadline)
                .foregroundColor(.white)
            
            Spacer()
        }
        .padding()
        .background(type.color)
        .cornerRadius(10)
        .shadow(radius: 5)
        .padding(.horizontal)
        .padding(.top, 10)
    }
}

// MARK: - Settings View

struct SettingsView: View {
    @EnvironmentObject var biometricAuth: BiometricAuthManager
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationView {
            List {
                Section {
                    HStack {
                        Image(systemName: "shield.fill")
                            .foregroundColor(.blue)
                            .frame(width: 30)
                        
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Security")
                                .font(.headline)
                            Text("Manage authentication settings")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                    .padding(.vertical, 5)
                } header: {
                    Text("App Settings")
                }
                
                Section {
                    if biometricAuth.isBiometricAvailable() {
                        Toggle(isOn: $biometricAuth.isFaceIDEnabled) {
                            HStack {
                                Image(systemName: biometricAuth.biometricType() == .faceID ? "faceid" : "touchid")
                                    .foregroundColor(.blue)
                                    .frame(width: 30)
                                
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("Use \(biometricAuth.biometricTypeString())")
                                        .font(.body)
                                    Text("Unlock app with biometric authentication")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                            }
                        }
                        .tint(.blue)
                    } else {
                        HStack {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundColor(.orange)
                                .frame(width: 30)
                            
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Biometric Not Available")
                                    .font(.body)
                                Text("Set up Face ID or Touch ID in Settings")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                } header: {
                    Text("Authentication")
                } footer: {
                    if biometricAuth.isFaceIDEnabled {
                        Text("The app will use \(biometricAuth.biometricTypeString()) to unlock. You can always use your device passcode as a fallback.")
                    } else {
                        Text("The app will require your device passcode to unlock.")
                    }
                }
                
                Section {
                    HStack {
                        Image(systemName: "info.circle.fill")
                            .foregroundColor(.blue)
                            .frame(width: 30)
                        
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Version")
                                .font(.body)
                            Text("1.0.0")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                } header: {
                    Text("About")
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
}

// MARK: - Preview

struct PasswordListView_Previews: PreviewProvider {
    static var previews: some View {
        PasswordListView()
            .environmentObject(PasswordViewModel())
    }
}
