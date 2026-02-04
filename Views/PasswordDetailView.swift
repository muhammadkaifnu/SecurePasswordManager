//
//  PasswordDetailView.swift
//  SecurePasswordManager
//
//  View for displaying and managing individual password details
//

import SwiftUI

struct PasswordDetailView: View {
    @EnvironmentObject var viewModel: PasswordViewModel
    @Environment(\.dismiss) var dismiss
    
    let passwordItem: PasswordItem
    
    @State private var password: String = ""
    @State private var showPassword = false
    @State private var showingDeleteAlert = false
    @State private var showingEditSheet = false
    @State private var copiedToClipboard = false
    @State private var isLoading = true
    
    var body: some View {
        ZStack {
            // Background
            LinearGradient(
                gradient: Gradient(colors: [Color(.systemBackground), Color.blue.opacity(0.05)]),
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()
            
            ScrollView {
                VStack(spacing: 25) {
                    // Header Icon
                    ZStack {
                        Circle()
                            .fill(LinearGradient(
                                gradient: Gradient(colors: [Color.blue.opacity(0.7), Color.purple.opacity(0.7)]),
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ))
                            .frame(width: 100, height: 100)
                            .shadow(radius: 10)
                        
                        Text(passwordItem.accountName.prefix(1).uppercased())
                            .font(.system(size: 45))
                            .fontWeight(.bold)
                            .foregroundColor(.white)
                    }
                    .padding(.top, 20)
                    
                    // Account Name
                    Text(passwordItem.accountName)
                        .font(.title)
                        .fontWeight(.bold)
                        .foregroundColor(.primary)
                    
                    // Info Cards
                    VStack(spacing: 15) {
                        // Password Card
                        VStack(alignment: .leading, spacing: 12) {
                            Label("Password", systemImage: "key.fill")
                                .font(.headline)
                                .foregroundColor(.primary)
                            
                            if isLoading {
                                HStack {
                                    ProgressView()
                                    Text("Loading...")
                                        .foregroundColor(.secondary)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                            } else {
                                HStack {
                                    if showPassword {
                                        Text(password)
                                            .font(.body)
                                            .foregroundColor(.primary)
                                            .textSelection(.enabled)
                                    } else {
                                        Text(String(repeating: "•", count: max(8, password.count)))
                                            .font(.body)
                                            .foregroundColor(.primary)
                                    }
                                    
                                    Spacer()
                                    
                                    // Show/Hide button
                                    Button(action: { showPassword.toggle() }) {
                                        Image(systemName: showPassword ? "eye.slash.fill" : "eye.fill")
                                            .foregroundColor(.blue)
                                    }
                                    
                                    // Copy button
                                    Button(action: copyPassword) {
                                        Image(systemName: copiedToClipboard ? "checkmark" : "doc.on.doc.fill")
                                            .foregroundColor(copiedToClipboard ? .green : .blue)
                                    }
                                }
                            }
                        }
                        .padding()
                        .background(Color(.systemBackground))
                        .cornerRadius(15)
                        .shadow(color: Color.black.opacity(0.1), radius: 5, x: 0, y: 2)
                        
                        // Metadata Card
                        VStack(spacing: 15) {
                            // Created Date
                            HStack {
                                Label("Created", systemImage: "calendar.badge.plus")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                                
                                Spacer()
                                
                                Text(PasswordItem.formatDate(passwordItem.dateCreated))
                                    .font(.subheadline)
                                    .foregroundColor(.primary)
                            }
                            
                            Divider()
                            
                            // Modified Date
                            HStack {
                                Label("Modified", systemImage: "calendar.badge.clock")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                                
                                Spacer()
                                
                                Text(PasswordItem.formatDate(passwordItem.dateModified))
                                    .font(.subheadline)
                                    .foregroundColor(.primary)
                            }
                        }
                        .padding()
                        .background(Color(.systemBackground))
                        .cornerRadius(15)
                        .shadow(color: Color.black.opacity(0.1), radius: 5, x: 0, y: 2)
                    }
                    .padding(.horizontal)
                    
                    // Action Buttons
                    VStack(spacing: 15) {
                        // Edit Password Button
                        Button(action: { showingEditSheet = true }) {
                            HStack {
                                Image(systemName: "pencil.circle.fill")
                                Text("Update Password")
                                    .fontWeight(.semibold)
                            }
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.blue)
                            .foregroundColor(.white)
                            .cornerRadius(15)
                            .shadow(radius: 3)
                        }
                        
                        // Delete Button
                        Button(action: { showingDeleteAlert = true }) {
                            HStack {
                                Image(systemName: "trash.fill")
                                Text("Delete Password")
                                    .fontWeight(.semibold)
                            }
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.red.opacity(0.9))
                            .foregroundColor(.white)
                            .cornerRadius(15)
                            .shadow(radius: 3)
                        }
                    }
                    .padding(.horizontal)
                    .padding(.top, 10)
                    
                    Spacer()
                }
                .padding(.bottom, 30)
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            loadPassword()
        }
        .alert("Delete Password", isPresented: $showingDeleteAlert) {
            Button("Cancel", role: .cancel) { }
            Button("Delete", role: .destructive) {
                deletePassword()
            }
        } message: {
            Text("Are you sure you want to delete the password for \(passwordItem.accountName)? This action cannot be undone.")
        }
        .sheet(isPresented: $showingEditSheet) {
            EditPasswordView(passwordItem: passwordItem, currentPassword: password)
                .environmentObject(viewModel)
        }
        .overlay(alignment: .top) {
            if copiedToClipboard {
                Text("Copied to clipboard!")
                    .font(.subheadline)
                    .padding()
                    .background(Color.green)
                    .foregroundColor(.white)
                    .cornerRadius(10)
                    .shadow(radius: 5)
                    .padding(.top, 10)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .animation(.easeInOut, value: copiedToClipboard)
    }
    
    // MARK: - Load Password
    
    private func loadPassword() {
        isLoading = true
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            if let retrievedPassword = viewModel.retrievePassword(for: passwordItem.accountName) {
                password = retrievedPassword
            }
            isLoading = false
        }
    }
    
    // MARK: - Copy Password
    
    private func copyPassword() {
        UIPasteboard.general.string = password
        copiedToClipboard = true
        
        // Haptic feedback
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.success)
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            copiedToClipboard = false
        }
    }
    
