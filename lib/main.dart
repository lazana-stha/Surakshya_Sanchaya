import 'package:flutter/material.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';

import 'screens/disaster_screen.dart';
import 'services/report_repository.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Hive.initFlutter();

  // Opens the local Hive boxes and loads any reports saved previously.
  await ReportRepository.init();

  runApp(const SurakshyaSanchayaApp());
}

class SurakshyaSanchayaApp extends StatelessWidget {
  const SurakshyaSanchayaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Surakshya Sanchaya',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const DisasterScreen(),
    );
  }
}
