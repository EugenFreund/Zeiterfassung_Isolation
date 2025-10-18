# Implementation Plan

- [x] 1. Setup project structure and dependencies







  - Configure ASP.NET Core project with required NuGet packages
  - Setup folder structure following Clean Architecture principles
  - Configure appsettings.json for database and JWT settings
  - _Requirements: 1.1, 1.2, 6.1_

- [x] 1.1 Install and configure NuGet packages





  - Add Entity Framework Core packages for PostgreSQL
  - Add JWT authentication packages (Microsoft.AspNetCore.Authentication.JwtBearer)
  - Add AutoMapper, FluentValidation, Serilog packages
  - Add Swashbuckle.AspNetCore for OpenAPI documentation
  - _Requirements: 1.3, 5.1, 6.2_

- [x] 1.2 Create project folder structure



  - Create Controllers, Services, Models, DTOs, Data folders
  - Setup Interfaces folder for service contracts
  - Create Middleware folder for custom middleware
  - Setup Configuration folder for settings classes
  - _Requirements: 1.1_

- [x] 1.3 Configure appsettings and Program.cs


  - Setup database connection string for PostgreSQL
  - Configure JWT settings (key, issuer, audience, expiration)
  - Setup Serilog configuration for structured logging
  - Configure CORS policy for Flutter app
  - _Requirements: 1.1, 5.3, 6.1, 8.1_

- [x] 2. Implement data layer and Entity Framework setup









  - Create Entity Framework DbContext with proper configurations
  - Update existing models for Entity Framework compatibility
  - Setup database migrations and seed data
  - _Requirements: 6.1, 6.2, 6.3_

- [x] 2.1 Create ZeiterfassungDbContext


  - Implement DbContext class with DbSet properties for User and TimeEntry
  - Configure entity relationships and constraints in OnModelCreating
  - Setup JSON serialization for LocationInfo complex type
  - Add database connection configuration
  - _Requirements: 6.1, 6.2_

- [x] 2.2 Update existing models for Entity Framework


  - Modify User.cs to work with Entity Framework (add navigation properties)
  - Update TimeEntry.cs with proper foreign key relationships
  - Ensure all required attributes and constraints are properly configured
  - Add audit fields (CreatedAt, UpdatedAt) with automatic updates
  - _Requirements: 6.2_

- [x] 2.3 Create database migrations


  - Generate initial migration from existing models
  - Create seed data migration for default admin user
  - Test migration against PostgreSQL database
  - Verify all indexes and constraints are created correctly
  - _Requirements: 6.1, 6.3_

- [x] 2.4 Write unit tests for DbContext configuration






  - Test entity configurations and relationships
  - Test JSON serialization for LocationInfo
  - Test constraint validations
  - _Requirements: 6.1, 6.2_

- [-] 3. Implement authentication and JWT services



  - Create authentication service with password hashing and JWT generation
  - Implement JWT token validation and user authorization
  - Setup password validation and security policies
  - _Requirements: 2.1, 2.2, 2.4, 5.1, 5.2, 5.3_

- [x] 3.1 Create IAuthService and AuthService implementation


  - Implement VerifyUserAsync method for initial user verification
  - Create LoginAsync method with password validation and JWT generation
  - Implement SetPasswordAsync method with BCrypt password hashing
  - Add GenerateJwtTokenAsync method with user claims and role
  - _Requirements: 2.1, 2.2, 2.4, 5.1, 5.2_

- [x] 3.2 Implement JWT token generation and validation






  - Create JWT token with user ID, name, role, and expiration claims
  - Setup JWT middleware configuration in Program.cs
  - Implement token validation parameters (issuer, audience, key)
  - Add role-based authorization attributes
  - _Requirements: 5.1, 5.2, 5.3, 5.4_

- [x] 3.3 Create password security utilities


  - Implement BCrypt password hashing with salt
  - Create password strength validation (8+ chars, mixed case, numbers)
  - Implement temporary password generation (12 characters, secure random)
  - Add password reset functionality with security checks
  - _Requirements: 2.4, 2.5_

- [x] 3.4 Write unit tests for authentication services






  - Test password hashing and verification
  - Test JWT token generation and validation
  - Test user verification and login flows
  - Test password strength validation
  - _Requirements: 2.1, 2.2, 5.1, 5.2_

- [x] 4. Create DTOs and AutoMapper profiles





  - Implement all request/response DTOs for API endpoints
  - Create AutoMapper profiles for entity-to-DTO conversions
  - Add validation attributes and FluentValidation rules
  - _Requirements: 1.4, 2.3, 3.3, 4.2_

