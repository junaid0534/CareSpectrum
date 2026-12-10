import 'package:flutter/material.dart';
import 'core/app_theme.dart';
import 'core/session_manager.dart';
import 'core/supabase_config.dart';
import 'screens/splash_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SupabaseConfig.initialize();
  runApp(const CareSpectrumApp());
}

class CareSpectrumApp extends StatefulWidget {
  const CareSpectrumApp({super.key});

  @override
  State<CareSpectrumApp> createState() => _CareSpectrumAppState();
}

class _CareSpectrumAppState extends State<CareSpectrumApp>
    with WidgetsBindingObserver {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      SessionManager.instance.markAppBackgrounded();
    } else if (state == AppLifecycleState.resumed) {
      SessionManager.instance.handleAppResumed(_navigatorKey);
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: _navigatorKey,
      title: 'CareSpectrum',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const SplashScreen(),
    );
  }
}
