# Admin Management System - n8n Workflows

This directory contains the n8n workflows for the admin management system backend functionality.

## Workflows Overview

### Admin Workflows

#### 1. Get All Users (`admin-get-all-users.json`)
- **Endpoint:** `POST /admin/users`
- **Purpose:** Retrieve all users from the database for admin management
- **Authentication:** Requires admin role validation
- **Response:** List of users with role information and computed properties

#### 2. Reset User Password (`admin-reset-password.json`)
- **Endpoint:** `POST /admin/reset-password`
- **Purpose:** Reset a user's password and generate a temporary password
- **Authentication:** Requires admin role validation
- **Process:** Validates admin, checks user exists, generates secure password, updates database

#### 3. Create User (`admin-create-user.json`)
- **Endpoint:** `POST /admin/create-user`
- **Purpose:** Create a new user account with admin validation
- **Authentication:** Requires admin role validation
- **Process:** Validates input, checks for duplicates, generates credentials, creates user

### Auth Workflows (Updated for Role Support)

#### 4. User Login with Roles (`auth-user-login-with-roles.json`)
- **Endpoint:** `POST /auth/login`
- **Purpose:** Authenticate user and return profile with role information
- **Key Changes:** Added `rolle` field to response, enhanced error handling

#### 5. User Check with Roles (`auth-user-check-with-roles.json`)
- **Endpoint:** `POST /auth/check`
- **Purpose:** Check if user exists and return profile with role information
- **Key Changes:** Added role and status information to response

## Database Schema Requirements

The workflows expect the following database schema:

```sql
CREATE TABLE users (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    mitarbeiter_id VARCHAR(50) UNIQUE NOT NULL,
    vorname VARCHAR(50) NOT NULL,
    nachname VARCHAR(50) NOT NULL,
    rolle VARCHAR(20) NOT NULL DEFAULT 'user' CHECK (rolle IN ('admin', 'user')),
    password_hash TEXT NOT NULL,
    is_activated BOOLEAN DEFAULT true,
    password_reset_required BOOLEAN DEFAULT false,
    password_reset_at TIMESTAMP,
    password_reset_by UUID REFERENCES users(id),
    last_login TIMESTAMP,
    created_at TIMESTAMP DEFAULT NOW(),
    created_by UUID REFERENCES users(id),
    updated_at TIMESTAMP DEFAULT NOW()
);

-- Indexes for performance
CREATE INDEX idx_users_mitarbeiter_id ON users(mitarbeiter_id);
CREATE INDEX idx_users_rolle ON users(rolle);
CREATE INDEX idx_users_is_activated ON users(is_activated);
```

## Setup Instructions

### 1. Database Configuration
1. Create the database schema using the SQL above
2. Set up PostgreSQL credentials in n8n
3. Name the credential "Zeiterfassung DB" or update the workflow credential references

### 2. Import Workflows
1. Import each JSON file into your n8n instance
2. Configure the PostgreSQL credentials for each workflow
3. Activate the workflows

### 3. Test Endpoints
Use the following test requests to verify functionality:

#### Get All Users
```bash
curl -X POST "https://your-n8n-instance.com/webhook/admin/users" \
  -H "Content-Type: application/json" \
  -d '{"adminId": "admin-user-id"}'
```

#### Reset Password
```bash
curl -X POST "https://your-n8n-instance.com/webhook/admin/reset-password" \
  -H "Content-Type: application/json" \
  -d '{
    "userId": "user-id-to-reset",
    "adminId": "admin-user-id"
  }'
```

#### Create User
```bash
curl -X POST "https://your-n8n-instance.com/webhook/admin/create-user" \
  -H "Content-Type: application/json" \
  -d '{
    "vorname": "Max",
    "nachname": "Mustermann",
    "rolle": "user",
    "adminId": "admin-user-id"
  }'
```

#### User Login
```bash
curl -X POST "https://your-n8n-instance.com/webhook/auth/login" \
  -H "Content-Type: application/json" \
  -d '{
    "mitarbeiterId": "user-id",
    "password": "user-password"
  }'
```

#### User Check
```bash
curl -X POST "https://your-n8n-instance.com/webhook/auth/check" \
  -H "Content-Type: application/json" \
  -d '{
    "mitarbeiterId": "user-id"
  }'
```

## Security Features

### Password Security
- Passwords are hashed using SHA256 and Base64 encoded
- Temporary passwords are generated with secure random characters
- Password reset tracking with admin audit trail

### Admin Validation
- All admin endpoints validate the requesting user's admin role
- Admin users must be activated to perform admin actions
- Comprehensive error handling for unauthorized access

### Input Validation
- All endpoints validate required fields
- SQL injection protection through parameterized queries
- Duplicate user prevention
- Field length validation

## Error Handling

All workflows include comprehensive error handling:

- **400 Bad Request:** Invalid input data
- **401 Unauthorized:** Invalid credentials
- **403 Forbidden:** Insufficient permissions (non-admin)
- **404 Not Found:** User not found
- **409 Conflict:** Duplicate user
- **500 Internal Server Error:** Database or server errors

## Integration with Flutter App

These workflows are designed to integrate with the Flutter admin management system:

1. **AdminService** in Flutter calls these endpoints
2. **CreateUserRequest/Response** models match the API contracts
3. **Error handling** maps to AuthException types in Flutter
4. **Role information** is included in all user-related responses

## Monitoring and Logging

Each workflow includes:
- Detailed error messages for debugging
- Request validation logging
- Admin action audit trails
- Performance-optimized database queries

## Future Enhancements

Potential improvements for production use:
- JWT token validation for stateless authentication
- Rate limiting for admin endpoints
- Email notifications for password resets
- User activity logging
- Bulk user operations
- Advanced user filtering and search