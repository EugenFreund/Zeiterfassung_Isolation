# Implementation Plan

- [x] 1. Add dependencies and update pubspec.yaml





  - Add flutter_secure_storage package for encrypted storage
  - Add logger package for structured logging
  - Run flutter pub get to install dependencies
  - _Requirements: 6.1, 6.2_

- [x] 2. Implement core data models






  - [x] 2.1 Create UserProfile model with JSON serialization

    - Write UserProfile class in lib/models/user_profile.dart
    - Implement toJson() and fromJson() methods
    - Add validation for required fields
    - _Requirements: 1.4_

  - [x] 2.2 Create authentication request/response models

    - Write AuthRequest class for user verification
    - Write AuthResponse class for backend responses
    - Write PasswordSetupRequest class for password setup
    - Implement JSON serialization for all models
    - _Requirements: 3.1, 3.2, 3.3_

  - [x] 2.3 Create auth error types and exceptions

    - Define AuthErrorType enum with all error cases
    - Implement AuthException class
    - Create ErrorMessageMapper for user-friendly messages
    - _Requirements: 8.1, 8.2, 8.3_

- [x] 3. Implement SecureStorageService




  - [x] 3.1 Create SecureStorageService class

    - Write SecureStorageService in lib/services/secure_storage_service.dart
    - Initialize FlutterSecureStorage instance
    - Implement saveUserProfile() method with JSON encoding
    - Implement getUserProfile() method with JSON decoding
    - Implement deleteUserProfile() method
    - Implement hasUserProfile() method
    - _Requirements: 1.1, 1.4, 6.1, 6.2, 6.3_
  - [ ]* 3.2 Write unit tests for SecureStorageService
    - Create test file test/services/secure_storage_service_test.dart
    - Mock FlutterSecureStorage
    - Test profile save, load, delete operations
    - Test error handling for corrupted data
    - _Requirements: 1.4, 6.1_

- [x] 4. Implement PasswordValidator



  - [x] 4.1 Create PasswordValidator utility class


    - Write PasswordValidator in lib/utils/password_validator.dart
    - Implement validate() method with all checks
    - Implement hasMinLength() for 8+ characters
    - Implement hasMixedCase() for upper/lowercase
    - Implement hasNumbers() for digit check
    - Implement getStrengthFeedback() for user feedback
    - Define ValidationResult and PasswordStrength classes
    - _Requirements: 4.3, 4.4, 8.3_
  - [ ]* 4.2 Write unit tests for PasswordValidator
    - Create test file test/utils/password_validator_test.dart
    - Test all validation rules
    - Test edge cases (empty, very long passwords)
    - Test feedback generation
    - _Requirements: 4.3_

- [x] 5. Extend NetworkService for authentication endpoints




  - [x] 5.1 Add verifyUser method to NetworkService

    - Extend lib/services/network_service.dart
    - Implement verifyUser() method with POST request
    - Add proper error handling and timeout
    - Parse AuthResponse from JSON
    - _Requirements: 3.1, 3.2, 3.3, 3.5_

  - [x] 5.2 Add setPassword method to NetworkService


    - Implement setPassword() method with POST request
    - Add proper error handling
    - Return success/failure status
    - _Requirements: 4.5_
  - [ ]* 5.3 Write unit tests for new NetworkService methods
    - Create test file test/services/network_service_auth_test.dart
    - Mock HTTP client
    - Test successful verification
    - Test failed verification
    - Test network errors




    - Test password setup
    - _Requirements: 3.1, 3.2, 3.3, 4.5_

- [x] 6. Implement AuthService

  - [x] 6.1 Create AuthService class

    - Write AuthService in lib/services/auth_service.dart
    - Inject NetworkService and SecureStorageService dependencies
    - Implement verifyUser() method calling NetworkService
    - Implement setPassword() method calling NetworkService
    - Implement createLocalProfile() method using SecureStorageService
    - Implement logout() method to delete local profile
    - Add comprehensive error handling with AuthException
    - _Requirements: 3.1, 3.2, 3.3, 4.5, 4.6, 6.4_
  - [x]* 6.2 Write unit tests for AuthService




    - Create test file test/services/auth_service_test.dart
    - Mock NetworkService and SecureStorageService
    - Test complete auth flow
    - Test error scenarios
    - Test logout functionality
    - _Requirements: 3.1, 3.2, 3.3, 4.5_

