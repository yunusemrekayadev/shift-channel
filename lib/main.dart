import 'package:flutter/material.dart';

import 'core/preferences.dart';
import 'core/services.dart';
import 'features/handover/presentation/app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final preferences = await Preferences.load();
  try {
    final services = await buildServices();
    runApp(ShiftApp(preferences: preferences, createChannel: services.call));
  } on Exception {
    runApp(ShiftApp(preferences: preferences));
  } on ArgumentError {
    runApp(ShiftApp(preferences: preferences));
  }
}