- [x] 4.1 Create authentication DTOs


  - Implement VerifyUserRequest, LoginRequest, SetPasswordRequest classes
  - Create AuthResponse, UserProfile response DTOs
  - Add validation attributes for required fields and formats
  - Implement JSON serialization attributes
  - _Requirements: 2.1, 2.3_

- [x] 4.2 Create time entry DTOs


  - Implement CreateTimeEntryRequest with validation rules
  - Create TimeEntryResponse and LocationInfoDto classes
  - Add validation for entry types (start, end, pause_start, pause_end)
  - Implement timestamp and GPS coordinate validation
  - _Requirements: 3.1, 3.3_

- [x] 4.3 Create admin management DTOs


  - Implement CreateUserRequest and CreateUserResponse classes
  - Create AdminUserResponse for user list display
  - Add ResetPasswordResponse for password reset operations
  - Implement validation rules for user creation
  - _Requirements: 4.1, 4.2, 4.3_

- [x] 4.4 Create AutoMapper profiles


  - Create mapping profiles for User ↔ UserProfile/AdminUserResponse
  - Implement TimeEntry ↔ TimeEntryResponse mappings
  - Add custom value resolvers for computed properties
  - Configure conditional mappings based on user roles
  - _Requirements: 1.4_

- [x] 4.5 Write unit tests for DTOs and mappings





  - Test DTO validation rules with valid and invalid data
  - Test AutoMapper profile configurations
  - Test JSON serialization/deserialization
  - _Requirements: 1.4, 2.3, 3.3, 4.2_

- [x] 5. Implement core business services






  - Create user management service for admin operations
  - Implement time entry service for CRUD operations
  - Add business logic validation and error handling
  - _Requirements: 3.1, 3.2, 4.1, 4.2, 7.1, 7.2_

- [x] 5.1 Create IUserService and UserService implementation


  - Implement GetAllUsersAsync method for admin user list
  - Create CreateUserAsync method with duplicate checking
  - Implement ResetUserPasswordAsync with temporary password generation
  - Add GetUserByNameAsync method for authentication
  - _Requirements: 4.1, 4.2, 4.3_



- [x] 5.2 Create ITimeEntryService and TimeEntryService implementation

  - Implement CreateTimeEntryAsync with validation and GPS data
  - Create GetUserTimeEntriesAsync method with date filtering
  - Implement GetAllTimeEntriesAsync method for admin access
  - Add business logic validation for time entry sequences


  - _Requirements: 3.1, 3.2, 3.3, 7.1, 7.2_

- [x] 5.3 Add business logic validation

  - Validate time entry sequences (start before end, no overlaps)
  - Implement duplicate user checking by name combination

  - Add GPS coordinate validation (valid latitude/longitude ranges)
  - Create audit logging for critical operations
  - _Requirements: 3.3, 4.3, 8.3_

- [x] 5.4 Write unit tests for business services


  - Test user service methods with various scenarios
  - Test time entry service validation logic
  - Test error handling and exception scenarios
  - Mock repository dependencies for isolated testing
  - _Requirements: 3.1, 3.2, 4.1, 4.2_
-

- [x] 6. Implement API controllers





  - Create AuthController for authentication endpoints
  - Implement TimeEntriesController for time tracking
  - Create AdminController for administrative functions
  - _Requirements: 1.1, 1.4, 2.1, 2.3, 3.1, 4.1_

- [x] 6.1 Create AuthController


  - Implement POST /api/auth/verify endpoint for user verification
  - Create POST /api/auth/login endpoint with JWT token response
  - Implement POST /api/auth/set-password endpoint for password setup
  - Add proper HTTP status codes and error responses
  - _Requirements: 2.1, 2.2, 2.4_

- [x] 6.2 Create TimeEntriesController


  - Implement POST /api/timeentries endpoint for creating entries
  - Create GET /api/timeentries endpoint with date filtering
  - Add authorization attributes to require authenticated users
  - Implement proper request validation and error handling
  - _Requirements: 3.1, 3.2, 3.3_

- [x] 6.3 Create AdminController


  - Implement GET /api/admin/users endpoint with admin role requirement
  - Create POST /api/admin/users endpoint for user creation
  - Implement POST /api/admin/users/{id}/reset-password endpoint
  - Add GET /api/admin/timeentries endpoint for all user data
  - _Requirements: 4.1, 4.2, 4.3, 7.1, 7.2_

- [x] 6.4 Write integration tests for controllers



  - Test authentication endpoints with valid/invalid credentials
  - Test time entry endpoints with authorized/unauthorized users
  - Test admin endpoints with admin/non-admin users
  - Test error responses and HTTP status codes
  - _Requirements: 1.4, 2.1, 3.1, 4.1_
-

- [x] 7. Add middleware and global error handling





  - Implement global exception handling middleware
  - Add request/response logging middleware
  - Setup CORS and security headers
  - _Requirements: 1.4, 8.1, 8.2_

