import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';

import '../l10n/app_strings.dart';
import '../models/family_circle_models.dart';
import '../services/auth/auth_api_client.dart';
import '../services/auth/auth_service.dart';
import '../services/family_circle_api.dart';
import '../services/report_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/language_menu_button.dart';

class FamilyCircleScreen extends StatefulWidget {
  const FamilyCircleScreen({super.key, this.setupMode = false, this.onSetupComplete});

  final bool setupMode;
  final VoidCallback? onSetupComplete;

  @override
  State<FamilyCircleScreen> createState() => _FamilyCircleScreenState();
}

class _FamilyCircleScreenState extends State<FamilyCircleScreen> {
  final _api = FamilyCircleApi();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _codeController = TextEditingController();
  bool _loading = true;
  bool _busy = false;
  String? _error;
  String? _info;
  List<FamilyContact> _members = const [];
  List<FamilyInvitation> _pending = const [];
  List<FamilyInvitation> _received = const [];
  bool _completed = false;

  static const _cacheKey = 'family_circle_cache_v1';

  @override
  void initState() {
    super.initState();
    _loadCached();
    _load();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _phoneController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  void _loadCached() {
    try {
      if (!Hive.isBoxOpen(ReportRepository.settingsBoxName)) return;
      final raw = ReportRepository.settings.get(_cacheKey);
      if (raw is! String || raw.isEmpty) return;
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return;
      final map = decoded.cast<String, dynamic>();
      _members = ((map['members'] as List?) ?? [])
          .whereType<Map>()
          .map((e) => FamilyContact.fromJson(e.cast<String, dynamic>()))
          .toList();
      _completed = map['completed'] == true;
    } catch (_) {}
  }

  Future<void> _saveCache() async {
    try {
      if (!Hive.isBoxOpen(ReportRepository.settingsBoxName)) return;
      await ReportRepository.settings.put(
        _cacheKey,
        jsonEncode({
          'completed': _completed,
          'members': _members
              .map((m) => {
                    'userId': m.userId,
                    'fullName': m.fullName,
                    'email': m.email,
                    'phone': m.phone,
                    'addedAt': m.addedAt?.toIso8601String(),
                  })
              .toList(),
        }),
      );
    } catch (_) {}
  }

  Future<void> _load() async {
    setState(() {
      _loading = _members.isEmpty && _pending.isEmpty && _received.isEmpty;
      _error = null;
    });
    try {
      final results = await Future.wait([
        _api.getCircle(),
        _api.getPending(),
        _api.getReceived(),
      ]);
      final circle = results[0] as ({List<FamilyContact> members, bool completed});
      final pending = results[1] as List<FamilyInvitation>;
      final received = results[2] as List<FamilyInvitation>;
      if (!mounted) return;
      setState(() {
        _members = circle.members;
        _completed = circle.completed;
        _pending = pending;
        _received = received;
      });
      AuthService.instance.markFamilyCircleCompleted(circle.completed);
      await _saveCache();
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e is ApiException ? e.message : AppStrings.of(context).actionRequiresInternet);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _run(Future<void> Function() action, {String? successMessage}) async {
    setState(() {
      _busy = true;
      _error = null;
      _info = null;
    });
    try {
      await action();
      if (!mounted) return;
      if (successMessage != null) _info = successMessage;
      await _load();
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e is ApiException ? e.message : AppStrings.of(context).actionRequiresInternet);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _sendEmailInvite() async {
    final s = AppStrings.of(context);
    final email = _emailController.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      setState(() => _error = s.invalidEmail);
      return;
    }
    await _run(() async {
      final res = await _api.sendInvitation(email: email);
      if (!mounted) return;
      _emailController.clear();
      if (res.code != null) {
        _showCodeDialog(res.code!);
      }
    }, successMessage: s.invitationSent);
  }

  Future<void> _sendPhoneInvite() async {
    final s = AppStrings.of(context);
    final phone = _phoneController.text.trim();
    if (phone.isEmpty) {
      setState(() => _error = s.requiredField);
      return;
    }
    await _run(() async {
      final res = await _api.sendInvitation(phone: phone);
      if (!mounted) return;
      _phoneController.clear();
      if (res.code != null) {
        _showCodeDialog(res.code!);
      }
    }, successMessage: s.invitationSent);
  }

  void _showCodeDialog(String code) {
    final s = AppStrings.of(context);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.invitationCodeLabel),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(s.invitationCreatedShareCode),
            const SizedBox(height: 12),
            SelectableText(code, style: const TextStyle(fontWeight: FontWeight.w700)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: code));
              if (!ctx.mounted) return;
              Navigator.pop(ctx);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.codeCopied)));
              }
            },
            child: Text(s.copyCode),
          ),
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(s.cancel)),
        ],
      ),
    );
  }

  Future<void> _acceptByCode() async {
    final s = AppStrings.of(context);
    final code = _codeController.text.trim();
    if (code.isEmpty) {
      setState(() => _error = s.requiredField);
      return;
    }
    await _run(() async {
      await _api.acceptByCode(code);
      _codeController.clear();
    }, successMessage: s.invitationAccepted);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(s.familyCircleSetupTitle),
        automaticallyImplyLeading: !widget.setupMode,
        actions: [
          IconButton(tooltip: s.refresh, onPressed: _busy ? null : _load, icon: const Icon(Icons.refresh_rounded)),
          const LanguageMenuButton(),
        ],
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: _load,
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    _headerCard(s),
                    if (_error != null) _messageCard(_error!, isError: true),
                    if (_info != null) _messageCard(_info!, isError: false),
                    const SizedBox(height: 12),
                    _sectionTitle(s.addContact),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            TextField(
                              controller: _emailController,
                              keyboardType: TextInputType.emailAddress,
                              decoration: InputDecoration(labelText: s.inviteByEmail, prefixIcon: const Icon(Icons.email_outlined)),
                            ),
                            const SizedBox(height: 10),
                            ElevatedButton(onPressed: _busy ? null : _sendEmailInvite, child: Text(s.sendInvitation)),
                            const SizedBox(height: 12),
                            Text(s.orLabel, textAlign: TextAlign.center, style: const TextStyle(color: AppTheme.muted)),
                            const SizedBox(height: 12),
                            TextField(
                              controller: _phoneController,
                              keyboardType: TextInputType.phone,
                              decoration: InputDecoration(labelText: s.inviteByPhone, prefixIcon: const Icon(Icons.phone_outlined)),
                            ),
                            const SizedBox(height: 10),
                            ElevatedButton(onPressed: _busy ? null : _sendPhoneInvite, child: Text(s.sendInvitation)),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _sectionTitle(s.invitationCodeLabel),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            TextField(
                              controller: _codeController,
                              decoration: InputDecoration(labelText: s.enterInvitationCode, prefixIcon: const Icon(Icons.vpn_key_outlined)),
                            ),
                            const SizedBox(height: 10),
                            ElevatedButton(onPressed: _busy ? null : _acceptByCode, child: Text(s.acceptInvitation)),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _sectionTitle(s.receivedInvitations),
                    _receivedSection(s),
                    const SizedBox(height: 12),
                    _sectionTitle(s.pendingInvitations),
                    _pendingSection(s),
                    const SizedBox(height: 12),
                    _sectionTitle(s.acceptedContacts),
                    _membersSection(s),
                    const SizedBox(height: 20),
                    if (widget.setupMode)
                      SizedBox(
                        height: 52,
                        child: ElevatedButton.icon(
                          onPressed: _busy
                              ? null
                              : () async {
                                  if (widget.onSetupComplete != null) {
                                    widget.onSetupComplete!.call();
                                  } else if (Navigator.of(context).canPop()) {
                                    Navigator.of(context).pop();
                                  }
                                },
                          icon: const Icon(Icons.arrow_forward_rounded),
                          label: Text(s.continueToDashboard),
                        ),
                      ),
                    if (widget.setupMode)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          s.familyCircleOptionalNote,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _headerCard(AppStrings s) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: AppTheme.border)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(color: AppTheme.greenSoft, borderRadius: BorderRadius.circular(12)),
            child: const Icon(Icons.groups_rounded, color: AppTheme.green),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(s.familyCircleSetupIntro, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppTheme.muted, height: 1.45))),
        ],
      ),
    );
  }

  Widget _messageCard(String text, {required bool isError}) {
    final color = isError ? AppTheme.red : AppTheme.green;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: color.withAlpha(15), borderRadius: BorderRadius.circular(12), border: Border.all(color: color.withAlpha(60))),
        child: Text(text, style: TextStyle(color: color)),
      ),
    );
  }

  Widget _sectionTitle(String title) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(title, style: Theme.of(context).textTheme.titleMedium),
      );

  Widget _receivedSection(AppStrings s) {
    if (_received.isEmpty) return _emptyCard(s.noReceivedInvitations);
    return Column(
      children: _received
          .map((inv) => Card(
                child: ListTile(
                  title: Text(inv.targetLabel.isEmpty ? inv.id : inv.targetLabel),
                  subtitle: Text(inv.status),
                  trailing: Wrap(
                    spacing: 6,
                    children: [
                      TextButton(onPressed: _busy ? null : () => _run(() => _api.acceptById(inv.id), successMessage: s.invitationAccepted), child: Text(s.acceptInvitation)),
                      TextButton(onPressed: _busy ? null : () => _run(() => _api.rejectById(inv.id), successMessage: s.invitationRejected), child: Text(s.rejectInvitation)),
                    ],
                  ),
                ),
              ))
          .toList(),
    );
  }

  Widget _pendingSection(AppStrings s) {
    if (_pending.isEmpty) return _emptyCard(s.noPendingInvitations);
    return Column(
      children: _pending
          .map((inv) => Card(
                child: ListTile(
                  title: Text(inv.targetLabel.isEmpty ? inv.id : inv.targetLabel),
                  subtitle: Text(inv.status),
                  trailing: TextButton(onPressed: _busy ? null : () => _run(() => _api.cancelInvitation(inv.id), successMessage: s.invitationCancelled), child: Text(s.cancelInvitation)),
                ),
              ))
          .toList(),
    );
  }

  Widget _membersSection(AppStrings s) {
    if (_members.isEmpty) return _emptyCard(s.noAcceptedContacts);
    return Column(
      children: _members
          .map((m) => Card(
                child: ListTile(
                  leading: const CircleAvatar(backgroundColor: AppTheme.greenSoft, child: Icon(Icons.person_rounded, color: AppTheme.green)),
                  title: Text(m.fullName.isEmpty ? (m.email ?? m.userId) : m.fullName),
                  subtitle: Text([m.email, m.phone].whereType<String>().where((e) => e.isNotEmpty).join(' • ')),
                  trailing: TextButton(onPressed: _busy ? null : () => _run(() => _api.removeMember(m.userId), successMessage: s.memberRemoved), child: Text(s.removeContact)),
                ),
              ))
          .toList(),
    );
  }

  Widget _emptyCard(String text) => Card(child: Padding(padding: const EdgeInsets.all(16), child: Text(text, style: const TextStyle(color: AppTheme.muted))));
}
