# Implementation Plan

- [x] 1. Extend data models and core infrastructure





  - Update UserProfile model to include role field
  - Create RoleService for role validation and permission checking
  - Extend AuthResponse model to include role information
  - _Requirements: 1.1, 1.2, 1.3, 1.4, 6.1, 6.2, 6.3_

- [x] 1.1 Update UserProfile model with role support


  - Add `rolle` field to UserProfile class
  - Update fromJson and toJson methods to handle role field
  - Set default role to 'user' when role is not provided
  - _Requirements: 1.1, 6.1, 6.2_

- [x] 1.2 Create RoleService for permission management


  - Implement isAdmin() method to check if user has admin role
  - Create canAccessAdminFeatures() method for UI permission checks
  - Add getAvailableRoles() method returning ['admin', 'user']
  - _Requirements: 1.2, 1.3, 7.1, 7.2_

- [x] 1.3 Extend AuthResponse model for role information


  - Update AuthResponse.fromJson to parse role from backend response
  - Ensure role is included in profile object
  - Handle missing role gracefully with 'user' default
  - _Requirements: 6.1, 6.2, 6.3_

- [ ]* 1.4 Write unit tests for role management
  - Test RoleService methods with different user roles
  - Test UserProfile serialization with role field
  - Test AuthResponse parsing with and without role data
  - _Requirements: 1.1, 1.2, 1.3_

- [x] 2. Implement admin UI components and navigation





  - Extend MainScreen to show admin tab for administrators
  - Create AdminScreen with overview of admin functions
  - Implement conditional navigation based on user role
  - _Requirements: 2.1, 2.2, 2.3, 2.4_

- [x] 2.1 Extend MainScreen with conditional admin tab


  - Add admin tab to TabBar when user has admin role
  - Position admin tab as first tab (left of Stempeln)
  - Use admin_panel_settings icon for admin tab
  - Hide admin tab completely for non-admin users
  - _Requirements: 2.1, 2.2, 2.4_

- [x] 2.2 Create AdminScreen with main admin functions


  - Design admin dashboard with user management options
  - Add quick action buttons for common admin tasks
  - Include user statistics and overview information
  - Implement proper error handling and loading states
  - _Requirements: 2.3, 5.1, 8.1, 8.3_

- [x] 2.3 Implement role-based navigation logic


  - Check user role in MainScreen initState
  - Update tab controller to handle dynamic tab count
  - Ensure proper tab indexing when admin tab is hidden
  - _Requirements: 2.1, 2.2, 7.1_

- [ ]* 2.4 Write UI tests for admin navigation
  - Test admin tab visibility for admin users
  - Test admin tab hidden for regular users
  - Test navigation between admin and other tabs
  - _Requirements: 2.1, 2.2, 2.3_

- [x] 3. Create user management functionality





  - Implement UserManagementScreen for user overview
  - Create user list with role indicators and actions
  - Add search and filter capabilities for user list
  - _Requirements: 5.1, 5.2, 5.3, 5.4_

- [x] 3.1 Create AdminUser model for user management


  - Define AdminUser class with id, name, role, status fields
  - Implement fromJson method for API response parsing
  - Add helper methods for role display and status checking
  - _Requirements: 5.1, 5.2_

- [x] 3.2 Implement UserManagementScreen


  - Create screen with user list using ListView.builder
  - Display user name, role badge, and activation status
  - Add floating action button for creating new users
  - Implement pull-to-refresh for user list updates
  - _Requirements: 5.1, 5.2, 5.3, 5.4_

- [x] 3.3 Add user search and filtering

  - Implement search bar for filtering users by name
  - Add role filter dropdown (All, Admin, User)
  - Create status filter for activated/deactivated users
  - Update list dynamically based on filter criteria
  - _Requirements: 5.1, 5.3_

- [ ]* 3.4 Write tests for user management UI
  - Test user list rendering with different user data
  - Test search functionality with various queries
  - Test filter functionality for roles and status
  - _Requirements: 5.1, 5.2, 5.3_

- [x] 4. Implement password reset functionality





  - Create password reset dialog with user selection
  - Implement AdminService method for password reset API calls
  - Add confirmation dialog and success/error feedback
  - _Requirements: 3.1, 3.2, 3.3, 3.4, 3.5_

- [x] 4.1 Create PasswordResetDialog component


  - Design dialog with user selection dropdown
  - Add confirmation step with user details display
  - Implement loading state during reset operation
  - Show success dialog with temporary password
  - _Requirements: 3.1, 3.2, 3.3, 3.4_

- [x] 4.2 Implement password reset in AdminService


  - Create resetUserPassword method with API call
  - Handle network errors and server responses
  - Return temporary password on successful reset
  - Implement proper error handling with specific messages
  - _Requirements: 3.3, 3.4, 3.5, 8.1, 8.2_

- [x] 4.3 Add password reset to user management screen


  - Add reset password action to user list items
  - Integrate PasswordResetDialog with user selection
  - Display success/error messages using SnackBar
  - Update user list after successful password reset
  - _Requirements: 3.1, 3.2, 3.4, 5.3_

- [ ]* 4.4 Write tests for password reset functionality
  - Test password reset dialog user interaction
  - Test AdminService password reset API calls
  - Test error handling for failed reset attempts
  - _Requirements: 3.1, 3.2, 3.3, 3.5_

- [x] 5. Implement user creation functionality





  - Create CreateUserDialog with form validation
  - Implement user creation API in AdminService
  - Add form validation and error handling
  - _Requirements: 4.1, 4.2, 4.3, 4.4, 4.5, 4.6_

- [x] 5.1 Create CreateUserDialog component


  - Design form with vorname, nachname, and role fields
  - Implement form validation for required fields
  - Add role selection dropdown with admin/user options
  - Include cancel and create action buttons
  - _Requirements: 4.1, 4.2_

