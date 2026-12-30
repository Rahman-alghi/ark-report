import 'package:flutter/material.dart';

import '../../core/enums.dart';
import '../../core/theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/report_model.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/status_chip.dart';
import '../reports/report_detail_screen.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({
    super.key,
    required this.title,
    required this.loader,
    this.showAppBar = true,
  });

  final String title;
  final Future<List<ReportModel>> Function() loader;
  final bool showAppBar;

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  List<ReportModel> _reports = const [];
  bool _loading = true;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final reports = await widget.loader();
      if (!mounted) return;
      setState(() {
        _reports = reports;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e;
        _loading = false;
      });
    }
  }

  Future<void> _openDetail(ReportModel report) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ReportDetailScreen(reportId: report.id),
      ),
    );
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: widget.showAppBar ? AppBar(title: Text(widget.title)) : null,
      body: RefreshIndicator(
        onRefresh: _load,
        child: _loading
            ? ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: const [
                  SizedBox(
                    height: 240,
                    child: Center(child: CircularProgressIndicator()),
                  ),
                ],
              )
            : _error != null
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      EmptyState(
                        icon: Icons.cloud_off_outlined,
                        title: 'Gagal memuat notifikasi',
                        message: '$_error',
                        action: OutlinedButton.icon(
                          onPressed: _load,
                          icon: const Icon(Icons.refresh),
                          label: const Text('Coba lagi'),
                        ),
                      ),
                    ],
                  )
                : _reports.isEmpty
                    ? ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        children: const [
                          SizedBox(height: 120),
                          EmptyState(
                            icon: Icons.notifications_none_rounded,
                            title: 'Belum ada notifikasi',
                            message: 'Update status laporan akan muncul di sini.',
                          ),
                        ],
                      )
                    : ListView.builder(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.all(AppSpace.md),
                        itemCount: _reports.length,
                        itemBuilder: (context, index) {
                          final report = _reports[index];
                          final location = report.buildingName.isEmpty
                              ? report.campusName
                              : report.buildingName;

                          return Card(
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: AppColors.primaryFixed,
                                child: Icon(
                                  report.status == ReportStatus.selesai
                                      ? Icons.check_circle_outline
                                      : report.status == ReportStatus.diproses
                                          ? Icons.build_outlined
                                          : Icons.mark_email_unread_outlined,
                                  color: AppColors.primary,
                                ),
                              ),
                              title: Text(
                                location.isEmpty ? 'Laporan' : location,
                                style: theme.textTheme.titleSmall,
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SizedBox(height: AppSpace.xs),
                                  Text(
                                    'Status laporan: ${report.status.label} • '
                                    '${Formatters.relative(report.createdAt)}',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: AppColors.onSurfaceVariant,
                                    ),
                                  ),
                                  const SizedBox(height: AppSpace.sm),
                                  StatusChip(status: report.status, compact: true),
                                ],
                              ),
                              isThreeLine: true,
                              onTap: () => _openDetail(report),
                            ),
                          );
                        },
                      ),
      ),
    );
  }
}
