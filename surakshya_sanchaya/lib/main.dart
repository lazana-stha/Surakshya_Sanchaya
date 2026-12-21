import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';

import 'l10n/app_strings.dart';
import 'screens/disaster_screen.dart';
import 'screens/login_screen.dart';
import 'services/auth/auth_service.dart';
import 'services/family_circle_store.dart';
import 'services/locale_controller.dart';
import 'services/report_repository.dart';
import 'services/report_sync_service.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  await ReportRepository.init();
  LocaleController.instance.init();
  FamilyCircleStore.instance.init();
  await AuthService.instance.init();

  // Pending reports are retried while the app is running or reopened.
  ReportSyncService.instance.start();
  runApp(const SurakshyaSanchayaApp());
}

class SurakshyaSanchayaApp extends StatelessWidget {
  const SurakshyaSanchayaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: LocaleController.instance,
      builder: (context, _) {
        return MaterialApp(
          onGenerateTitle: (context) => AppStrings.of(context).appTitle,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          locale: LocaleController.instance.locale,
          supportedLocales: LocaleController.supportedLocales,
          localizationsDelegates: const [
            AppStrings.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: const _AuthGate(),
        );
      },
    );
  }
}

/// Rebuilds only when the authentication *status* changes.
///
/// AuthService also notifies for busy/progress updates. Rebuilding the whole
/// app (and the active form) for those updates used to disturb text fields and
/// the on-screen keyboard during login and registration.
class _AuthGate extends StatefulWidget {
  const _AuthGate();

  @override
  State<_AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<_AuthGate> {
  AuthStatus _status = AuthService.instance.status;

  @override
  void initState() {
    super.initState();
    AuthService.instance.addListener(_onAuthChanged);
  }

  @override
  void dispose() {
    AuthService.instance.removeListener(_onAuthChanged);
    super.dispose();
  }

  void _onAuthChanged() {
    final next = AuthService.instance.status;
    if (next == _status) return;
    if (mounted) setState(() => _status = next);
  }

  @override
  Widget build(BuildContext context) {
    switch (_status) {
      case AuthStatus.unknown:
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      case AuthStatus.unauthenticated:
        return const LoginScreen();
      case AuthStatus.authenticated:
        // Family Circle is optional and never blocks emergency reporting.
        return const DisasterScreen();
    }
  }
}
