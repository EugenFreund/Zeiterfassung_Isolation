import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'config/app_config.dart';
import 'config/secrets.dart';
import 'config/app_initializer.dart';
import 'providers/app_state_notifier.dart';
import 'providers/auth_state_notifier.dart';
import 'services/storage_service.dart';
import 'services/gps_service.dart';
import 'services/network_service.dart';
import 'services/time_service.dart';
import 'services/auth_service.dart';
import 'services/admin_service.dart';
import 'services/profile_service.dart';
import 'services/role_service.dart';
import 'widgets/app_navigator.dart';
import 'config/service_locator.dart';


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

  // Verwende neue Services aus ServiceLocator
  final authService = ServiceLocator.get<AuthService>();
  final adminService = ServiceLocator.get<AdminService>();
  final roleService = RoleService();

  // AuthStateNotifier mit neuen Services
  final profileService = ServiceLocator.get<ProfileService>();
  final authStateNotifier = AuthStateNotifier(
    authService: authService,
    profileService: profileService,
  );

  await authStateNotifier.initialize();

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
      authStateNotifier: authStateNotifier,
      authService: authService,
      adminService: adminService,
      roleService: roleService,
    ),
  );
}

class MyApp extends StatelessWidget {
  final AppStateNotifier appStateNotifier;
  final AuthStateNotifier authStateNotifier;
  final AuthService authService;
  final AdminService adminService;
  final RoleService roleService;

  const MyApp({
    super.key,
    required this.appStateNotifier,
    required this.authStateNotifier,
    required this.authService,
    required this.adminService,
    required this.roleService,
  });

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: authStateNotifier),
        ChangeNotifierProvider.value(value: appStateNotifier),
        Provider.value(value: authService),
        Provider.value(value: adminService),
        Provider.value(value: roleService),
      ],
      child: MaterialApp(
        title: 'Zeiterfassung',
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
          useMaterial3: true,
        ),
        home: const AppNavigator(),
      ),
    );
  }
}
