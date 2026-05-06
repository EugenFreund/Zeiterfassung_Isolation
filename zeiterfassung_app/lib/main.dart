import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:logger/logger.dart';

import 'config/service_locator.dart';
import 'providers/app_state_notifier.dart';
import 'providers/auth_state_notifier.dart';
import 'services/storage_service.dart';
import 'services/gps_service.dart';
import 'services/time_service.dart';
import 'services/auth_service.dart';
import 'services/admin_service.dart';
import 'services/profile_service.dart';
import 'services/time_entry_service.dart';
import 'widgets/auth_gate.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialisiere neue REST API Architektur
  await ServiceLocator.setup();

  // Initialisiere lokale Services
  final storageService = await StorageService.create();
  final gpsService = GPSService();

  // Fordere GPS-Berechtigungen beim Start an
  await gpsService.requestPermissions();

  // Verwende neue Services aus ServiceLocator
  final authService = ServiceLocator.get<AuthService>();
  final adminService = ServiceLocator.get<AdminService>();
  final timeEntryService = ServiceLocator.get<TimeEntryService>();
  final profileService = ServiceLocator.get<ProfileService>();

  // AuthStateNotifier mit neuen Services
  final authStateNotifier = AuthStateNotifier(
    authService: authService,
    profileService: profileService,
  );

  await authStateNotifier.initialize();

  // TimeService mit neuer API-Integration
  final timeService = TimeService(
    storageService: storageService,
    gpsService: gpsService,
    timeEntryService: timeEntryService,
    getUserId: () async {
      final userClaims = await authService.getCurrentUserProfile();
      return userClaims?.userId ?? '';
    },
    logger: ServiceLocator.get<Logger>(),
  );

  // Erstelle AppStateNotifier
  final appStateNotifier = AppStateNotifier(
    timeService: timeService,
    storageService: storageService,
  );

  // Initialisiere App State (ENTFERNT: Wird jetzt erst nach Login in MainScreen initialisiert)
  // await appStateNotifier.initialize();

  runApp(
    MyApp(
      appStateNotifier: appStateNotifier,
      authStateNotifier: authStateNotifier,
      authService: authService,
      adminService: adminService,
      timeEntryService: timeEntryService,
    ),
  );
}

class MyApp extends StatelessWidget {
  final AppStateNotifier appStateNotifier;
  final AuthStateNotifier authStateNotifier;
  final AuthService authService;
  final AdminService adminService;
  final TimeEntryService timeEntryService;

  const MyApp({
    super.key,
    required this.appStateNotifier,
    required this.authStateNotifier,
    required this.authService,
    required this.adminService,
    required this.timeEntryService,
  });

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: authStateNotifier),
        ChangeNotifierProvider.value(value: appStateNotifier),
        Provider.value(value: authService),
        Provider.value(value: adminService),
        Provider.value(value: timeEntryService),
      ],
      child: MaterialApp(
        title: 'Zeiterfassung',
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
          useMaterial3: true,
        ),
        home: const AuthGate(),
      ),
    );
  }
}
