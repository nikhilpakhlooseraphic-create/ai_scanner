import 'package:flutter/material.dart';

import 'app.dart';
import 'core/firebase/firebase_bootstrap.dart';

Future<void> main() async {
  // Required before calling any plugin code (like Firebase) in main().
  WidgetsFlutterBinding.ensureInitialized();

  await FirebaseBootstrap.initialize();

  runApp(const App());
}
