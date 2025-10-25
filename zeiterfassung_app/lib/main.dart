import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'config/app_config.dart';
import 'config/secrets.dart';
import 'config/app_initializer.dart';
import 'providers/app_state_notifier.dart';
// import 'providers/auth_state_notifier.dart'; // Temporär auskommentiert
import 'services/storage_service.dart';
import 'services/gps_service.dart';
import 'services/network_service.dart';
import 'services/time_service.dart';

// import 'services/auth_service.dart'; // Temporär auskommentiert wegen Konflikten
// import 'services/admin_service.dart'; // Temporär auskommentiert wegen Konflikten
// import 'services/profile_service.dart'; // Temporär auskommentiert
import 'services/role_service.dart';


void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialisiere neue ServiceLocator-basierte Architektur parallel zur bestehenden
  await AppInitializer.initializeNewArchitecture();

  // Initialisiere bestehende Services (temporär beibehalten für Kompatibilität)
  final storageService = await StorageService.create();
  final gpsService = GPSService();

  // Fordere GPS-Berechtigungen beim Start an
  await gpsService.requestPermissions();

  // Initialisiere Auth-Services (temporär vereinfacht)
  // final secureStorageService = SecureStorageService(); // Temporär auskommentiert
  final networkService = NetworkService(
    zeiterfassungkUrl: Secrets.zeiterfassungkUrl,
    apiKey: Secrets.apiKey,
    verifyUserUrl: Secrets.verifyUserUrl,
    setPasswordUrl: Secrets.setPasswordUrl,
    userCheckUrl: Secrets.userCheckUrl,
    userLoginUrl: Secrets.userLoginUrl,
    getTimeEntriesUrl: Secrets.getTimeEntriesUrl,
    getAllUsersUrl: Secrets.getAllUsersUrl,
    resetPasswordUrl: Secrets.resetPasswordUrl,
    createUserUrl: Secrets.createUserUrl,
  );

  // Temporär auskommentiert wegen Service-Konflikten
  // Diese werden in den kommenden Tasks schrittweise migriert
  /*
  final authService = AuthService(
    networkService: networkService,
    secureStorageService: secureStorageService,
  );
  */

  // final profileService = ProfileService(
  //   secureStorageService: secureStorageService,
  // ); // Temporär auskommentiert

  /*
  final adminService = AdminService(
    networkService: networkService,
  );
  */

  final roleService = RoleService();

  // Temporär vereinfachte AuthStateNotifier ohne AuthService
  /*
  final authStateNotifier = AuthStateNotifier(
    authService: authService,
    profileService: profileService,
  );

  await authStateNotifier.initialize();
  */

  // TimeService mit vereinfachter Konfiguration
  final timeService = TimeService(
    storageService: storageService,
    gpsService: gpsService,
    networkService: networkService,
    getUserId: () {
      // Temporär statische userId verwenden
      return AppConfig.userId;
    },
  );

  // Erstelle AppStateNotifier
  final appStateNotifier = AppStateNotifier(
    timeService: timeService,
    storageService: storageService,
  );

  // Initialisiere App State
  await appStateNotifier.initialize();

  runApp(
    MyApp(
      appStateNotifier: appStateNotifier,
      // authStateNotifier: authStateNotifier, // Temporär auskommentiert
      // authService: authService, // Temporär auskommentiert
      // adminService: adminService, // Temporär auskommentiert
      roleService: roleService,
    ),
  );
}

class MyApp extends StatelessWidget {
  final AppStateNotifier appStateNotifier;
  // final AuthStateNotifier authStateNotifier; // Temporär auskommentiert
  // final AuthService authService; // Temporär auskommentiert
  // final AdminService adminService; // Temporär auskommentiert
  final RoleService roleService;

  const MyApp({
    super.key,
    required this.appStateNotifier,
    // required this.authStateNotifier, // Temporär auskommentiert
    // required this.authService, // Temporär auskommentiert
    // required this.adminService, // Temporär auskommentiert
    required this.roleService,
  });

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // ChangeNotifierProvider.value(value: authStateNotifier), // Temporär auskommentiert
        ChangeNotifierProvider.value(value: appStateNotifier),
        // Provider.value(value: authService), // Temporär auskommentiert
        // Provider.value(value: adminService), // Temporär auskommentiert
        Provider.value(value: roleService),
      ],
      child: MaterialApp(
        title: 'Zeiterfassung',
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
          useMaterial3: true,
        ),
        home: const Scaffold(
          body: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.access_time, size: 64, color: Colors.blue),
                SizedBox(height: 16),
                Text(
                  'Zeiterfassung App',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 8),
                Text(
                  'App wird migriert...',
                  style: TextStyle(fontSize: 16, color: Colors.grey),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
