import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../models/report_types.dart';
import '../theme/app_theme.dart';
import 'report_screen.dart';

class StatusScreen extends StatelessWidget {
  final DisasterType disaster;

  const StatusScreen({super.key, required this.disaster});

  IconData _disasterIcon(DisasterType type) {
    switch (type) {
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
        title: Text(s.disasterName(disaster)),
        backgroundColor: AppTheme.green,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppTheme.border),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: AppTheme.greenSoft,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Icon(
                        _disasterIcon(disaster),
                        color: AppTheme.green,
                        size: 28,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.disasterName(disaster),
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            s.homePrompt,
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                  color: AppTheme.muted,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Expanded(
                child: _StatusAction(
                  color: AppTheme.green,
                  icon: Icons.verified_user_rounded,
                  label: s.iAmSafe,
                  subtitle: s.statusName(ReportStatus.safe),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ReportScreen(
                          disaster: disaster,
                          status: ReportStatus.safe,
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 14),
              Expanded(
                child: _StatusAction(
                  color: AppTheme.red,
                  icon: Icons.emergency_share_rounded,
                  label: s.needEmergencyHelp,
                  subtitle: s.statusName(ReportStatus.emergency),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ReportScreen(
                          disaster: disaster,
                          status: ReportStatus.emergency,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusAction extends StatelessWidget {
  const _StatusAction({
    required this.color,
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.onTap,
  });

  final Color color;
  final IconData icon;
  final String label;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: color.withAlpha(18),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(icon, size: 30, color: color),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(color: color),
                    ),
                    const SizedBox(height: 4),
                    Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
              ),
              Icon(Icons.arrow_forward_rounded, color: color),
            ],
          ),
        ),
      ),
    );
  }
}
