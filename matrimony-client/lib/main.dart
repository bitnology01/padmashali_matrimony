import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'screens/login_screen.dart';
import 'screens/splash_screen.dart';
import 'services/api_client.dart';
import 'services/app_language.dart';
import 'services/client_store.dart';
import 'services/push_notification_service.dart';

final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();
final GlobalKey<ScaffoldMessengerState> rootScaffoldMessengerKey =
    GlobalKey<ScaffoldMessengerState>();
bool _handlingSessionExpired = false;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppLanguage.instance.init();
  await PushNotificationService.instance.init();
  ClientApiClient.instance.onSessionExpired = (String message) {
    if (_handlingSessionExpired) return;
    _handlingSessionExpired = true;
    ClientStore.instance.clearAll();
    final nav = rootNavigatorKey.currentState;
    if (nav != null) {
      nav.pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
        (_) => false,
      );
    }
    rootScaffoldMessengerKey.currentState?.showSnackBar(
      SnackBar(content: Text(message)),
    );
    Future<void>.delayed(const Duration(seconds: 2), () {
      _handlingSessionExpired = false;
    });
  };
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    const skyPrimary = Color(0xFF0284C7);
    const skyLight = Color(0xFFE0F2FE);
    const skySoft = Color(0xFFBAE6FD);
    const skyDark = Color(0xFF0C4A6E);

    final colorScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF0EA5E9),
      brightness: Brightness.light,
    ).copyWith(
      primary: skyPrimary,
      onPrimary: Colors.white,
      primaryContainer: skyLight,
      onPrimaryContainer: skyDark,
      secondary: const Color(0xFF0EA5E9),
      onSecondary: Colors.white,
      secondaryContainer: skySoft,
      onSecondaryContainer: skyDark,
      surface: Colors.white,
      onSurface: const Color(0xFF0F172A),
      surfaceContainerLow: const Color(0xFFF4FAFF),
      surfaceContainerHighest: skyLight,
      outlineVariant: skySoft,
      inversePrimary: const Color(0xFF38BDF8),
    );

    final baseInter = GoogleFonts.interTextTheme();
    final textTheme = baseInter.copyWith(
      displayLarge: GoogleFonts.poppins(textStyle: baseInter.displayLarge),
      displayMedium: GoogleFonts.poppins(textStyle: baseInter.displayMedium),
      displaySmall: GoogleFonts.poppins(textStyle: baseInter.displaySmall),
      headlineLarge: GoogleFonts.poppins(textStyle: baseInter.headlineLarge),
      headlineMedium: GoogleFonts.poppins(textStyle: baseInter.headlineMedium),
      headlineSmall: GoogleFonts.poppins(textStyle: baseInter.headlineSmall),
      titleLarge: GoogleFonts.poppins(textStyle: baseInter.titleLarge),
      titleMedium: GoogleFonts.poppins(textStyle: baseInter.titleMedium),
      titleSmall: GoogleFonts.poppins(textStyle: baseInter.titleSmall),
      labelLarge: GoogleFonts.poppins(
        textStyle: baseInter.labelLarge,
        fontWeight: FontWeight.w600,
      ),
    );

    return ListenableBuilder(
      listenable: AppLanguage.instance,
      builder: (context, _) => MaterialApp(
        navigatorKey: rootNavigatorKey,
        scaffoldMessengerKey: rootScaffoldMessengerKey,
        title: tr('Padmashali Matrimony'),
        debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: colorScheme,
        textTheme: textTheme,
        scaffoldBackgroundColor: Colors.white,
        drawerTheme: const DrawerThemeData(
          backgroundColor: Colors.white,
        ),
        appBarTheme: AppBarTheme(
          backgroundColor: skyLight,
          foregroundColor: skyDark,
          elevation: 0,
          titleTextStyle: GoogleFonts.poppins(
            fontSize: 19,
            fontWeight: FontWeight.w600,
            color: skyDark,
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            textStyle: GoogleFonts.poppins(fontWeight: FontWeight.w600),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            textStyle: GoogleFonts.poppins(fontWeight: FontWeight.w600),
          ),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            textStyle: GoogleFonts.poppins(fontWeight: FontWeight.w600),
          ),
        ),
        useMaterial3: true,
      ),
        home: const SplashScreen(),
      ),
    );
  }
}
