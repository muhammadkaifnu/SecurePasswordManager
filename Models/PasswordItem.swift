//
//  PasswordItem.swift
//  SecurePasswordManager
//
//  Model representing a password entry
//

import Foundation

struct PasswordItem: Identifiable, Codable, Equatable {
    let id: UUID
    var accountName: String
    var dateCreated: Date
    var dateModified: Date
    
    init(id: UUID = UUID(), accountName: String, dateCreated: Date = Date(), dateModified: Date = Date()) {
        self.id = id
        self.accountName = accountName
        self.dateCreated = dateCreated
        self.dateModified = dateModified
    }
    
    // MARK: - Validation
    
    /// Validates if the account name is valid
    /// - Returns: True if valid, false otherwise
    func isAccountNameValid() -> Bool {
        return !accountName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
    
    /// Validates if a password is valid
    /// - Parameter password: The password to validate
    /// - Returns: True if valid, false otherwise
    static func isPasswordValid(_ password: String) -> Bool {
        return !password.isEmpty
    }
    
    /// Validates both account name and password
    /// - Parameters:
    ///   - accountName: The account name to validate
    ///   - password: The password to validate
    /// - Returns: Tuple with validation result and error message if invalid
    static func validate(accountName: String, password: String) -> (isValid: Bool, errorMessage: String?) {
        let trimmedAccount = accountName.trimmingCharacters(in: .whitespacesAndNewlines)
        
        if trimmedAccount.isEmpty {
            return (false, "Account name cannot be empty")
        }
        
        if password.isEmpty {
            return (false, "Password cannot be empty")
        }
        
        if trimmedAccount.count < 2 {
            return (false, "Account name must be at least 2 characters")
        }
        
        if trimmedAccount.count > 100 {
            return (false, "Account name is too long (max 100 characters)")
        }
        
        return (true, nil)
    }
    
    // MARK: - Formatting
    
    /// Returns a formatted date string
    /// - Parameter date: The date to format
    /// - Returns: Formatted date string
    static func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
    
    /// Returns relative date string (e.g., "2 days ago")
    /// - Parameter date: The date to format
    /// - Returns: Relative date string
    static func relativeDate(_ date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .full
        return formatter.localizedString(for: date, relativeTo: Date())
    }
}

// MARK: - Sample Data (for previews and testing)

extension PasswordItem {
    static var sampleData: [PasswordItem] {
        [
            PasswordItem(accountName: "Gmail", dateCreated: Date().addingTimeInterval(-86400 * 7), dateModified: Date().addingTimeInterval(-86400 * 2)),
            PasswordItem(accountName: "Facebook", dateCreated: Date().addingTimeInterval(-86400 * 14), dateModified: Date().addingTimeInterval(-86400 * 5)),
            PasswordItem(accountName: "Twitter", dateCreated: Date().addingTimeInterval(-86400 * 30), dateModified: Date().addingTimeInterval(-86400 * 10)),
            PasswordItem(accountName: "LinkedIn", dateCreated: Date().addingTimeInterval(-86400 * 60), dateModified: Date().addingTimeInterval(-86400 * 15)),
            PasswordItem(accountName: "GitHub", dateCreated: Date().addingTimeInterval(-86400 * 90), dateModified: Date().addingTimeInterval(-86400 * 20))
        ]
    }
}
