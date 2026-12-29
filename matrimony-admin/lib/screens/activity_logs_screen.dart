import 'package:flutter/material.dart';

import '../data/demo_data.dart';
import '../models/admin_models.dart';
import '../services/app_language.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class ActivityLogsScreen extends StatefulWidget {
  final Future<void> Function(BuildContext, List<ActivityLogEntry>)?
      onDownloadExcel;

  const ActivityLogsScreen({super.key, this.onDownloadExcel});

  @override
  State<ActivityLogsScreen> createState() => _ActivityLogsScreenState();
}

class _ActivityLogsScreenState extends State<ActivityLogsScreen> {
  String _search = '';
  bool _refreshing = false;

  Future<void> _refresh() async {
    if (_refreshing) return;
    setState(() => _refreshing = true);
    try {
      await DemoStore.instance.loadAllFromBackend();
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  String? _resolveUniqueIdByUserId(DemoStore store, int userId) {
    for (final p in store.profiles) {
      if (p.userId == userId && p.uniqueId.trim().isNotEmpty) {
        return p.uniqueId.trim();
      }
    }
    return null;
  }

  String? _resolveUniqueIdByProfileId(DemoStore store, int profileId) {
    for (final p in store.profiles) {
      if ((p.backendId == profileId || p.id == profileId.toString()) &&
          p.uniqueId.trim().isNotEmpty) {
        return p.uniqueId.trim();
      }
    }
    return null;
  }

  String _resolveTarget(DemoStore store, ActivityLogEntry log) {
    final raw = log.target.trim();
    if (raw.isEmpty) return '—';

    final userMatch =
        RegExp(r'^user\s*#?(\d+)$', caseSensitive: false).firstMatch(raw);
    if (userMatch != null) {
      final uid = int.tryParse(userMatch.group(1)!);
      if (uid != null) {
        return _resolveUniqueIdByUserId(store, uid) ?? raw;
      }
    }

    final profileMatch =
        RegExp(r'^profile\s*#?(\d+)$', caseSensitive: false).firstMatch(raw);
    if (profileMatch != null) {
      final pid = int.tryParse(profileMatch.group(1)!);
      if (pid != null) {
        return _resolveUniqueIdByProfileId(store, pid) ?? raw;
      }
    }

    final numericId = int.tryParse(raw);
    if (numericId != null) {
      return _resolveUniqueIdByProfileId(store, numericId) ??
          _resolveUniqueIdByUserId(store, numericId) ??
          raw;
    }

    return raw;
  }

  String _formatDetailsValue(DemoStore store, String key, dynamic value) {
    if (value == null) return '—';
    final k = key.toLowerCase();
    final parsedId =
        value is int ? value : int.tryParse(value.toString().trim());
    if (parsedId != null) {
      if (k == 'user_id' || k.endsWith('_user_id')) {
        return _resolveUniqueIdByUserId(store, parsedId) ?? value.toString();
      }
      if (k == 'profile_id' || k.endsWith('_profile_id')) {
        return _resolveUniqueIdByProfileId(store, parsedId) ?? value.toString();
      }
    }
    if (value is List) return value.join(', ');
    return value.toString();
  }

  @override
  Widget build(BuildContext context) {
    final store = DemoStore.instance;
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Recent Activity Log')),
        actions: [
          if (widget.onDownloadExcel != null)
            IconButton(
              tooltip: tr('Download'),
              icon: const Icon(Icons.download_rounded),
              onPressed: () =>
                  widget.onDownloadExcel!(context, store.activityLogs),
            ),
          IconButton(
            tooltip: tr('Refresh'),
            icon: _refreshing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh_rounded),
            onPressed: _refreshing ? null : _refresh,
          ),
        ],
      ),
      body: AnimatedBuilder(
        animation: Listenable.merge([store, AppLanguage.instance]),
        builder: (context, _) {
          final allLogs = List<ActivityLogEntry>.from(store.activityLogs)
            ..sort((a, b) => b.timestamp.compareTo(a.timestamp));

          final q = _search.trim().toLowerCase();
          final filtered = allLogs.where((log) {
            if (q.isEmpty) return true;
            final resolvedTarget = _resolveTarget(store, log).toLowerCase();
            final detailsText = log.details == null
                ? ''
                : log.details!.entries
                    .map((e) =>
                        '${e.key} ${e.value} ${_formatDetailsValue(store, e.key, e.value)}')
                    .join(' ')
                    .toLowerCase();
            return log.action.toLowerCase().contains(q) ||
                log.target.toLowerCase().contains(q) ||
                resolvedTarget.contains(q) ||
                log.adminUser.toLowerCase().contains(q) ||
                log.id.toLowerCase().contains(q) ||
                detailsText.contains(q);
          }).toList();

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 760),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextField(
                          onChanged: (v) => setState(() => _search = v),
                          decoration: InputDecoration(
                            hintText: tr(
                                'Search logs by action, target, admin, or details...'),
                            prefixIcon: const Icon(Icons.search_rounded),
                            filled: true,
                            fillColor: Colors.white,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide:
                                  const BorderSide(color: AppColors.border),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${filtered.length} ${tr('log(s)')}',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: _refresh,
                  child: filtered.isEmpty
                      ? ListView(
                          children: [
                            const SizedBox(height: 120),
                            Center(
                              child: Text(
                                tr('No recent admin activity recorded.'),
                                style: const TextStyle(
                                    color: AppColors.textSecondary),
                              ),
                            ),
                          ],
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                          itemCount: filtered.length,
                          itemBuilder: (context, idx) {
                            final log = filtered[idx];
                            final detailsEntries =
                                log.details?.entries.toList() ?? const [];
                            final formattedTime = formatDateTime(
                              log.timestamp,
                              includeSeconds: true,
                            );

                            return Center(
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(maxWidth: 760),
                                child: Container(
                                  margin: const EdgeInsets.only(bottom: 10),
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(14),
                                    border:
                                        Border.all(color: AppColors.border),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 10, vertical: 4),
                                            decoration: BoxDecoration(
                                              color: AppColors.primaryContainer
                                                  .withValues(alpha: 0.7),
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                            ),
                                            child: Text(
                                              log.action.isEmpty
                                                  ? 'ACTION'
                                                  : log.action,
                                              style: const TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w800,
                                                color: AppColors.primary,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              formattedTime,
                                              textAlign: TextAlign.right,
                                              style: const TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600,
                                                color: AppColors.textSecondary,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 10),
                                      Row(
                                        children: [
                                          const Icon(
                                            Icons.track_changes_outlined,
                                            size: 15,
                                            color: AppColors.textSecondary,
                                          ),
                                          const SizedBox(width: 6),
                                          Expanded(
                                            child: Text(
                                              '${tr('Target')}: ${_resolveTarget(store, log)}',
                                              style: const TextStyle(
                                                fontSize: 13.5,
                                                fontWeight: FontWeight.w700,
                                                color: AppColors.textPrimary,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      Row(
                                        children: [
                                          const Icon(
                                            Icons.admin_panel_settings_outlined,
                                            size: 15,
                                            color: AppColors.textSecondary,
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            '${log.adminUser}  •  Log #${log.id}',
                                            style: const TextStyle(
                                              fontSize: 12.5,
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                      if (detailsEntries.isNotEmpty) ...[
                                        const SizedBox(height: 10),
                                        Container(
                                          width: double.infinity,
                                          padding: const EdgeInsets.all(10),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFF8FAFC),
                                            borderRadius:
                                                BorderRadius.circular(10),
                                            border: Border.all(
                                                color: AppColors.border),
                                          ),
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: detailsEntries.map((e) {
                                              return Padding(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        vertical: 2),
                                                child: Row(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    SizedBox(
                                                      width: 130,
                                                      child: Text(
                                                        '${e.key}:',
                                                        style: const TextStyle(
                                                          fontSize: 12,
                                                          fontWeight:
                                                              FontWeight.w600,
                                                          color: AppColors
                                                              .textSecondary,
                                                        ),
                                                      ),
                                                    ),
                                                    Expanded(
                                                      child: Text(
                                                        _formatDetailsValue(
                                                            store,
                                                            e.key,
                                                            e.value),
                                                        style: const TextStyle(
                                                          fontSize: 12,
                                                          fontWeight:
                                                              FontWeight.w600,
                                                          color: AppColors
                                                              .textPrimary,
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              );
                                            }).toList(),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
