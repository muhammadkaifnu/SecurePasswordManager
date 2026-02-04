//
//  BiometricAuthManager.swift
//  SecurePasswordManager
//
//  Handles Face ID and Touch ID authentication
//

import Foundation
import LocalAuthentication

enum BiometricType {
    case faceID
    case touchID
    case none
}

enum BiometricError: Error {
    case notAvailable
    case notEnrolled
    case authenticationFailed
    case faceIDFailed
    case touchIDFailed
    case passcodeFailed
    case userCancel
    case userFallback
    case systemCancel
    case passcodeNotSet
    case biometryLockout
    case unknown
    
    var localizedDescription: String {
        switch self {
        case .notAvailable:
            return "Biometric authentication is not available on this device"
        case .notEnrolled:
            return "No biometric authentication is enrolled. Please set up Face ID or Touch ID in Settings"
        case .authenticationFailed:
            return "Authentication failed. Please try again"
        case .faceIDFailed:
            return "❌ Face ID Not Recognized\n\nThe face does not match. Please try again or use your passcode."
        case .touchIDFailed:
            return "❌ Touch ID Not Recognized\n\nThe fingerprint does not match. Please try again or use your passcode."
        case .passcodeFailed:
            return "❌ Incorrect Passcode\n\nThe passcode you entered is not valid. Please try again with the correct device passcode."
        case .userCancel:
            return "Authentication was cancelled"
        case .userFallback:
            return "User chose to use fallback authentication"
        case .systemCancel:
            return "Authentication was cancelled by the system"
        case .passcodeNotSet:
            return "Passcode is not set on the device"
        case .biometryLockout:
            return "🔒 Too Many Failed Attempts\n\nBiometric authentication is temporarily locked. Please wait a moment and try again, or use your passcode."
        case .unknown:
            return "An unknown error occurred"
        }
    }
}

class BiometricAuthManager: ObservableObject {
    static let shared = BiometricAuthManager()
    
    private let context = LAContext()
    private let faceIDEnabledKey = "isFaceIDEnabled"
    private let hasLaunchedBeforeKey = "hasLaunchedBefore"
    
    @Published var isAuthenticated = false
    @Published var authenticationError: BiometricError?
    @Published var isFaceIDEnabled: Bool {
        didSet {
            UserDefaults.standard.set(isFaceIDEnabled, forKey: faceIDEnabledKey)
        }
    }
    
    var hasLaunchedBefore: Bool {
        get { UserDefaults.standard.bool(forKey: hasLaunchedBeforeKey) }
        set { UserDefaults.standard.set(newValue, forKey: hasLaunchedBeforeKey) }
    }
    
    private init() {
        self.isFaceIDEnabled = UserDefaults.standard.bool(forKey: faceIDEnabledKey)
    }
    
    // MARK: - Check Biometric Availability
    
    /// Checks if biometric authentication is available on the device
    /// - Returns: BiometricType indicating the type of biometric available
    func biometricType() -> BiometricType {
        let context = LAContext()
        var error: NSError?
        
        guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) else {
            return .none
        }
        
