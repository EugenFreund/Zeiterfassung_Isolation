/// Barrel file für alle neuen ASP.NET API-kompatiblen Models
/// 
/// Exportiert alle Models für einfache Imports
library;

// Core API Response Models
export 'api_response.dart';

// Authentication Models
export 'login_response.dart';
export 'verify_user_request.dart';
export 'verify_user_response.dart';
export 'set_password_request.dart';
export 'set_password_response.dart';

// Time Entry Models
export 'location_info.dart';
export 'create_time_entry_request.dart';
export 'time_entry_response_new.dart';
export 'time_entries_response.dart';

// Admin Management Models
export 'admin_user_response.dart';
export 'create_user_request_new.dart';
export 'create_user_response_new.dart';
export 'update_user_request.dart';
export 'reset_password_response_new.dart';
export 'admin_dashboard_response.dart';
export 'admin_time_entries_response.dart';

// Validation and Error Handling
export 'validation_exception.dart';
export 'json_parsing_exception.dart';
export 'model_factory.dart';
export 'model_validator.dart';
export 'model_extensions.dart';