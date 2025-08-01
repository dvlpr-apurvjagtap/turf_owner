import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:turf_owner/firebase_options.dart';
import 'package:turf_owner/splashscreen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options:
        DefaultFirebaseOptions
            .currentPlatform, // If you have generated platform-specific options
  );
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Turf Owner',
      theme: ThemeData(primarySwatch: Colors.blue),
      home: Splashscreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}
