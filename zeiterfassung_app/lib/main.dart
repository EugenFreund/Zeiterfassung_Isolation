import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'config/app_config.dart';
import 'config/secrets.dart';
import 'providers/app_state_notifier.dart';
import 'services/storage_service.dart';
import 'services/gps_service.dart';
import 'services/network_service.dart';
import 'services/time_service.dart';
import 'widgets/main_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialisiere Services
  final storageService = await StorageService.create();
  final gpsService = GPSService();
  
  // Fordere GPS-Berechtigungen beim Start an
  await gpsService.requestPermissions();
  
  final networkService = NetworkService(
    webhookUrl: Secrets.webhookUrl,
    apiKey: Secrets.apiKey,
  );
  final timeService = TimeService(
    storageService: storageService,
    gpsService: gpsService,
    networkService: networkService,
    mitarbeiterId: AppConfig.mitarbeiterId,
  );

  // Erstelle AppStateNotifier
  final appStateNotifier = AppStateNotifier(
    timeService: timeService,
    storageService: storageService,
  );

  // Initialisiere State
  await appStateNotifier.initialize();

  runApp(MyApp(appStateNotifier: appStateNotifier));
}

class MyApp extends StatelessWidget {
  final AppStateNotifier appStateNotifier;

  const MyApp({super.key, required this.appStateNotifier});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: appStateNotifier,
      child: MaterialApp(
        title: 'Zeiterfassung',
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
          useMaterial3: true,
        ),
        home: const MainScreen(),
      ),
    );
  }
}
