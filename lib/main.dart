import 'package:material_ui/material_ui.dart';
import 'package:window_manager/window_manager.dart';
import 'package:repsystem/theme.dart';
import 'package:repsystem/screens/login_screen.dart';
import 'package:repsystem/screens/main_layout.dart'; // Importación corregida
import 'package:repsystem/localization_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await windowManager.ensureInitialized();
    windowManager.waitUntilReadyToShow(
        const WindowOptions(
          size: Size(1280, 800),
          center: true,
          title: "RepSystem Admin",
        ), () async {
      await windowManager.show();
      await windowManager.focus();
    });
  } catch (e) {
    debugPrint("WindowManager error: $e");
  }

  // Pre-cargar idioma inicial
  await LocalizationService().load(const Locale('es'));

  runApp(const RepSystemApp());
}

class RepSystemApp extends StatefulWidget {
  const RepSystemApp({super.key});

  @override
  State<RepSystemApp> createState() => _RepSystemAppState();
}

class _RepSystemAppState extends State<RepSystemApp> {
  late Locale _currentLocale;

  @override
  void initState() {
    super.initState();
    _currentLocale = languageNotifier.value;
    languageNotifier.addListener(_onLocaleChanged);
  }

  void _onLocaleChanged() {
    final newLocale = languageNotifier.value;
    if (newLocale != _currentLocale) {
      LocalizationService().load(newLocale).then((_) {
        if (mounted) setState(() => _currentLocale = newLocale);
      });
    }
  }

  @override
  void dispose() {
    languageNotifier.removeListener(_onLocaleChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeNotifier,
      builder: (context, themeMode, _) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'RepSystem Admin',
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: themeMode,
          locale: _currentLocale,
          initialRoute: '/main_menu',
          routes: {
            '/login': (context) => const LoginScreen(),
            '/main_menu': (context) => const MainLayout(),
          },
        );
      },
    );
  }
}