- [x] 5.2 Implement user creation in AdminService


  - Create createUser method with API call to backend
  - Handle CreateUserRequest and CreateUserResponse models
  - Implement error handling for duplicate users and validation
  - Return user credentials on successful creation
  - _Requirements: 4.3, 4.4, 4.5, 4.6_

- [x] 5.3 Add user creation to admin screens


  - Integrate CreateUserDialog in UserManagementScreen
  - Add floating action button to trigger user creation
  - Display success dialog with new user credentials
  - Refresh user list after successful creation
  - _Requirements: 4.1, 4.4, 5.1_

- [x] 5.4 Implement CreateUserRequest and CreateUserResponse models


  - Create request model with vorname, nachname, rolle fields
  - Create response model with userId, temporaryPassword fields
  - Add JSON serialization methods for API communication
  - Include validation and error handling in models
  - _Requirements: 4.3, 4.4, 4.5_

- [ ]* 5.5 Write tests for user creation functionality
  - Test CreateUserDialog form validation
  - Test AdminService user creation API calls
  - Test duplicate user handling and error messages
  - _Requirements: 4.1, 4.2, 4.5, 4.6_

- [x] 6. Create backend workflows for admin functions



  - Create Get All Users workflow for user management
  - Implement Reset Password workflow with admin validation
  - Create User Creation workflow with role assignment
  - _Requirements: 6.4, 7.3_

- [x] 6.1 Create Get All Users n8n workflow


  - Design workflow to fetch all users from database
  - Include role information in user data response
  - Add admin role validation for API access
  - Return formatted user list with status information
  - _Requirements: 5.1, 5.2, 7.3_



- [x] 6.2 Create Reset Password n8n workflow


  - Implement workflow to reset user password in database
  - Generate secure temporary password
  - Validate admin permissions before executing reset
  - Return temporary password in response
  - _Requirements: 3.3, 3.4, 7.3_

- [x] 6.3 Create User Creation n8n workflow


  - Design workflow to insert new user into database
  - Set default role and generate temporary password
  - Check for duplicate users before creation
  - Return user ID and credentials on success
  - _Requirements: 4.3, 4.4, 4.6, 6.3_

- [x] 6.4 Update existing auth workflows for role support


  - Modify User Verification workflow to include role in response
  - Update User Login workflow to return role information
  - Ensure User Check workflow handles role data
  - Add role field to all user-related API responses
  - _Requirements: 6.1, 6.2, 6.3, 6.4_

- [ ]* 6.5 Test backend workflows with admin scenarios
  - Test Get All Users with admin and non-admin access
  - Test Reset Password with proper admin validation
  - Test User Creation with duplicate user scenarios
  - _Requirements: 7.3, 4.6, 5.2_

- [x] 7. Implement security and access control


  - Add role validation to all admin API calls
  - Implement frontend permission checks
  - Add error handling for unauthorized access
  - _Requirements: 7.1, 7.2, 7.3, 7.4_

- [x] 7.1 Implement frontend permission checks

  - Add role validation before showing admin UI components
  - Check permissions before making admin API calls
  - Redirect unauthorized users with appropriate messages
  - Implement consistent permission checking across app
  - _Requirements: 7.1, 7.2, 7.4_

- [x] 7.2 Add backend role validation to admin APIs



  - Validate admin role in all admin workflow endpoints
  - Return HTTP 403 for unauthorized access attempts
  - Log unauthorized access attempts for security monitoring
  - Ensure consistent role checking across all admin functions
  - _Requirements: 7.3, 7.4_

- [x] 7.3 Implement comprehensive error handling


  - Add specific error messages for different failure scenarios
  - Implement user-friendly error displays in admin UI
  - Handle network errors with retry mechanisms
  - Add loading states for all admin operations
  - _Requirements: 8.1, 8.2, 8.3, 8.4_

- [ ]* 7.4 Write security tests for access control
  - Test unauthorized access attempts to admin functions
  - Test role validation in backend workflows
  - Test frontend permission checks with different user roles
  - _Requirements: 7.1, 7.2, 7.3, 7.4_

- [x] 8. Integrate admin functionality with existing app





  - Update NetworkService with admin API endpoints
  - Extend Secrets configuration for admin URLs
  - Wire up admin services with dependency injection
  - _Requirements: 8.1, 8.2_

- [x] 8.1 Extend NetworkService for admin APIs


  - Add getAllUsers method for user management API
  - Add resetUserPassword method for password reset API
  - Add createUser method for user creation API
  - Include proper error handling and timeout configuration
  - _Requirements: 3.3, 4.3, 5.2_


- [x] 8.2 Update Secrets configuration for admin endpoints

  - Add getAllUsersUrl configuration field
  - Add resetPasswordUrl configuration field
  - Add createUserUrl configuration field
  - Ensure all admin URLs are properly configured
  - _Requirements: 6.1, 6.2, 6.3_

- [x] 8.3 Create AdminService with dependency injection


  - Implement AdminService class with NetworkService dependency
  - Add all admin-related API methods
  - Include proper error handling and response parsing
  - Wire up service in main app dependency injection
  - _Requirements: 3.3, 4.3, 5.2_

- [x] 8.4 Update app initialization for admin features


  - Ensure admin services are properly initialized
  - Update provider setup for admin state management
  - Test admin feature integration with existing app flow
  - Verify role-based navigation works end-to-end
  - _Requirements: 2.1, 2.2, 7.1_

- [ ]* 8.5 Write integration tests for admin system
  - Test complete admin workflow from login to user management
  - Test admin tab visibility and navigation
  - Test admin API integration with backend
  - _Requirements: 2.1, 3.1, 4.1, 5.1_