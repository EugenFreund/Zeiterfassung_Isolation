# Implementation Plan

- [x] 1. Setup Flutter dependencies and infrastructure





  - Add required packages for REST API integration and JWT handling
  - Configure development and production API endpoints
  - Setup service locator pattern for dependency injection
  - _Requirements: 1.1, 1.2, 8.1, 8.2_

- [x] 1.1 Add required Flutter packages


  - Add dio package for HTTP client with interceptors
  - Add flutter_secure_storage for JWT token storage
  - Add get_it package for dependency injection
  - Add json_annotation and json_serializable for model generation
  - _Requirements: 1.1, 3.1, 4.1_

- [x] 1.2 Create API configuration classes


  - Create ApiConfig class with development and production URLs
  - Setup environment-specific configuration loading
  - Add API versioning support (v1 endpoints)
  - Configure timeout and retry policies
  - _Requirements: 8.1, 8.2, 8.3, 8.4_



- [x] 1.3 Setup service locator and dependency injection


  - Create ServiceLocator class for service registration
  - Register ApiClient, TokenManager, and service classes



  - Configure singleton pattern for shared services
  - Setup proper service disposal and cleanup
  - _Requirements: 4.1, 5.1_

- [ ] 2. Implement JWT token management



  - Create TokenManager class for secure token storage and validation
  - Implement automatic token expiry handling
  - Add token refresh logic and logout functionality
  - _Requirements: 3.1, 3.2, 3.3, 3.4_



- [x] 2.1 Create TokenManager class


  - Implement secure token storage using FlutterSecureStorage
  - Add JWT token decoding for expiry validation
  - Create methods for saveToken(), getToken(), clearToken()
  - Add token expiry checking and automatic cleanup


  - _Requirements: 3.1, 3.3, 3.4_

- [x] 2.2 Implement JWT token validation


  - Add JWT payload decoding for expiry and claims

  - Implement automatic token expiry detection
  - Create token validation before API calls
  - Add error handling for invalid or expired tokens
  - _Requirements: 3.2, 3.3_




- [-] 2.3 Add automatic logout on token expiry

  - Implement global token expiry detection
  - Create automatic logout and navigation to login screen
  - Add user notification for session expiry


  - Ensure secure cleanup of all user data on logout
  - _Requirements: 3.3, 3.4_

- [x] 3. Create modern HTTP client with interceptors



  - Implement ApiClient class with Dio and JWT interceptors
  - Add request/response logging and error handling
  - Create typed HTTP methods for different response types
  - _Requirements: 1.1, 1.2, 4.1, 4.2_


- [x] 3.1 Implement ApiClient base class
  - Create ApiClient with Dio configuration and base URL
  - Setup request/response interceptors for JWT tokens
  - Add Content-Type and Accept headers automatically
  - Configure timeout settings and retry policies
  - _Requirements: 1.1, 4.1, 4.2_

- [x] 3.2 Add JWT authentication interceptor
  - Implement automatic JWT token injection in Authorization header
  - Add token validation before each request
  - Handle 401 responses with automatic logout
  - Create request retry logic for token refresh scenarios
  - _Requirements: 1.1, 3.1, 3.2, 3.3_

- [x] 3.3 Implement error handling and logging
  - Create comprehensive error mapping from HTTP status codes
  - Add request/response logging for debugging
  - Implement network error detection and user feedback
  - Create structured error responses for UI handling
  - _Requirements: 2.1, 2.2, 4.3_

- [x] 3.4 Create typed HTTP methods


  - Implement generic post<T>(), get<T>(), put<T>(), delete<T>() methods
  - Add automatic JSON serialization/deserialization
  - Create response type validation and error handling
  - Add support for query parameters and request bodies
  - _Requirements: 4.1, 4.2, 6.1_




- [ ] 4. Update Flutter models for ASP.NET API compatibility
  - Create new response models matching ASP.NET API format
  - Update existing models with proper JSON serialization
  - Add validation and error handling to models
  - _Requirements: 2.1, 2.2, 6.1, 6.2_





