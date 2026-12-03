import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'pages/login_page.dart';
import 'pages/home_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  await Supabase.initialize(
    url: 'https://txuomjaqliultxvijbtk.supabase.co',
    publishableKey: 'sb_publishable_un1zNzm0E2vfb-QLbUvv4g_i165lNy-',
  );

  runApp(const MyApp());
}

final supabase = Supabase.instance.client;
final themeNotifier = ValueNotifier<ThemeMode>(ThemeMode.system);

TextTheme _buildTextTheme(TextTheme baseTheme) {
  final rawPressStart = GoogleFonts.pressStart2pTextTheme(baseTheme);
  
  TextStyle? scale(TextStyle? style, double factor) {
    if (style == null) return null;
    final baseSize = style.fontSize ?? 14.0;
    return style.copyWith(fontSize: baseSize * factor);
  }

  const factor = 0.7;

  final pressStartTheme = TextTheme(
    displayLarge: scale(rawPressStart.displayLarge, factor),
    displayMedium: scale(rawPressStart.displayMedium, factor),
    displaySmall: scale(rawPressStart.displaySmall, factor),
    headlineLarge: scale(rawPressStart.headlineLarge, factor),
    headlineMedium: scale(rawPressStart.headlineMedium, factor),
    headlineSmall: scale(rawPressStart.headlineSmall, factor),
    titleLarge: scale(rawPressStart.titleLarge, factor),
    titleMedium: scale(rawPressStart.titleMedium, factor),
    titleSmall: scale(rawPressStart.titleSmall, factor),
    bodyLarge: scale(rawPressStart.bodyLarge, factor),
    bodyMedium: scale(rawPressStart.bodyMedium, factor),
    bodySmall: scale(rawPressStart.bodySmall, factor),
    labelLarge: scale(rawPressStart.labelLarge, factor),
    labelMedium: scale(rawPressStart.labelMedium, factor),
    labelSmall: scale(rawPressStart.labelSmall, factor),
  );

  final silkscreenFamily = GoogleFonts.silkscreen().fontFamily;

  return pressStartTheme.copyWith(
    displayLarge: pressStartTheme.displayLarge?.copyWith(fontFamily: silkscreenFamily),
    displayMedium: pressStartTheme.displayMedium?.copyWith(fontFamily: silkscreenFamily),
    displaySmall: pressStartTheme.displaySmall?.copyWith(fontFamily: silkscreenFamily),
    headlineLarge: pressStartTheme.headlineLarge?.copyWith(fontFamily: silkscreenFamily),
    headlineMedium: pressStartTheme.headlineMedium?.copyWith(fontFamily: silkscreenFamily),
    headlineSmall: pressStartTheme.headlineSmall?.copyWith(fontFamily: silkscreenFamily),
    titleLarge: pressStartTheme.titleLarge?.copyWith(fontFamily: silkscreenFamily),
    titleMedium: pressStartTheme.titleMedium?.copyWith(fontFamily: silkscreenFamily),
    titleSmall: pressStartTheme.titleSmall?.copyWith(fontFamily: silkscreenFamily),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final buttonTextStyle = GoogleFonts.silkscreen(fontWeight: FontWeight.normal);

    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeNotifier,
      builder: (context, ThemeMode currentMode, _) {
        return MaterialApp(
          title: 'Tamagonscrit',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
            useMaterial3: true,
            appBarTheme: AppBarTheme(
              titleTextStyle: GoogleFonts.silkscreen(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87),
            ),
            dialogTheme: DialogThemeData(
              titleTextStyle: GoogleFonts.silkscreen(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.black87),
              contentTextStyle: GoogleFonts.pressStart2p(fontSize: 10, color: Colors.black87),
            ),
            dropdownMenuTheme: DropdownMenuThemeData(
              textStyle: GoogleFonts.pressStart2p(fontSize: 11),
            ),
            textTheme: _buildTextTheme(ThemeData.light().textTheme),
            inputDecorationTheme: InputDecorationTheme(
              labelStyle: GoogleFonts.pressStart2p(fontSize: 11),
              hintStyle: GoogleFonts.pressStart2p(fontSize: 11),
              helperStyle: GoogleFonts.pressStart2p(fontSize: 9),
            ),
            elevatedButtonTheme: ElevatedButtonThemeData(
              style: ElevatedButton.styleFrom(textStyle: buttonTextStyle),
            ),
            textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(textStyle: buttonTextStyle),
            ),
            outlinedButtonTheme: OutlinedButtonThemeData(
              style: ElevatedButton.styleFrom(textStyle: buttonTextStyle),
            ),
          ),
          darkTheme: ThemeData.dark(useMaterial3: true).copyWith(
            colorScheme: ColorScheme.fromSeed(
              seedColor: Colors.deepPurple,
              brightness: Brightness.dark,
            ),
            appBarTheme: AppBarTheme(
              titleTextStyle: GoogleFonts.silkscreen(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
            ),
            dialogTheme: DialogThemeData(
              titleTextStyle: GoogleFonts.silkscreen(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white),
              contentTextStyle: GoogleFonts.pressStart2p(fontSize: 10, color: Colors.white),
            ),
            dropdownMenuTheme: DropdownMenuThemeData(
              textStyle: GoogleFonts.pressStart2p(fontSize: 11, color: Colors.white),
            ),
            textTheme: _buildTextTheme(ThemeData.dark().textTheme),
            inputDecorationTheme: InputDecorationTheme(
              labelStyle: GoogleFonts.pressStart2p(fontSize: 11, color: Colors.white70),
              hintStyle: GoogleFonts.pressStart2p(fontSize: 11, color: Colors.white38),
              helperStyle: GoogleFonts.pressStart2p(fontSize: 9, color: Colors.white38),
            ),
            elevatedButtonTheme: ElevatedButtonThemeData(
              style: ElevatedButton.styleFrom(textStyle: buttonTextStyle),
            ),
            textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(textStyle: buttonTextStyle),
            ),
            outlinedButtonTheme: OutlinedButtonThemeData(
              style: ElevatedButton.styleFrom(textStyle: buttonTextStyle),
            ),
          ),
          themeMode: currentMode,
          home: const AuthGate(),
        );
      },
    );
  }
}

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  @override
  void initState() {
    super.initState();
    supabase.auth.onAuthStateChange.listen((event) {
      if (mounted) {
        setState(() {});
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final session = supabase.auth.currentSession;
    if (session == null) {
      return const LoginPage();
    }
    return const HomePage();
  }
}
