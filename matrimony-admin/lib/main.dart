import 'package:flutter/material.dart';

import 'screens/splash_screen.dart';
import 'services/app_language.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppLanguage.instance.init();
  runApp(const PadmashaliAdminApp());
}

class PadmashaliAdminApp extends StatelessWidget {
  const PadmashaliAdminApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppLanguage.instance,
      builder: (context, _) => MaterialApp(
        title: tr('Padmashali Matrimony'),
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        home: const SplashScreen(),
      ),
    );
  }
}