- [ ] 4.1 Create new authentication response models
  - Implement LoginResponse model with JWT token and user data
  - Create ApiResponse<T> wrapper model for consistent responses
  - Update VerifyUserRequest/Response for ASP.NET format




  - Add SetPasswordRequest/Response models
  - _Requirements: 2.1, 2.2, 6.1_

- [ ] 4.2 Update time entry models
  - Create CreateTimeEntryRequest with locationInfo and deviceInfo


  - Implement TimeEntryResponse with enhanced data structure


  - Add TimeEntriesResponse for list responses with pagination
  - Create LocationInfo model for GPS data structure
  - _Requirements: 6.1, 6.2_



- [x] 4.3 Create admin management models


  - Implement AdminUserResponse for user list display
  - Create CreateUserRequest/Response for user creation
  - Add ResetPasswordResponse for password reset operations


  - Implement AdminDashboardResponse for statistics
  - _Requirements: 6.1, 6.2_

- [ ] 4.4 Add model validation and error handling
  - Implement validation methods for all request models


  - Add proper error handling for JSON parsing failures
  - Create model factory methods with error handling
  - Add toString() and equality methods for debugging
  - _Requirements: 2.3, 6.3_



- [x] 5. Refactor AuthService for REST API integration

  - Update AuthService to use JWT-based authentication
  - Implement modern login flow with token management
  - Add proper error handling and user feedback


  - _Requirements: 1.1, 2.1, 2.2, 5.1_

- [x] 5.1 Implement JWT-based login flow
  - Update loginUser() method to call /api/v1/auth/login
  - Add JWT token storage after successful login

  - Create user profile extraction from JWT claims
  - Implement proper error handling for login failures
  - _Requirements: 1.1, 2.1, 3.1, 5.1_

- [x] 5.2 Update user verification and password setup
  - Modify verifyUser() to call /api/v1/auth/verify
  - Update setPassword() to use /api/v1/auth/set-password
  - Add proper response handling for ASP.NET API format
  - Implement validation and error feedback
  - _Requirements: 2.1, 2.2, 5.1_

- [x] 5.3 Implement logout and session management
  - Create comprehensive logout() method with token cleanup
  - Add session validation and automatic logout on expiry
  - Implement user profile management with JWT data
  - Add proper state management for authentication status
  - _Requirements: 3.3, 3.4, 5.1_

- [x] 5.4 Add authentication state management


  - Implement authentication status checking
  - Create automatic login validation on app start
  - Add proper navigation handling for authentication states
  - Implement user role and permission checking
  - _Requirements: 3.1, 3.2, 5.1_

- [x] 6. Refactor TimeEntryService for REST endpoints




  - Update TimeEntryService to use REST API endpoints
  - Implement proper authentication with JWT tokens
  - Add enhanced time entry creation and retrieval
  - _Requirements: 1.1, 1.2, 5.2_

- [x] 6.1 Implement time entry creation with REST API


  - Update createTimeEntry() to call POST /api/v1/timeentries
  - Add proper request formatting with locationInfo and deviceInfo
  - Implement JWT authentication for all requests
  - Add validation and error handling for time entry creation
  - _Requirements: 1.1, 5.2_

- [x] 6.2 Update time entry retrieval methods


  - Modify getTimeEntries() to call GET /api/v1/timeentries
  - Add query parameter support for date filtering
  - Implement pagination support for large datasets
  - Create convenience methods for today/week/month queries
  - _Requirements: 1.2, 5.2_

- [x] 6.3 Add new time entry features


  - Implement getLastTimeEntry() for current status checking
  - Add getTimeEntryStatistics() for user analytics
  - Create time entry validation before submission
  - Add offline support with local caching and sync
  - _Requirements: 5.2_






- [ ] 7. Create AdminService for administrative functions

  - Implement AdminService with role-based access control
  - Add user management functionality for administrators


  - Create proper error handling for insufficient permissions
  - _Requirements: 5.3, 5.4_



- [ ] 7.1 Implement user management functions
  - Create getAllUsers() method calling GET /api/v1/admin/users


  - Implement createUser() with POST /api/v1/admin/users
  - Add getUserById() for individual user details
  - Implement updateUser() for user profile modifications
  - _Requirements: 5.3_