    // MARK: - Delete Password
    
    private func deletePassword() {
        if viewModel.deletePassword(passwordItem) {
            dismiss()
        }
    }
}

// MARK: - Edit Password View

struct EditPasswordView: View {
    @EnvironmentObject var viewModel: PasswordViewModel
    @Environment(\.dismiss) var dismiss
    
    let passwordItem: PasswordItem
    let currentPassword: String
    
    @State private var newPassword = ""
    @State private var confirmPassword = ""
    @State private var showPassword = false
    @State private var showingValidationError = false
    @State private var validationErrorMessage = ""
    
    @FocusState private var focusedField: Field?
    
    enum Field {
        case newPassword, confirmPassword
    }
    
    var body: some View {
        NavigationView {
            ZStack {
                Color(.systemGroupedBackground)
                    .ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 25) {
                        // Header
                        VStack(spacing: 10) {
                            Image(systemName: "lock.rotation")
                                .font(.system(size: 60))
                                .foregroundColor(.blue)
                            
                            Text("Update Password")
                                .font(.title2)
                                .fontWeight(.bold)
                            
                            Text("for \(passwordItem.accountName)")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }
                        .padding(.top, 20)
                        
                        // Form fields
                        VStack(spacing: 20) {
                            // New Password Field
                            VStack(alignment: .leading, spacing: 8) {
                                Label("New Password", systemImage: "key.fill")
                                    .font(.headline)
                                    .foregroundColor(.primary)
                                
                                HStack {
                                    if showPassword {
                                        TextField("Enter new password", text: $newPassword)
                                            .textFieldStyle(CustomTextFieldStyle())
                                            .focused($focusedField, equals: .newPassword)
                                            .submitLabel(.next)
                                            .onSubmit {
                                                focusedField = .confirmPassword
                                            }
                                    } else {
                                        SecureField("Enter new password", text: $newPassword)
                                            .textFieldStyle(CustomTextFieldStyle())
                                            .focused($focusedField, equals: .newPassword)
                                            .submitLabel(.next)
                                            .onSubmit {
                                                focusedField = .confirmPassword
                                            }
                                    }
                                    
                                    Button(action: { showPassword.toggle() }) {
                                        Image(systemName: showPassword ? "eye.slash.fill" : "eye.fill")
                                            .foregroundColor(.secondary)
                                    }
                                    .padding(.trailing, 8)
                                }
                            }
                            
                            // Confirm Password Field
                            VStack(alignment: .leading, spacing: 8) {
                                Label("Confirm New Password", systemImage: "checkmark.shield.fill")
                                    .font(.headline)
                                    .foregroundColor(.primary)
                                
                                HStack {
                                    if showPassword {
                                        TextField("Confirm new password", text: $confirmPassword)
                                            .textFieldStyle(CustomTextFieldStyle())
                                            .focused($focusedField, equals: .confirmPassword)
                                            .submitLabel(.done)
                                            .onSubmit {
                                                updatePassword()
                                            }
                                    } else {
                                        SecureField("Confirm new password", text: $confirmPassword)
                                            .textFieldStyle(CustomTextFieldStyle())
                                            .focused($focusedField, equals: .confirmPassword)
                                            .submitLabel(.done)
                                            .onSubmit {
                                                updatePassword()
                                            }
                                    }
                                }
                                
                                // Password match indicator
                                if !newPassword.isEmpty && !confirmPassword.isEmpty {
                                    HStack(spacing: 5) {
                                        Image(systemName: newPassword == confirmPassword ? "checkmark.circle.fill" : "xmark.circle.fill")
                                            .foregroundColor(newPassword == confirmPassword ? .green : .red)
                                        
                                        Text(newPassword == confirmPassword ? "Passwords match" : "Passwords don't match")
                                            .font(.caption)
                                            .foregroundColor(newPassword == confirmPassword ? .green : .red)
                                    }
                                }
                            }
                        }
                        .padding(.horizontal)
                        
                        // Password strength indicator
                        if !newPassword.isEmpty {
                            PasswordStrengthView(password: newPassword)
                                .padding(.horizontal)
                        }
                        
                        // Update button
                        Button(action: updatePassword) {
                            HStack {
                                Image(systemName: "arrow.triangle.2.circlepath")
                                Text("Update Password")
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
                        .padding(.horizontal)
                        .padding(.top, 10)
                        .disabled(newPassword.isEmpty || confirmPassword.isEmpty)
                        .opacity((newPassword.isEmpty || confirmPassword.isEmpty) ? 0.6 : 1.0)
                        
                        Spacer()
                    }
                    .padding(.bottom, 30)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
            .alert("Validation Error", isPresented: $showingValidationError) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(validationErrorMessage)
            }
        }
    }
    
    // MARK: - Update Password
    
    private func updatePassword() {
        // Validate passwords match
        guard newPassword == confirmPassword else {
            validationErrorMessage = "Passwords do not match"
            showingValidationError = true
            return
        }
        
        // Check if password is different from current
        guard newPassword != currentPassword else {
            validationErrorMessage = "New password must be different from current password"
            showingValidationError = true
            return
        }
        
        // Attempt to update
        if viewModel.updatePassword(for: passwordItem.accountName, newPassword: newPassword) {
            dismiss()
        } else if let errorMessage = viewModel.errorMessage {
            validationErrorMessage = errorMessage
            showingValidationError = true
        }
    }
}

// MARK: - Preview

struct PasswordDetailView_Previews: PreviewProvider {
    static var previews: some View {
        NavigationView {
            PasswordDetailView(passwordItem: PasswordItem.sampleData[0])
                .environmentObject(PasswordViewModel())
        }
    }
}