- [x] 7.1 Create GlobalExceptionMiddleware


  - Implement exception handling for common exception types
  - Create standardized error response format
  - Add logging for all exceptions with context
  - Map exceptions to appropriate HTTP status codes
  - _Requirements: 1.4, 8.1, 8.2_

- [x] 7.2 Create RequestLoggingMiddleware


  - Log all incoming requests with method, path, and user info
  - Log response status codes and execution times
  - Exclude sensitive data (passwords, tokens) from logs
  - Add correlation IDs for request tracking
  - _Requirements: 8.1, 8.2, 8.3_

- [x] 7.3 Configure security middleware


  - Setup CORS policy for Flutter app origins
  - Add security headers (HSTS, X-Frame-Options, etc.)
  - Configure HTTPS redirection
  - Add rate limiting for authentication endpoints
  - _Requirements: 1.1, 2.5_



- [ ] 7.4 Write tests for middleware components

  - Test exception handling with various exception types

  - Test request logging functionality

  - Test CORS configuration
  - _Requirements: 1.4, 8.1_

- [x] 8. Setup Swagger documentation and health checks






  - Configure Swagger/OpenAPI documentation
  - Add health check endpoints for monitoring
  - Setup API versioning and documentation
  - _Requirements: 1.3, 8.4_

- [x] 8.1 Configure Swagger/OpenAPI documentation

  - Setup Swagger UI with JWT authentication support
  - Add XML documentation comments to controllers and DTOs
  - Configure API information (title, version, description)
  - Add example requests and responses for endpoints
  - _Requirements: 1.3_

- [x] 8.2 Implement health check endpoints


  - Create health check for database connectivity
  - Add health check for external service dependencies
  - Implement detailed health check with component status
  - Configure health check UI for monitoring dashboard
  - _Requirements: 8.4_


- [x] 8.3 Add API versioning support

  - Configure API versioning with URL path versioning
  - Setup version-specific controllers and DTOs
  - Add deprecation warnings for older API versions
  - Document version compatibility in Swagger
  - _Requirements: 1.3_




- [x] 8.4 Write tests for documentation and health checks






  - Test Swagger documentation generation
  - Test health check endpoints return correct status
  - Test API versioning functionality
  - _Requirements: 1.3, 8.4_

- [x] 9. Configure logging and monitoring







  - Setup Serilog with structured logging
  - Configure log sinks for file and console output
  - Add performance monitoring and metrics
  - _Requirements: 8.1, 8.2, 8.3, 8.4_

- [x] 9.1 Configure Serilog structured logging


  - Setup Serilog with JSON formatting for structured logs
  - Configure log levels for different environments
  - Add file and console sinks with rotation policies
  - Include correlation IDs and user context in logs
  - _Requirements: 8.1, 8.2_

- [x] 9.2 Add application performance monitoring


  - Implement custom metrics for API response times
  - Add counters for authentication attempts and failures
  - Create metrics for database query performance
  - Setup alerts for error rate thresholds
  - _Requirements: 8.3, 8.4_

- [x] 9.3 Configure audit logging


  - Log all admin operations (user creation, password resets)
  - Add audit trail for sensitive data access
  - Implement log retention policies
  - Ensure compliance with data protection requirements
  - _Requirements: 8.3_



- [x] 9.4 Write tests for logging functionality


  - Test log message formatting and structure
  - Test log level filtering
  - Test audit log generation for admin operations
  - _Requirements: 8.1, 8.2, 8.3_

- [x] 10. Integration and deployment preparation






  - Configure environment-specific settings
  - Setup database connection pooling and optimization
  - Prepare deployment configuration
  - _Requirements: 1.1, 6.3, 6.4_

- [x] 10.1 Configure environment-specific appsettings


  - Create appsettings.Development.json with local database
  - Setup appsettings.Production.json with production settings
  - Configure environment variables for sensitive data
  - Add configuration validation on startup
  - _Requirements: 1.1, 6.1_

- [x] 10.2 Optimize database configuration


  - Configure Entity Framework connection pooling
  - Setup database retry policies for transient failures
  - Add database performance monitoring
  - Configure query timeout settings
  - _Requirements: 6.3, 6.4_



- [ ] 10.3 Prepare deployment configuration
  - Create Dockerfile for containerized deployment
  - Setup docker-compose for local development
  - Configure reverse proxy settings (nginx/IIS)
  - Add deployment health checks and readiness probes


  - _Requirements: 1.1_

- [ ] 10.4 Write integration tests for full API

  - Test complete authentication flow end-to-end
  - Test time entry creation and retrieval workflows
  - Test admin user management workflows
  - Test error scenarios and edge cases
  - _Requirements: 1.1, 2.1, 3.1, 4.1_