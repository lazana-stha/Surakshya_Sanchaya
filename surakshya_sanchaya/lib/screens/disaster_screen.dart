import 'package:flutter/material.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';

import '../formats/report_time.dart';
import '../l10n/app_strings.dart';
import '../models/report_record.dart';
import '../models/report_types.dart';
import '../services/auth/auth_service.dart';
import '../services/report_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/app_brand.dart';
import '../widgets/language_menu_button.dart';
import '../widgets/notification_bell_button.dart';
import 'family_circle_screen.dart';
import 'report_detail_screen.dart';
import 'report_list_screen.dart';
import 'report_screen.dart';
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

  Future<void> _confirmLogout(BuildContext context) async {
    final s = AppStrings.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.logoutConfirmTitle),
        content: Text(s.logoutConfirmBody),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(s.cancel)),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: Text(s.logout)),
        ],
      ),
    );
    if (ok == true) {
      await AuthService.instance.logout();
    }
  }

  Future<void> _openReportPicker(BuildContext context, ReportStatus status) async {
    final disaster = await showModalBottomSheet<DisasterType>(
      context: context,
      builder: (ctx) {
        final sheetStrings = AppStrings.of(ctx);
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 8),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppTheme.border,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                child: Text(
                  sheetStrings.chooseDisaster,
                  style: Theme.of(ctx).textTheme.titleMedium,
                ),
              ),
              for (final type in DisasterType.values)
                ListTile(
                  leading: Icon(_iconFor(type), color: AppTheme.green),
                  title: Text(sheetStrings.disasterName(type)),
                  onTap: () => Navigator.pop(ctx, type),
                ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );

    if (disaster == null || !context.mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ReportScreen(disaster: disaster, status: status),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);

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
            icon: const Icon(Icons.list_alt_rounded),
            onPressed: () {
              Navigator.push(context, MaterialPageRoute(builder: (_) => const ReportsListScreen()));
            },
          ),
          IconButton(
            tooltip: s.logout,
            icon: const Icon(Icons.logout_rounded),
            onPressed: () => _confirmLogout(context),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 700;
            final actions = [
              _QuickAction(
                color: AppTheme.red,
                icon: Icons.emergency_share_rounded,
                label: s.emergencyReport,
                hint: s.emergencyReportHint,
                onTap: () => _openReportPicker(context, ReportStatus.emergency),
              ),
              _QuickAction(
                color: AppTheme.green,
                icon: Icons.verified_user_rounded,
                label: s.iAmSafe,
                hint: s.safeHint,
                onTap: () => _openReportPicker(context, ReportStatus.safe),
              ),
            ];

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              children: [
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppTheme.border),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: AppTheme.greenSoft,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(Icons.health_and_safety_rounded, color: AppTheme.green, size: 26),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(s.appTitle, style: theme.textTheme.titleLarge),
                            const SizedBox(height: 4),
                            Text(s.homePrompt, style: theme.textTheme.bodyMedium?.copyWith(color: AppTheme.muted)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                _SectionTitle(title: s.quickActions),
                const SizedBox(height: 10),
                if (wide)
                  Row(
                    children: [
                      Expanded(child: actions[0]),
                      const SizedBox(width: 12),
                      Expanded(child: actions[1]),
                    ],
                  )
                else
                  Column(
                    children: [
                      actions[0],
                      const SizedBox(height: 12),
                      actions[1],
                    ],
                  ),
                const SizedBox(height: 20),
                _SectionTitle(title: s.disasterCategories),
                const SizedBox(height: 10),
                if (wide)
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      for (final disaster in DisasterType.values)
                        SizedBox(
                          width: (constraints.maxWidth - 44) / 2,
                          child: _DisasterCard(
                            title: s.disasterName(disaster),
                            icon: _iconFor(disaster),
                            asset: disaster.asset,
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => StatusScreen(disaster: disaster)),
                              );
                            },
                          ),
                        ),
                    ],
                  )
                else
                  Column(
                    children: [
                      for (final disaster in DisasterType.values) ...[
                        _DisasterCard(
                          title: s.disasterName(disaster),
                          icon: _iconFor(disaster),
                          asset: disaster.asset,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => StatusScreen(disaster: disaster)),
                            );
                          },
                        ),
                        const SizedBox(height: 10),
                      ],
                    ],
                  ),
                const SizedBox(height: 12),
                _SectionTitle(
                  title: s.recentReports,
                  action: TextButton(
                    onPressed: () {
                      Navigator.push(context, MaterialPageRoute(builder: (_) => const ReportsListScreen()));
                    },
                    child: Text(s.viewAll),
                  ),
                ),
                const SizedBox(height: 8),
                ValueListenableBuilder<Box>(
                  valueListenable: ReportRepository.reports.listenable(),
                  builder: (context, box, _) {
                    final records = ReportRepository.records.take(3).toList();
                    if (records.isEmpty) {
                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Text(s.noReports, style: theme.textTheme.bodyMedium?.copyWith(color: AppTheme.muted)),
                        ),
                      );
                    }
                    return Column(
                      children: [
                        for (final record in records) ...[
                          _RecentReportTile(record: record),
                          const SizedBox(height: 8),
                        ],
                      ],
                    );
                  },
                ),
                const SizedBox(height: 12),
                _SectionTitle(title: s.familyCircle),
                Card(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () {
                      Navigator.push(context, MaterialPageRoute(builder: (_) => const FamilyCircleScreen()));
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: AppTheme.greenSoft,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(Icons.groups_rounded, color: AppTheme.green),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(s.familyCircle, style: theme.textTheme.titleMedium),
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: AppTheme.greenSoft,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Text(
                                        s.optional,
                                        style: theme.textTheme.bodySmall?.copyWith(color: AppTheme.green),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(s.familyCircleIntro, style: theme.textTheme.bodySmall),
                              ],
                            ),
                          ),
                          const Icon(Icons.chevron_right_rounded, color: AppTheme.muted),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, this.action});

  final String title;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(title, style: Theme.of(context).textTheme.titleMedium)),
        ?action,
      ],
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.color,
    required this.icon,
    required this.label,
    required this.hint,
    required this.onTap,
  });

  final Color color;
  final IconData icon;
  final String label;
  final String hint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: color.withAlpha(18),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(icon, color: color),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 2),
                    Text(hint, style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_rounded, color: AppTheme.muted, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}

class _DisasterCard extends StatelessWidget {
  const _DisasterCard({required this.title, required this.icon, required this.asset, required this.onTap});

  final String title;
  final IconData icon;
  final String asset;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  width: 56,
                  height: 56,
                  child: Image.asset(
                    asset,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => ColoredBox(
                      color: AppTheme.greenSoft,
                      child: Icon(icon, color: AppTheme.green),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: AppTheme.muted),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecentReportTile extends StatelessWidget {
  const _RecentReportTile({required this.record});

  final ReportRecord record;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final statusColor = record.isSafe ? AppTheme.green : AppTheme.red;
    final syncColor = record.isSynced
        ? AppTheme.green
        : record.isFailed
            ? AppTheme.red
            : const Color(0xFFB26A00);

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => ReportDetailScreen(reportKey: record.key)),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: statusColor.withAlpha(18),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  record.isSafe ? Icons.verified_user_rounded : Icons.emergency_share_rounded,
                  color: statusColor,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      record.type != null ? s.disasterName(record.type!) : record.typeRaw,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${s.syncLabel(record.syncStatus)}  •  ${formatReportTime(record.createdAt)}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(color: syncColor),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: AppTheme.muted),
            ],
          ),
        ),
      ),
    );
  }
}
