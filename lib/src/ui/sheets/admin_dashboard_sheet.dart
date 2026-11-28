import 'package:flutter/material.dart';

import '../../models/gift_mountain_models.dart';
import '../../state/app_controller.dart';
import '../festive_theme.dart';

/// Administrator Moderation & Asset Catalog Dashboard.
class AdminDashboardSheet extends StatefulWidget {
  const AdminDashboardSheet({
    super.key,
    required this.controller,
  });

  final GiftMountainController controller;

  @override
  State<AdminDashboardSheet> createState() => _AdminDashboardSheetState();
}

class _AdminDashboardSheetState extends State<AdminDashboardSheet>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  List<AppUser> _users = const <AppUser>[];

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this);
    _loadUsers();
  }

  Future<void> _loadUsers() async {
    try {
      final list = await widget.controller.repository.listUsers();
      if (mounted) setState(() => _users = list);
    } catch (_) {}
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final reports = widget.controller.reports;
        final chars = widget.controller.availableCharacters;
        final gifts = widget.controller.availableGifts;
        final envs = widget.controller.availableEnvironments;

        return Padding(
          padding: const EdgeInsets.fromLTRB(22, 18, 22, 20),
          child: Column(
            children: <Widget>[
              Row(
                children: <Widget>[
                  const Icon(
                    Icons.admin_panel_settings_rounded,
                    color: FestiveTheme.starlightGold,
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Platform Administration',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              TabBar(
                controller: _tabs,
                tabs: <Tab>[
                  Tab(
                    text: 'Reports (${widget.controller.pendingReportCount})',
                  ),
                  const Tab(text: '3D Assets'),
                  Tab(text: 'Users (${_users.length})'),
                ],
              ),
              const SizedBox(height: 12),
              Expanded(
                child: TabBarView(
                  controller: _tabs,
                  children: <Widget>[
                    reports.isEmpty
                        ? const Center(child: Text('No reported messages!'))
                        : ListView.separated(
                            itemCount: reports.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 10),
                            itemBuilder: (context, idx) {
                              final r = reports[idx];
                              final isPending =
                                  r.status == ReportStatus.pending;
                              return Card(
                                child: Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: <Widget>[
                                      Row(
                                        children: <Widget>[
                                          Chip(
                                            label: Text(
                                              r.status.name.toUpperCase(),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              'Sender: ${r.senderNameSnapshot} • /m/${r.mountainSlug}',
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        'Reason: ${r.reportReason}',
                                        style: const TextStyle(
                                          color: FestiveTheme.starlightGold,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Message: "${r.giftMessageSnapshot}"',
                                      ),
                                      if (isPending) ...<Widget>[
                                        const SizedBox(height: 10),
                                        Row(
                                          children: <Widget>[
                                            FilledButton.icon(
                                              onPressed: () {
                                                widget.controller.repository
                                                    .resolveReport(
                                                  report: r,
                                                  removeGift: true,
                                                );
                                              },
                                              icon: const Icon(
                                                Icons.delete_forever,
                                                size: 18,
                                              ),
                                              label: const Text('Remove Gift'),
                                            ),
                                            const SizedBox(width: 10),
                                            OutlinedButton(
                                              onPressed: () {
                                                widget.controller.repository
                                                    .resolveReport(
                                                  report: r,
                                                  removeGift: false,
                                                );
                                              },
                                              child: const Text('Dismiss'),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                    ListView(
                      children: <Widget>[
                        const Text(
                          'Characters',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        ...chars.map((c) {
                          return SwitchListTile(
                            title: Text('${c.previewEmoji} ${c.name}'),
                            subtitle: Text(c.characterType),
                            value: c.isAvailable,
                            onChanged: (v) {
                              widget.controller.repository.setAssetAvailability(
                                assetKey: 'char:${c.id}',
                                isAvailable: v,
                              );
                            },
                          );
                        }),
                        const Divider(),
                        const Text(
                          'Virtual Gifts',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        ...gifts.map((g) {
                          return SwitchListTile(
                            title: Text('${g.previewEmoji} ${g.name}'),
                            subtitle: Text(g.assetType),
                            value: g.isAvailable,
                            onChanged: (v) {
                              widget.controller.repository.setAssetAvailability(
                                assetKey: 'gift:${g.id}',
                                isAvailable: v,
                              );
                            },
                          );
                        }),
                        const Divider(),
                        const Text(
                          'Christmas Environments',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        ...envs.map((e) {
                          return SwitchListTile(
                            title: Text(e.name),
                            subtitle: Text(e.description),
                            value: e.isAvailable,
                            onChanged: (v) {
                              widget.controller.repository.setAssetAvailability(
                                assetKey: 'env:${e.id}',
                                isAvailable: v,
                              );
                            },
                          );
                        }),
                      ],
                    ),
                    ListView.separated(
                      itemCount: _users.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, idx) {
                        final u = _users[idx];
                        return Card(
                          child: ListTile(
                            leading: Icon(
                              u.isAdmin
                                  ? Icons.verified_user_rounded
                                  : Icons.person_rounded,
                              color: FestiveTheme.starlightGold,
                            ),
                            title: Text(u.displayName),
                            subtitle: Text('${u.email} • /m/${u.mountainSlug}'),
                            trailing: Chip(label: Text(u.role.name)),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
