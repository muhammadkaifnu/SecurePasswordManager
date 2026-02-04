//
//  AddPasswordView.swift
//  SecurePasswordManager
//
//  View for adding new password entries
//

import SwiftUI

struct AddPasswordView: View {
    @EnvironmentObject var viewModel: PasswordViewModel
    @Environment(\.dismiss) var dismiss
    
    @State private var accountName = ""
    @State private var password = ""
    @State private var confirmPassword = ""
    @State private var showPassword = false
    @State private var showingValidationError = false
    @State private var validationErrorMessage = ""
    
    @FocusState private var focusedField: Field?
    
    enum Field {
        case accountName, password, confirmPassword
    }
    
    var body: some View {
        NavigationView {
            ZStack {
                // Background
                Color(.systemGroupedBackground)
                    .ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 25) {
                        // Header
                        VStack(spacing: 10) {
                            Image(systemName: "plus.circle.fill")
                                .font(.system(size: 60))
                                .foregroundColor(.blue)
                            
                            Text("Add New Password")
                                .font(.title2)
                                .fontWeight(.bold)
                            
                            Text("Store your credentials securely")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }
                        .padding(.top, 20)
                        
                        // Form fields
                        VStack(spacing: 20) {
                            // Account Name Field
                            VStack(alignment: .leading, spacing: 8) {
                                Label("Account Name", systemImage: "person.circle.fill")
                                    .font(.headline)
                                    .foregroundColor(.primary)
                                
                                TextField("e.g., Gmail, Facebook, Twitter", text: $accountName)
                                    .textFieldStyle(CustomTextFieldStyle())
                                    .textContentType(.username)
                                    .autocapitalization(.none)
                                    .disableAutocorrection(true)
                                    .focused($focusedField, equals: .accountName)
                                    .submitLabel(.next)
                                    .onSubmit {
                                        focusedField = .password
                                    }
                            }
                            
                            // Password Field
                            VStack(alignment: .leading, spacing: 8) {
                                Label("Password", systemImage: "key.fill")
                                    .font(.headline)
                                    .foregroundColor(.primary)
                                
                                HStack {
                                    if showPassword {
                                        TextField("Enter password", text: $password)
                                            .textFieldStyle(CustomTextFieldStyle())
                                            .textContentType(.password)
                                            .focused($focusedField, equals: .password)
                                            .submitLabel(.next)
                                            .onSubmit {
                                                focusedField = .confirmPassword
                                            }
                                    } else {
                                        SecureField("Enter password", text: $password)
                                            .textFieldStyle(CustomTextFieldStyle())
                                            .textContentType(.password)
                                            .focused($focusedField, equals: .password)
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
                                Label("Confirm Password", systemImage: "checkmark.shield.fill")
                                    .font(.headline)
                                    .foregroundColor(.primary)
                                
                                HStack {
                                    if showPassword {
                                        TextField("Confirm password", text: $confirmPassword)
                                            .textFieldStyle(CustomTextFieldStyle())
                                            .textContentType(.password)
                                            .focused($focusedField, equals: .confirmPassword)
                                            .submitLabel(.done)
                                            .onSubmit {
                                                savePassword()
                                            }
                                    } else {
                                        SecureField("Confirm password", text: $confirmPassword)
                                            .textFieldStyle(CustomTextFieldStyle())
                                            .textContentType(.password)
                                            .focused($focusedField, equals: .confirmPassword)
                                            .submitLabel(.done)
                                            .onSubmit {
                                                savePassword()
                                            }
                                    }
                                }
                                
                                // Password match indicator
                                if !password.isEmpty && !confirmPassword.isEmpty {
                                    HStack(spacing: 5) {
                                        Image(systemName: password == confirmPassword ? "checkmark.circle.fill" : "xmark.circle.fill")
                                            .foregroundColor(password == confirmPassword ? .green : .red)
                                        
                                        Text(password == confirmPassword ? "Passwords match" : "Passwords don't match")
                                            .font(.caption)
                                            .foregroundColor(password == confirmPassword ? .green : .red)
                                    }
                                }
                            }
                        }
                        .padding(.horizontal)
                        
                        // Password strength indicator
                        if !password.isEmpty {
                            PasswordStrengthView(password: password)
                                .padding(.horizontal)
                        }
                        
                        // Save button
                        Button(action: savePassword) {
                            HStack {
                                Image(systemName: "lock.shield.fill")
                                Text("Save Password")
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
                        .disabled(accountName.isEmpty || password.isEmpty || confirmPassword.isEmpty)
                        .opacity((accountName.isEmpty || password.isEmpty || confirmPassword.isEmpty) ? 0.6 : 1.0)
                        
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
    
    // MARK: - Save Password
    
    private func savePassword() {
        // Validate passwords match
        guard password == confirmPassword else {
            validationErrorMessage = "Passwords do not match"
            showingValidationError = true
            return
        }
        
        // Attempt to save
        if viewModel.addPassword(accountName: accountName, password: password) {
            dismiss()
        } else if let errorMessage = viewModel.errorMessage {
            validationErrorMessage = errorMessage
            showingValidationError = true
        }
    }
}

// MARK: - Custom Text Field Style

struct CustomTextFieldStyle: TextFieldStyle {
    func _body(configuration: TextField<Self._Label>) -> some View {
        configuration
            .padding()
            .background(Color(.systemBackground))
            .cornerRadius(10)
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(Color.gray.opacity(0.3), lineWidth: 1)
            )
    }
}

// MARK: - Password Strength View

struct PasswordStrengthView: View {
    let password: String
    
    var strength: PasswordStrength {
        calculateStrength(password)
    }
    
    enum PasswordStrength {
        case weak, medium, strong
        
        var color: Color {
            switch self {
            case .weak: return .red
            case .medium: return .orange
            case .strong: return .green
            }
        }
        
        var text: String {
            switch self {
            case .weak: return "Weak"
            case .medium: return "Medium"
            case .strong: return "Strong"
            }
        }
        
        var progress: Double {
            switch self {
            case .weak: return 0.33
            case .medium: return 0.66
            case .strong: return 1.0
            }
        }
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Password Strength:")
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                Text(strength.text)
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundColor(strength.color)
            }
            
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.gray.opacity(0.2))
                        .frame(height: 8)
                    
                    RoundedRectangle(cornerRadius: 4)
                        .fill(strength.color)
                        .frame(width: geometry.size.width * strength.progress, height: 8)
                        .animation(.easeInOut, value: strength.progress)
                }
            }
            .frame(height: 8)
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(10)
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(Color.gray.opacity(0.3), lineWidth: 1)
        )
    }
    
    private func calculateStrength(_ password: String) -> PasswordStrength {
        var score = 0
        
        if password.count >= 8 { score += 1 }
        if password.count >= 12 { score += 1 }
        if password.rangeOfCharacter(from: .uppercaseLetters) != nil { score += 1 }
        if password.rangeOfCharacter(from: .lowercaseLetters) != nil { score += 1 }
        if password.rangeOfCharacter(from: .decimalDigits) != nil { score += 1 }
        if password.rangeOfCharacter(from: CharacterSet(charactersIn: "!@#$%^&*()_+-=[]{}|;:,.<>?")) != nil { score += 1 }
        
        if score <= 2 {
            return .weak
        } else if score <= 4 {
            return .medium
        } else {
            return .strong
        }
    }
}

// MARK: - Preview

struct AddPasswordView_Previews: PreviewProvider {
    static var previews: some View {
        AddPasswordView()
            .environmentObject(PasswordViewModel())
    }
}