- [ ] 7.2 Add password management for admins
  - Implement resetUserPassword() calling POST /api/v1/admin/users/{id}/reset-password
  - Add proper error handling for user not found scenarios
  - Create secure temporary password display and copying
  - Add audit logging for admin password operations




  - _Requirements: 5.3, 5.4_

- [ ] 7.3 Implement admin dashboard functionality
  - Create getDashboardStatistics() for admin overview




  - Add getUserStatistics() for individual user analytics
  - Implement getAllTimeEntries() with filtering and pagination
  - Create admin-specific error handling and permissions
  - _Requirements: 5.3, 5.4_




- [x] 8. Update UI components for new authentication flow

  - Modify login screens to handle JWT responses
  - Update error handling throughout the app

  - Add proper loading states for async operations


  - _Requirements: 2.3, 2.4, 4.3_



- [x] 8.1 Update login and authentication screens





  - Modify SmartLoginScreen to handle JWT login responses
  - Update PasswordSetupScreen for new API format
  - Add proper error display for authentication failures
  - Implement loading states during authentication
  - _Requirements: 2.1, 2.2, 4.3_



- [ ] 8.2 Update error handling throughout the app
  - Modify error display components for new error formats
  - Add proper handling for 401 (unauthorized) responses
  - Implement user-friendly error messages


  - Create consistent error styling and presentation
  - _Requirements: 2.3, 2.4, 4.3_

- [ ] 8.3 Add session expiry handling to UI
  - Implement automatic logout dialogs for expired sessions
  - Add session timeout warnings before expiry
  - Create proper navigation flow for re-authentication
  - Add user feedback for session management
  - _Requirements: 3.3, 4.3_

- [x] 9. Update deployment and configuration




  - Configure environment-specific API endpoints

  - Update Docker and deployment configurations
  - Remove n8n dependencies from deployment
  - _Requirements: 7.1, 7.2, 7.3, 8.1_

- [x] 9.1 Configure environment-specific settings

  - Setup development API URLs pointing to local ASP.NET API
  - Configure production API URLs for deployed ASP.NET API
  - Add environment detection and automatic URL selection
  - Create configuration validation and error handling
  - _Requirements: 8.1, 8.2, 8.3, 8.4_

- [x] 9.2 Update deployment configurations


  - Modify Docker configurations to remove n8n containers
  - Update docker-compose to include only ASP.NET API and PostgreSQL
  - Configure Nginx to proxy requests to ASP.NET API
  - Add health checks for ASP.NET API endpoints


  - _Requirements: 7.1, 7.2, 7.3_


- [x] 9.3 Update CI/CD pipeline




  - Modify build scripts to use ASP.NET API endpoints
  - Update environment variable configuration
  - Add API connectivity tests to deployment pipeline
  - Create rollback procedures for failed deployments
  - _Requirements: 7.1, 7.2_

- [ ] 10. Testing and validation


  - Create comprehensive tests for new API integration
  - Test authentication flows and error scenarios
  - Validate all CRUD operations with ASP.NET API
  - _Requirements: 1.1, 2.1, 5.1, 5.2_

- [ ] 10.1 Test authentication and JWT handling
  - Test login flow with valid and invalid credentials
  - Validate JWT token storage and retrieval
  - Test automatic logout on token expiry
  - Verify role-based access control functionality
  - _Requirements: 2.1, 3.1, 5.1_

- [ ] 10.2 Test time entry operations
  - Validate time entry creation with new API format
  - Test time entry retrieval with date filtering
  - Verify GPS data handling and validation
  - Test offline functionality and sync capabilities
  - _Requirements: 1.1, 5.2_

- [ ] 10.3 Test admin functionality
  - Validate user management operations for admins
  - Test password reset functionality
  - Verify admin dashboard and statistics
  - Test permission handling for non-admin users
  - _Requirements: 5.3, 5.4_

- [ ] 10.4 Integration testing with ASP.NET API
  - Test complete user workflows end-to-end
  - Validate error handling and edge cases
  - Test performance with realistic data volumes
  - Verify security and authentication throughout the app
  - _Requirements: 1.1, 2.1, 5.1, 5.2_