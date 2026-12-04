import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';

import 'l10n/app_strings.dart';
import 'screens/disaster_screen.dart';
import 'services/family_circle_store.dart';
import 'services/locale_controller.dart';
import 'services/report_repository.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Hive.initFlutter();

  // Opens the local Hive boxes and loads any reports saved previously.
  await ReportRepository.init();

  // Restore the language the user picked last time (defaults to Nepali).
  LocaleController.instance.init();

  // Initialise the local Family Circle and notification state.
  FamilyCircleStore.instance.init();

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
          home: const DisasterScreen(),
        );
      },
    );
  }
}