- [x] 7. Implement ProfileService


  - [x] 7.1 Create ProfileService class

    - Write ProfileService in lib/services/profile_service.dart


    - Inject SecureStorageService dependency
    - Implement getCurrentProfile() method
    - Implement updateProfile() method
    - Implement isProfileSetup() method
    - _Requirements: 1.1, 1.2, 1.3_
  - [ ]* 7.2 Write unit tests for ProfileService
    - Create test file test/services/profile_service_test.dart
    - Mock SecureStorageService
    - Test profile operations
    - _Requirements: 1.1, 1.2_

- [x] 8. Implement AuthStateNotifier for state management

  - [x] 8.1 Create AuthState and AuthStep classes

    - Write AuthState class in lib/models/auth_state.dart
    - Define AuthStep enum (checkingProfile, welcome, verifying, passwordSetup, authenticated)
    - Implement copyWith() method for immutable updates
    - _Requirements: 1.1, 1.2, 1.3_
  - [x] 8.2 Create AuthStateNotifier provider


    - Write AuthStateNotifier in lib/providers/auth_state_notifier.dart
    - Extend ChangeNotifier
    - Inject AuthService and ProfileService dependencies
    - Implement initialize() method to check profile status
    - Implement verifyUser() method with loading states
    - Implement setupPassword() method with loading states
    - Implement logout() method
    - Add proper error handling and state updates
    - _Requirements: 1.1, 1.2, 1.3, 2.1, 2.5, 3.1, 4.1, 4.6_
  - [ ]* 8.3 Write unit tests for AuthStateNotifier
    - Create test file test/providers/auth_state_notifier_test.dart
    - Mock AuthService and ProfileService
    - Test state transitions
    - Test error handling
    - _Requirements: 1.1, 1.2, 1.3_





- [ ] 9. Implement WelcomeScreen UI
  - [ ] 9.1 Create WelcomeScreen widget
    - Write WelcomeScreen in lib/widgets/welcome_screen.dart
    - Create StatefulWidget with form
    - Add TextFormFields for firstName, lastName, initialPassword
    - Implement input validation (non-empty, min length)
    - Add submit button with enabled/disabled state
    - Connect to AuthStateNotifier for verification
    - Display loading indicator during verification
    - Display error messages from state
    - _Requirements: 2.1, 2.2, 2.3, 2.4, 2.5, 3.4, 8.2, 8.4_
  - [ ]* 9.2 Write widget tests for WelcomeScreen
    - Create test file test/widgets/welcome_screen_test.dart
    - Test input validation


    - Test button states
    - Test error display
    - Test loading states
    - _Requirements: 2.2, 2.3, 2.4_

- [x] 10. Implement PasswordSetupScreen UI

  - [x] 10.1 Create PasswordSetupScreen widget

    - Write PasswordSetupScreen in lib/widgets/password_setup_screen.dart
    - Create StatefulWidget with form
    - Add TextFormFields for newPassword and confirmPassword
    - Integrate PasswordValidator for real-time validation
    - Add password strength indicator with visual feedback
    - Implement password matching validation
    - Add submit button with enabled/disabled state
    - Connect to AuthStateNotifier for password setup
    - Display loading indicator during setup
    - Display error messages from state
    - _Requirements: 4.1, 4.2, 4.3, 4.4, 4.5, 8.3, 8.4_
  - [ ]* 10.2 Write widget tests for PasswordSetupScreen
    - Create test file test/widgets/password_setup_screen_test.dart
    - Test password validation
    - Test strength indicator
    - Test password matching
    - Test button states
    - _Requirements: 4.2, 4.3, 4.4_

