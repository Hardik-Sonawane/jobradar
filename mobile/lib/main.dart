import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'screens/main_layout.dart';
import 'theme_notifier.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ),
  );
  final themeNotifier = await ThemeNotifier.fromPrefs();
  runApp(JobRadarApp(themeNotifier: themeNotifier));
}

class JobRadarApp extends StatefulWidget {
  final ThemeNotifier themeNotifier;
  const JobRadarApp({super.key, required this.themeNotifier});

  @override
  State<JobRadarApp> createState() => _JobRadarAppState();
}

class _JobRadarAppState extends State<JobRadarApp> {
  @override
  void initState() {
    super.initState();
    widget.themeNotifier.addListener(_onThemeChange);
  }

  @override
  void dispose() {
    widget.themeNotifier.removeListener(_onThemeChange);
    super.dispose();
  }

  void _onThemeChange() => setState(() {});

  // ── Shared colours ──────────────────────────────────────────────────────────
  static const _primaryPurple = Color(0xFF7C6AF7);
  static const _amber = Color(0xFFFFC000);

  // ── Dark theme ──────────────────────────────────────────────────────────────
  static ThemeData _dark() => ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF07070D),
        colorScheme: const ColorScheme.dark(
          primary: _primaryPurple,
          secondary: _amber,
          surface: Color(0xFF12121A),
          background: Color(0xFF07070D),
          onBackground: Colors.white,
          onSurface: Colors.white,
        ),
        textTheme: _buildTextTheme(dark: true),
        inputDecorationTheme: _inputTheme(dark: true),
        elevatedButtonTheme: _buttonTheme(),
        cardTheme: CardThemeData(
          color: const Color(0xFF12121A),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: Color(0xFF2A2A3E)),
          ),
          elevation: 0,
        ),
        chipTheme: ChipThemeData(
          backgroundColor: const Color(0xFF1A1A26),
          labelStyle: GoogleFonts.dmMono(
              fontSize: 11,
              letterSpacing: 0.5,
              color: const Color(0xFF9999BB)),
          side: const BorderSide(color: Color(0xFF2A2A3E)),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        ),
        bottomNavigationBarTheme: const BottomNavigationBarThemeData(
          backgroundColor: Color(0xFF12121A),
          selectedItemColor: _primaryPurple,
          unselectedItemColor: Color(0xFF6B6B8A),
        ),
        dialogTheme: const DialogThemeData(backgroundColor: Color(0xFF1A1A26)),
      );

  // ── Light theme ─────────────────────────────────────────────────────────────
  static ThemeData _light() => ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        scaffoldBackgroundColor: const Color(0xFFF8FAFC),
        colorScheme: const ColorScheme.light(
          primary: _primaryPurple,
          secondary: _amber,
          surface: Colors.white,
          background: Color(0xFFF8FAFC),
          onBackground: Color(0xFF0F172A),
          onSurface: Color(0xFF0F172A),
        ),
        textTheme: _buildTextTheme(dark: false),
        inputDecorationTheme: _inputTheme(dark: false),
        elevatedButtonTheme: _buttonTheme(),
        cardTheme: CardThemeData(
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: Color(0xFFE5E7EB)),
          ),
          elevation: 0,
        ),
        chipTheme: ChipThemeData(
          backgroundColor: const Color(0xFFF9FAFB),
          labelStyle: GoogleFonts.dmMono(
              fontSize: 11,
              letterSpacing: 0.5,
              color: const Color(0xFF4B5563)),
          side: const BorderSide(color: Color(0xFFE5E7EB)),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        ),
        bottomNavigationBarTheme: const BottomNavigationBarThemeData(
          backgroundColor: Colors.white,
          selectedItemColor: _primaryPurple,
          unselectedItemColor: Color(0xFF94A3B8),
        ),
        dialogTheme: const DialogThemeData(backgroundColor: Colors.white),
      );

  static TextTheme _buildTextTheme({required bool dark}) {
    final base = dark ? ThemeData.dark().textTheme : ThemeData.light().textTheme;
    final headingColor = dark ? Colors.white : const Color(0xFF0F172A);
    final mutedColor = dark ? const Color(0xFF6B6B8A) : const Color(0xFF6B7280);
    return GoogleFonts.interTextTheme(base).copyWith(
      displayLarge: GoogleFonts.syne(
          fontSize: 32, fontWeight: FontWeight.w800, color: headingColor, letterSpacing: -1.5),
      displayMedium: GoogleFonts.syne(
          fontSize: 24, fontWeight: FontWeight.w800, color: headingColor, letterSpacing: -1),
      titleLarge: GoogleFonts.syne(
          fontSize: 18, fontWeight: FontWeight.w700, color: headingColor),
      titleMedium: GoogleFonts.syne(
          fontSize: 15, fontWeight: FontWeight.w600, color: headingColor),
      bodyLarge:
          GoogleFonts.inter(fontSize: 15, color: dark ? Colors.white : const Color(0xFF111827)),
      bodyMedium: GoogleFonts.inter(fontSize: 13, color: mutedColor),
      labelSmall:
          GoogleFonts.dmMono(fontSize: 10, letterSpacing: 0.8, color: mutedColor),
    );
  }

  static InputDecorationTheme _inputTheme({required bool dark}) =>
      InputDecorationTheme(
        filled: true,
        fillColor: dark ? const Color(0xFF12121A) : Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
              color: dark ? const Color(0xFF2A2A3E) : const Color(0xFFE5E7EB)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
              color: dark ? const Color(0xFF2A2A3E) : const Color(0xFFE5E7EB)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _primaryPurple, width: 1.5),
        ),
        labelStyle: GoogleFonts.dmMono(
            fontSize: 11,
            color: dark ? const Color(0xFF6B6B8A) : const Color(0xFF9CA3AF),
            letterSpacing: 0.8),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      );

  static ElevatedButtonThemeData _buttonTheme() => ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: _primaryPurple,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          textStyle:
              GoogleFonts.syne(fontWeight: FontWeight.w700, fontSize: 15),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'JobRadar',
      debugShowCheckedModeBanner: false,
      themeMode: widget.themeNotifier.mode,
      theme: _light(),
      darkTheme: _dark(),
      builder: (context, child) => Container(
        color: Colors.black,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: child!,
          ),
        ),
      ),
      home: MainLayout(themeNotifier: widget.themeNotifier),
    );
  }
}
