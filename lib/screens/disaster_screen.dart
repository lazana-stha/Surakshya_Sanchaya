import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../models/report_types.dart';
import '../theme/app_theme.dart';
import '../widgets/app_brand.dart';
import '../widgets/language_menu_button.dart';
import '../widgets/notification_bell_button.dart';
import 'family_circle_screen.dart';
import 'report_list_screen.dart';
import 'status_screen.dart';

class DisasterScreen extends StatelessWidget {
  const DisasterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppTheme.green,
        foregroundColor: Colors.white,
        title: const AppBrand(),
        centerTitle: true,
        actions: [
          const LanguageMenuButton(),
          const NotificationBellButton(),
          IconButton(
            tooltip: s.reportsTooltip,
            icon: const Icon(Icons.list_alt),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ReportsListScreen()),
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                s.homePrompt,
                style: const TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const FamilyCircleScreen(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.groups),
                  label: Text(s.familyCircle),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: AppTheme.green,
                    side: const BorderSide(color: AppTheme.green, width: 1.5),
                    textStyle: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                itemCount: DisasterType.values.length,
                itemBuilder: (context, index) {
                  final disaster = DisasterType.values[index];

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: SizedBox(
                      height: 150,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(18),
                        child: Material(
                          color: AppTheme.green,
                          child: InkWell(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      StatusScreen(disaster: disaster),
                                ),
                              );
                            },
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                Image.asset(
                                  disaster.asset,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) =>
                                      Container(color: AppTheme.green),
                                ),
                                Container(color: Colors.black.withAlpha(105)),
                                Center(
                                  child: Text(
                                    s.disasterName(disaster),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 30,
                                      fontWeight: FontWeight.bold,
                                      shadows: [
                                        Shadow(
                                          color: Colors.black54,
                                          blurRadius: 8,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const Positioned(
                                  right: 18,
                                  top: 0,
                                  bottom: 0,
                                  child: Icon(
                                    Icons.arrow_forward_ios,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
