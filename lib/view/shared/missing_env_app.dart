import 'package:flutter/material.dart';

/// Shown instead of the app when required `.env` values are missing (the run
/// didn't pass `--dart-define-from-file=.env`). Plain English on purpose: it
/// runs before localization and is meant for developers.
class MissingEnvApp extends StatelessWidget {
  final List<String> missing;

  const MissingEnvApp({super.key, required this.missing});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.key_off, size: 48, color: Color(0xFF0E6937)),
                const SizedBox(height: 16),
                const Text(
                  'Environment not loaded',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                Text('Missing: ${missing.join(', ')}'),
                const SizedBox(height: 12),
                const SelectableText(
                  '1. cp .env.example .env  (fill in the values)\n'
                  '2. Stop the app and run it again\n'
                  '   (flutter run)',
                  style: TextStyle(fontFamily: 'monospace', fontSize: 13),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
