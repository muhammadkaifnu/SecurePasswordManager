//
//  KeychainManager.swift
//  SecurePasswordManager
//
//  Handles secure storage and retrieval of passwords using iOS Keychain
//

import Foundation
import Security

enum KeychainError: Error {
    case duplicateItem
    case itemNotFound
    case invalidData
    case unhandledError(status: OSStatus)
    
    var localizedDescription: String {
        switch self {
        case .duplicateItem:
            return "An account with this name already exists"
        case .itemNotFound:
            return "Password not found for this account"
        case .invalidData:
            return "Invalid data format"
        case .unhandledError(let status):
            return "Keychain error: \(status)"
        }
    }
}

class KeychainManager {
    static let shared = KeychainManager()
    
    private let service = "com.securepasswordmanager.app"
    
    private init() {}
    
    // MARK: - Save Password
    
    /// Saves a password to the Keychain for a given account
    /// - Parameters:
    ///   - password: The password to store
    ///   - account: The account name (used as the key)
    /// - Throws: KeychainError if the operation fails
    func savePassword(_ password: String, for account: String) throws {
        guard let passwordData = password.data(using: .utf8) else {
            throw KeychainError.invalidData
        }
        
        // Create query dictionary
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecValueData as String: passwordData,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        ]
        
        // Try to add the item
        let status = SecItemAdd(query as CFDictionary, nil)
        
        // Handle the result
        switch status {
        case errSecSuccess:
            return
        case errSecDuplicateItem:
            // Item already exists, try to update it
            try updatePassword(password, for: account)
        default:
            throw KeychainError.unhandledError(status: status)
        }
    }
    
    // MARK: - Retrieve Password
    
    /// Retrieves a password from the Keychain for a given account
    /// - Parameter account: The account name
    /// - Returns: The stored password
    /// - Throws: KeychainError if the operation fails
    func retrievePassword(for account: String) throws -> String {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        
        switch status {
        case errSecSuccess:
            guard let data = result as? Data,
                  let password = String(data: data, encoding: .utf8) else {
                throw KeychainError.invalidData
            }
            return password
        case errSecItemNotFound:
            throw KeychainError.itemNotFound
        default:
            throw KeychainError.unhandledError(status: status)
        }
    }
    
    // MARK: - Update Password
    
    /// Updates an existing password in the Keychain
    /// - Parameters:
    ///   - password: The new password
    ///   - account: The account name
    /// - Throws: KeychainError if the operation fails
    private func updatePassword(_ password: String, for account: String) throws {
        guard let passwordData = password.data(using: .utf8) else {
            throw KeychainError.invalidData
        }
        
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        
        let attributes: [String: Any] = [
            kSecValueData as String: passwordData
        ]
        
        let status = SecItemUpdate(query as CFDictionary, attributes as CFDictionary)
        
        guard status == errSecSuccess else {
            throw KeychainError.unhandledError(status: status)
        }
    }
    
    // MARK: - Delete Password
    
    /// Deletes a password from the Keychain
    /// - Parameter account: The account name
    /// - Throws: KeychainError if the operation fails
    func deletePassword(for account: String) throws {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        
        let status = SecItemDelete(query as CFDictionary)
        
        switch status {
        case errSecSuccess, errSecItemNotFound:
            // Success or item already deleted
            return
        default:
            throw KeychainError.unhandledError(status: status)
        }
    }
    
    // MARK: - Retrieve All Accounts
    
    /// Retrieves all account names stored in the Keychain
    /// - Returns: Array of account names
    /// - Throws: KeychainError if the operation fails
    func retrieveAllAccounts() throws -> [String] {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecReturnAttributes as String: true,
            kSecMatchLimit as String: kSecMatchLimitAll
        ]
        
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        
        switch status {
        case errSecSuccess:
            guard let items = result as? [[String: Any]] else {
                return []
            }
            
            let accounts = items.compactMap { item -> String? in
                return item[kSecAttrAccount as String] as? String
            }
            
            return accounts.sorted()
            
        case errSecItemNotFound:
            return []
            
        default:
            throw KeychainError.unhandledError(status: status)
        }
    }
    
    // MARK: - Delete All Passwords
    
    /// Deletes all passwords from the Keychain (useful for testing or reset)
    /// - Throws: KeychainError if the operation fails
    func deleteAllPasswords() throws {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service
        ]
        
        let status = SecItemDelete(query as CFDictionary)
        
        switch status {
        case errSecSuccess, errSecItemNotFound:
            return
        default:
            throw KeychainError.unhandledError(status: status)
        }
    }
}
