//
//  PasswordViewModel.swift
//  SecurePasswordManager
//
//  ViewModel managing password operations and state
//

import Foundation
import SwiftUI

class PasswordViewModel: ObservableObject {
    @Published var passwordItems: [PasswordItem] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var successMessage: String?
    
    private let keychainManager = KeychainManager.shared
    private let userDefaultsKey = "SavedPasswordItems"
    
    init() {
        loadPasswordItems()
    }
    
    // MARK: - Load Password Items
    
    /// Loads all password items from UserDefaults
    func loadPasswordItems() {
        isLoading = true
        errorMessage = nil
        
        // Load account metadata from UserDefaults
        if let data = UserDefaults.standard.data(forKey: userDefaultsKey),
           let items = try? JSONDecoder().decode([PasswordItem].self, from: data) {
            passwordItems = items.sorted { $0.accountName < $1.accountName }
        } else {
            passwordItems = []
        }
        
        isLoading = false
    }
    
    // MARK: - Save Password Items
    
    /// Saves password items metadata to UserDefaults
    private func savePasswordItems() {
        if let data = try? JSONEncoder().encode(passwordItems) {
            UserDefaults.standard.set(data, forKey: userDefaultsKey)
        }
    }
    
    // MARK: - Add Password
    
    /// Adds a new password entry
    /// - Parameters:
    ///   - accountName: The account name
    ///   - password: The password to store
    /// - Returns: True if successful, false otherwise
    @discardableResult
    func addPassword(accountName: String, password: String) -> Bool {
        errorMessage = nil
        successMessage = nil
        
        // Validate input
        let validation = PasswordItem.validate(accountName: accountName, password: password)
        guard validation.isValid else {
            errorMessage = validation.errorMessage
            return false
        }
        
        let trimmedAccount = accountName.trimmingCharacters(in: .whitespacesAndNewlines)
        
        // Check if account already exists
        if passwordItems.contains(where: { $0.accountName.lowercased() == trimmedAccount.lowercased() }) {
            errorMessage = "An account with this name already exists"
            return false
        }
        
        // Save to Keychain
        do {
            try keychainManager.savePassword(password, for: trimmedAccount)
            
            // Create and add the password item
            let newItem = PasswordItem(accountName: trimmedAccount)
            passwordItems.append(newItem)
            passwordItems.sort { $0.accountName < $1.accountName }
            
            // Save metadata
            savePasswordItems()
            
            successMessage = "Password saved successfully"
            return true
            
        } catch let error as KeychainError {
            errorMessage = error.localizedDescription
            return false
        } catch {
            errorMessage = "Failed to save password: \(error.localizedDescription)"
            return false
        }
    }
    
    // MARK: - Retrieve Password
    
    /// Retrieves a password for a given account
    /// - Parameter accountName: The account name
    /// - Returns: The password if found, nil otherwise
    func retrievePassword(for accountName: String) -> String? {
        errorMessage = nil
        
        do {
            let password = try keychainManager.retrievePassword(for: accountName)
            return password
        } catch let error as KeychainError {
            errorMessage = error.localizedDescription
            return nil
        } catch {
            errorMessage = "Failed to retrieve password: \(error.localizedDescription)"
            return nil
        }
    }
    
    // MARK: - Update Password
    
    /// Updates an existing password
    /// - Parameters:
    ///   - accountName: The account name
    ///   - newPassword: The new password
    /// - Returns: True if successful, false otherwise
    @discardableResult
    func updatePassword(for accountName: String, newPassword: String) -> Bool {
        errorMessage = nil
        successMessage = nil
        
        // Validate password
        guard PasswordItem.isPasswordValid(newPassword) else {
            errorMessage = "Password cannot be empty"
            return false
        }
        
        // Update in Keychain
        do {
            try keychainManager.savePassword(newPassword, for: accountName)
            
            // Update modification date
            if let index = passwordItems.firstIndex(where: { $0.accountName == accountName }) {
                passwordItems[index].dateModified = Date()
                savePasswordItems()
            }
            
            successMessage = "Password updated successfully"
            return true
            
        } catch let error as KeychainError {
            errorMessage = error.localizedDescription
            return false
        } catch {
            errorMessage = "Failed to update password: \(error.localizedDescription)"
            return false
        }
    }
    
    // MARK: - Delete Password
    
    /// Deletes a password entry
    /// - Parameter item: The password item to delete
    /// - Returns: True if successful, false otherwise
    @discardableResult
    func deletePassword(_ item: PasswordItem) -> Bool {
        errorMessage = nil
        successMessage = nil
        
        // Delete from Keychain
        do {
            try keychainManager.deletePassword(for: item.accountName)
            
            // Remove from array
            passwordItems.removeAll { $0.id == item.id }
            
            // Save metadata
            savePasswordItems()
            
            successMessage = "Password deleted successfully"
            return true
            
        } catch let error as KeychainError {
            errorMessage = error.localizedDescription
            return false
        } catch {
            errorMessage = "Failed to delete password: \(error.localizedDescription)"
            return false
        }
    }
    
    // MARK: - Delete All Passwords
    
    /// Deletes all password entries (for testing/reset)
    func deleteAllPasswords() {
        errorMessage = nil
        successMessage = nil
        
        do {
            try keychainManager.deleteAllPasswords()
            passwordItems.removeAll()
            savePasswordItems()
            successMessage = "All passwords deleted"
        } catch let error as KeychainError {
            errorMessage = error.localizedDescription
        } catch {
            errorMessage = "Failed to delete all passwords: \(error.localizedDescription)"
        }
    }
    
    // MARK: - Search
    
    /// Filters password items by search query
    /// - Parameter query: The search query
    /// - Returns: Filtered array of password items
    func searchPasswordItems(query: String) -> [PasswordItem] {
        if query.isEmpty {
            return passwordItems
        }
        
        return passwordItems.filter { item in
            item.accountName.localizedCaseInsensitiveContains(query)
        }
    }
    
    // MARK: - Clear Messages
    
    /// Clears error and success messages
    func clearMessages() {
        errorMessage = nil
        successMessage = nil
    }
    
    // MARK: - Statistics
    
    /// Returns the total number of stored passwords
    var totalPasswordsCount: Int {
        return passwordItems.count
    }
    
    /// Returns the most recently added password item
    var mostRecentItem: PasswordItem? {
        return passwordItems.max(by: { $0.dateCreated < $1.dateCreated })
    }
    
    /// Returns the most recently modified password item
    var mostRecentlyModified: PasswordItem? {
        return passwordItems.max(by: { $0.dateModified < $1.dateModified })
    }
}