- [x] 11. Implement AuthGate routing logic


  - [x] 11.1 Create AuthGate widget


    - Write AuthGate in lib/widgets/auth_gate.dart
    - Create StatelessWidget consuming AuthStateNotifier
    - Implement routing logic based on AuthStep
    - Route to LoadingScreen for checkingProfile
    - Route to WelcomeScreen for welcome
    - Route to PasswordSetupScreen for passwordSetup
    - Route to MainScreen for authenticated
    - _Requirements: 1.2, 1.3_

  - [x] 11.2 Create LoadingScreen widget

    - Write LoadingScreen in lib/widgets/loading_screen.dart
    - Display centered CircularProgressIndicator
    - Add app logo or branding (optional)
    - _Requirements: 8.4_

- [x] 12. Update main.dart to integrate authentication



  - [x] 12.1 Modify main.dart initialization


    - Update lib/main.dart
    - Initialize SecureStorageService in main()
    - Create AuthService instance with dependencies
    - Create ProfileService instance
    - Create AuthStateNotifier with services
    - Add AuthStateNotifier to MultiProvider
    - Call authStateNotifier.initialize() before runApp
    - Replace home with AuthGate widget
    - _Requirements: 1.1, 1.2, 1.3_


  - [ ] 12.2 Update AppStateNotifier to use UserProfile
    - Modify lib/providers/app_state_notifier.dart
    - Inject ProfileService dependency
    - Load userId from UserProfile instead of AppConfig
    - Update TimeService initialization to use profile userId
    - _Requirements: 1.4_

- [ ] 13. Add logging infrastructure
  - [ ] 13.1 Create logger utility
    - Write AppLogger in lib/utils/app_logger.dart
    - Initialize Logger instance with appropriate level
    - Create helper methods for different log levels
    - Ensure no sensitive data (passwords) are logged
    - _Requirements: 8.1, 8.2_
  - [ ] 13.2 Integrate logging in services
    - Add logging to AuthService for auth attempts
    - Add logging to NetworkService for API calls
    - Add logging to SecureStorageService for storage operations
    - Log all errors with context
    - _Requirements: 8.1, 8.2_

- [ ] 14. Handle edge cases and error scenarios
  - [ ] 14.1 Add network connectivity checks
    - Update AuthService to check connectivity before API calls
    - Display appropriate error message when offline
    - _Requirements: 3.5, 8.1_
  - [ ] 14.2 Add timeout handling
    - Ensure all network requests have 10-second timeout
    - Display timeout error message to user
    - _Requirements: 3.5_
  - [ ] 14.3 Add input sanitization
    - Sanitize user inputs in WelcomeScreen
    - Trim whitespace from firstName and lastName
    - Validate input lengths
    - _Requirements: 2.3_

- [ ] 15. Update app configuration
  - [ ] 15.1 Remove hardcoded mitarbeiterId from AppConfig
    - Update lib/config/app_config.dart
    - Remove or deprecate mitarbeiterId constant
    - Add comment explaining migration to UserProfile
    - _Requirements: 1.4_
  - [ ] 15.2 Update secrets configuration
    - Ensure webhook URLs for auth endpoints are configured
    - Document required backend endpoints in README
    - _Requirements: 3.1, 4.5_

- [ ] 16. Integration testing and final wiring
  - [ ] 16.1 Test complete authentication flow
    - Manually test app startup with no profile
    - Test WelcomeScreen input and validation
    - Test backend verification (requires backend setup)
    - Test PasswordSetupScreen and password validation
    - Test successful profile creation and navigation to MainScreen
    - _Requirements: 1.1, 1.2, 1.3, 2.1, 2.5, 3.1, 4.1, 4.6_
  - [ ] 16.2 Test error scenarios
    - Test with invalid credentials
    - Test with network disconnected
    - Test with weak passwords
    - Test with mismatched passwords
    - Verify error messages are user-friendly
    - _Requirements: 3.4, 8.1, 8.2, 8.3_
  - [ ] 16.3 Test logout functionality
    - Add logout button to MainScreen (or settings)
    - Test logout deletes local profile
    - Test app returns to WelcomeScreen after logout
    - _Requirements: 6.4_
  - [ ] 16.4 Test app restart with existing profile
    - Close and restart app with saved profile
    - Verify app navigates directly to MainScreen
    - Verify profile data is loaded correctly
    - _Requirements: 1.2, 1.3_
