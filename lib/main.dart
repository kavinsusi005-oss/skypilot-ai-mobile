import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'services/app_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final controller = AppController();

  // Render immediately and catch any platform startup errors cleanly instead of crashing.
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
  };

  try {
    await controller.bootstrap();
  } catch (_) {
    controller.initialized = true;
  }

  runApp(
    ChangeNotifierProvider<AppController>.value(
      value: controller,
      child: const SkyPilotMobileApp(),
    ),
  );
}