        switch context.biometryType {
        case .faceID:
            return .faceID
        case .touchID:
            return .touchID
        case .none:
            return .none
        @unknown default:
            return .none
        }
    }
    
    /// Checks if biometric authentication is available
    /// - Returns: True if biometric authentication is available
    func isBiometricAvailable() -> Bool {
        let context = LAContext()
        var error: NSError?
        return context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error)
    }
    
    // MARK: - Authenticate
    
    /// Performs biometric authentication (Face ID or Touch ID) with passcode fallback
    /// - Parameter completion: Completion handler with success status and optional error
    func authenticate(completion: @escaping (Bool, BiometricError?) -> Void) {
        let context = LAContext()
        var error: NSError?
        
        // Set custom strings for the authentication dialog
        context.localizedCancelTitle = "Cancel"
        context.localizedFallbackTitle = "Enter Passcode"
        
        // Use deviceOwnerAuthentication to allow passcode fallback
        guard context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error) else {
            let biometricError = handleAuthenticationError(error, usedBiometric: true)
            DispatchQueue.main.async {
                self.isAuthenticated = false
                self.authenticationError = biometricError
                completion(false, biometricError)
            }
            return
        }
        
        // Determine the reason string based on biometric type
        let reason = biometricType() == .faceID
            ? "Authenticate with Face ID to access your passwords"
            : "Authenticate with Touch ID to access your passwords"
        
        // Perform authentication with biometric + passcode fallback
        context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: reason) { success, error in
            DispatchQueue.main.async {
                if success {
                    self.isAuthenticated = true
                    self.authenticationError = nil
                    completion(true, nil)
                } else {
                    // Check if user cancelled or if there was an actual failure
                    if let error = error as NSError?, error.code == LAError.userCancel.rawValue {
                        // User cancelled - just show cancel message
                        let biometricError = self.handleAuthenticationError(error, usedBiometric: true)
                        self.isAuthenticated = false
                        self.authenticationError = biometricError
                        completion(false, biometricError)
                    } else {
                        // Authentication failed - provide specific error
                        let biometricError = self.handleAuthenticationError(error as NSError?, usedBiometric: true)
                        self.isAuthenticated = false
                        self.authenticationError = biometricError
                        completion(false, biometricError)
                    }
                }
            }
        }
    }
    
    /// Authenticates using device passcode as fallback
    /// - Parameter completion: Completion handler with success status and optional error
    func authenticateWithPasscode(completion: @escaping (Bool, BiometricError?) -> Void) {
        let context = LAContext()
        var error: NSError?
        
        guard context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error) else {
            let biometricError = handleAuthenticationError(error, usedBiometric: false)
            DispatchQueue.main.async {
                self.isAuthenticated = false
                self.authenticationError = biometricError
                completion(false, biometricError)
            }
            return
        }
        
        let reason = "Authenticate to access your passwords"
        
        context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: reason) { success, error in
            DispatchQueue.main.async {
                if success {
                    self.isAuthenticated = true
                    self.authenticationError = nil
                    completion(true, nil)
                } else {
                    // Could be biometric or passcode - check error type
                    let biometricError = self.handleAuthenticationError(error as NSError?, usedBiometric: false)
                    self.isAuthenticated = false
                    self.authenticationError = biometricError
                    completion(false, biometricError)
                }
            }
        }
    }
    
    /// Authenticates using ONLY device passcode (no biometrics)
    /// Used for first-time authentication to force passcode entry
    /// Note: iOS will still show Face ID first, but user must tap "Enter Passcode" or "Use Passcode"
    /// - Parameter completion: Completion handler with success status and optional error
    func authenticateWithPasscodeOnly(completion: @escaping (Bool, BiometricError?) -> Void) {
        let context = LAContext()
        
        // Set fallback title to guide user to use passcode
        context.localizedFallbackTitle = "Enter Passcode"
        context.localizedCancelTitle = "Cancel"
        
        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error) else {
            let biometricError = handleAuthenticationError(error, usedBiometric: false)
            DispatchQueue.main.async {
                self.isAuthenticated = false
                self.authenticationError = biometricError
                completion(false, biometricError)
            }
            return
        }
        
        // Clear message telling user to use passcode
        let reason = "For first-time setup, please tap 'Enter Passcode' below to use your device passcode"
        
        context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: reason) { success, error in
            DispatchQueue.main.async {
                if success {
                    self.isAuthenticated = true
                    self.authenticationError = nil
                    completion(true, nil)
                } else {
                    // Passcode authentication failed
                    let biometricError = self.handleAuthenticationError(error as NSError?, usedBiometric: false)
                    self.isAuthenticated = false
                    self.authenticationError = biometricError
                    completion(false, biometricError)
                }
            }
        }
    }
    
    // MARK: - Logout
    
    /// Logs out the user by setting isAuthenticated to false
    func logout() {
        DispatchQueue.main.async {
            self.isAuthenticated = false
            self.authenticationError = nil
        }
    }
    
    // MARK: - Face ID Preference Management
    
    /// Enables Face ID for future authentication
    func enableFaceID() {
        isFaceIDEnabled = true
    }
    
    /// Disables Face ID, will use passcode instead
    func disableFaceID() {
        isFaceIDEnabled = false
    }
    
    /// Marks that the app has been launched before
    func markAsLaunched() {
        hasLaunchedBefore = true
    }
    
    // MARK: - Error Handling
    
    /// Converts LAError to BiometricError with specific messages
    /// - Parameters:
    ///   - error: The NSError from LocalAuthentication
    ///   - usedBiometric: Whether biometric authentication was attempted
    /// - Returns: Corresponding BiometricError
    private func handleAuthenticationError(_ error: NSError?, usedBiometric: Bool = true) -> BiometricError {
        guard let error = error else {
            return .unknown
        }
        
        switch error.code {
        case LAError.biometryNotAvailable.rawValue:
            return .notAvailable
        case LAError.biometryNotEnrolled.rawValue:
            return .notEnrolled
        case LAError.authenticationFailed.rawValue:
            // Provide specific error based on authentication method
            if usedBiometric {
                // Check which biometric type failed
                let bioType = biometricType()
                if bioType == .faceID {
                    return .faceIDFailed
                } else if bioType == .touchID {
                    return .touchIDFailed
                } else {
                    return .authenticationFailed
                }
            } else {
                // Passcode authentication failed
                return .passcodeFailed
            }
        case LAError.userCancel.rawValue:
            return .userCancel
        case LAError.userFallback.rawValue:
            return .userFallback
        case LAError.systemCancel.rawValue:
            return .systemCancel
        case LAError.passcodeNotSet.rawValue:
            return .passcodeNotSet
        case LAError.biometryLockout.rawValue:
            return .biometryLockout
        default:
            return .unknown
        }
    }
    
    // MARK: - Helper Methods
    
    /// Returns a user-friendly string describing the biometric type
    /// - Returns: String describing the biometric type
    func biometricTypeString() -> String {
        switch biometricType() {
        case .faceID:
            return "Face ID"
        case .touchID:
            return "Touch ID"
        case .none:
            return "Biometric Authentication"
        }
    }
}
