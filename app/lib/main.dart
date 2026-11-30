import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'core/constants.dart';
import 'core/theme.dart';
import 'providers/app_data_provider.dart';
import 'providers/classifier_provider.dart';
import 'providers/history_provider.dart';
import 'screens/splash_screen.dart';
import 'services/database_service.dart';

/// App entry point.
Future<void> main() async {
  // Required before using plugins (camera, database) ahead of runApp.
  WidgetsFlutterBinding.ensureInitialized();

  // The camera guide frame and layouts are designed for portrait.
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  // One database connection shared by the providers that need it.
  final database = DatabaseService();

  runApp(
    // Provider makes these three objects available to every screen:
    //   AppDataProvider    - varieties + nutrition data
    //   ClassifierProvider - real model or mock, and demo-mode flag
    //   HistoryProvider    - saved scans
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AppDataProvider(database)),
        ChangeNotifierProvider(create: (_) => ClassifierProvider()),
        ChangeNotifierProvider(create: (_) => HistoryProvider(database)),
      ],
      child: const RiceGrainApp(),
    ),
  );
}

class RiceGrainApp extends StatelessWidget {
  const RiceGrainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppInfo.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const SplashScreen(),
    );
  }
}
