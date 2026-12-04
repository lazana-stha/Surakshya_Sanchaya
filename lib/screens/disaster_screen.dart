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

  IconData _iconFor(DisasterType disaster) {
    switch (disaster) {
      case DisasterType.landslide:
        return Icons.terrain_rounded;
      case DisasterType.flood:
        return Icons.water_drop_rounded;
      case DisasterType.earthquake:
        return Icons.vibration_rounded;
      case DisasterType.fire:
        return Icons.local_fire_department_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppTheme.green,
        foregroundColor: Colors.white,
        title: const AppBrand(),
        centerTitle: false,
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
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppTheme.green, AppTheme.greenDark],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.green.withAlpha(45),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.appTitle,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    s.homePrompt,
                    style: const TextStyle(
                      color: Color(0xFFEAF6F2),
                      fontSize: 16,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const FamilyCircleScreen(),
                  ),
                );
              },
              icon: const Icon(Icons.groups_rounded),
              label: Text(s.familyCircle),
              style: OutlinedButton.styleFrom(
                backgroundColor: Colors.white,
                minimumSize: const Size.fromHeight(56),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              s.homePrompt,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 10),
            ...DisasterType.values.map((disaster) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: _DisasterCard(
                  title: s.disasterName(disaster),
                  icon: _iconFor(disaster),
                  asset: disaster.asset,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => StatusScreen(disaster: disaster),
                      ),
                    );
                  },
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

class _DisasterCard extends StatelessWidget {
  const _DisasterCard({
    required this.title,
    required this.icon,
    required this.asset,
    required this.onTap,
  });

  final String title;
  final IconData icon;
  final String asset;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppTheme.greenDark,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 132,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(
                asset,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const ColoredBox(color: AppTheme.greenDark),
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.black.withAlpha(120),
                      Colors.black.withAlpha(35),
                    ],
                    begin: Alignment.bottomLeft,
                    end: Alignment.topRight,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(18),
                child: Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: Colors.white.withAlpha(35),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.white.withAlpha(45)),
                      ),
                      child: Icon(icon, color: Colors.white),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          shadows: [
                            Shadow(color: Colors.black45, blurRadius: 8),
                          ],
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.arrow_forward_ios_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
