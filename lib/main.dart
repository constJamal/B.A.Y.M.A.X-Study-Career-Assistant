// Retain compatibility with Flutter versions before the material_ui extraction.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'workspace.dart';
import 'workspace_ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (hasSupabase) {
    await Supabase.initialize(
        url: configuredSupabaseUrl, anonKey: configuredSupabaseKey);
  }
  final workspace = Workspace(await SharedPreferences.getInstance())..load();
  runApp(BaymaxApp(workspace: workspace));
}

class BaymaxApp extends StatelessWidget {
  const BaymaxApp({super.key, required this.workspace});
  final Workspace workspace;
  @override
  Widget build(BuildContext context) => MaterialApp(
      title: 'BAYMAX — a place to make progress',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        scaffoldBackgroundColor: Palette.paper,
        colorScheme: ColorScheme.fromSeed(
            seedColor: Palette.ink,
            primary: Palette.ink,
            secondary: Palette.blue,
            surface: Palette.paper),
        textTheme: const TextTheme(
            bodyMedium:
                TextStyle(fontSize: 15, height: 1.55, color: Palette.ink),
            bodyLarge:
                TextStyle(fontSize: 16, height: 1.65, color: Palette.ink)),
        inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Palette.line)),
            enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Palette.line)),
            contentPadding: const EdgeInsets.all(16)),
        dividerColor: Palette.line,
      ),
      home: WorkspacePage(workspace: workspace));
}
