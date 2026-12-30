import 'package:flutter/material.dart';

import '../../core/enums.dart';
import '../../core/theme.dart';
import '../../models/report_model.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/report_card.dart';
import 'create_report_screen.dart';
import 'report_detail_screen.dart';

class ReportListScreen extends StatefulWidget {
  const ReportListScreen({
    super.key,
    required this.title,
    required this.loader,
    required this.emptyTitle,
    this.emptyMessage,
    this.showReporter = false,
    this.enableFilters = false,
    this.showCreateButton = false,
    this.showAppBar = true,
  });

  final String title;
  final Future<List<ReportModel>> Function() loader;
  final String emptyTitle;
  final String? emptyMessage;
  final bool showReporter;
  final bool enableFilters;
  final bool showCreateButton;
  final bool showAppBar;

  @override
  State<ReportListScreen> createState() => _ReportListScreenState();
}

class _ReportListScreenState extends State<ReportListScreen> {
  List<ReportModel> _reports = const [];
  bool _loading = true;
  Object? _error;

  ReportStatus? _statusFilter;
  bool _urgentOnly = false;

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
      final data = await widget.loader();
      if (!mounted) return;
      setState(() {
        _reports = data;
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

  List<ReportModel> get _filtered {
    return _reports.where((report) {
      if (_statusFilter != null && report.status != _statusFilter) {
        return false;
      }
      if (_urgentOnly && !report.urgency.isHigh) {
        return false;
      }
      return true;
    }).toList();
  }

  Future<void> _openDetail(ReportModel report) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ReportDetailScreen(reportId: report.id),
      ),
    );
    if (mounted) _load();
  }

  Future<void> _createReport() async {
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const CreateReportScreen()),
    );
    if (created == true && mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: widget.showAppBar ? AppBar(title: Text(widget.title)) : null,
      floatingActionButton: widget.showCreateButton
          ? FloatingActionButton.extended(
              onPressed: _createReport,
              icon: const Icon(Icons.add_a_photo_outlined),
              label: const Text('Buat Laporan'),
            )
          : null,
      body: Column(
        children: [
          if (widget.enableFilters) _buildFilters(),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  Widget _buildFilters() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.only(
        top: widget.showAppBar ? AppSpace.sm : AppSpace.md,
        bottom: AppSpace.sm,
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.md),
        child: Row(
          children: [
            _filterChip(
              label: 'Semua status',
              selected: _statusFilter == null,
              onTap: () => setState(() => _statusFilter = null),
            ),
            for (final status in ReportStatus.values) ...[
              const SizedBox(width: AppSpace.sm),
              _filterChip(
                label: status.label,
                selected: _statusFilter == status,
                onTap: () => setState(
                  () => _statusFilter =
                      _statusFilter == status ? null : status,
                ),
              ),
            ],
            const SizedBox(width: AppSpace.md),
            _filterChip(
              label: 'Prioritas tinggi',
              selected: _urgentOnly,
              onTap: () => setState(() => _urgentOnly = !_urgentOnly),
            ),
          ],
        ),
      ),
    );
  }

  Widget _filterChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(AppSpace.radiusFull),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.md,
          vertical: AppSpace.sm,
        ),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary
              : AppColors.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(AppSpace.radiusFull),
          boxShadow: selected
              ? null
              : const [
                  BoxShadow(
                    color: Color(0x0A000000),
                    blurRadius: 6,
                    offset: Offset(0, 1),
                  ),
                ],
        ),
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: selected
                    ? AppColors.onPrimary
                    : AppColors.onSurfaceVariant,
              ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return EmptyState(
        icon: Icons.cloud_off_outlined,
        title: 'Gagal memuat laporan',
        message: '$_error',
        action: OutlinedButton.icon(
          onPressed: _load,
          icon: const Icon(Icons.refresh),
          label: const Text('Coba lagi'),
        ),
      );
    }

    final reports = _filtered;
    return RefreshIndicator(
      onRefresh: _load,
      child: reports.isEmpty
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                SizedBox(
                  height: MediaQuery.of(context).size.height * 0.6,
                  child: EmptyState(
                    icon: widget.enableFilters
                        ? Icons.filter_alt_off_outlined
                        : Icons.inbox_outlined,
                    title: widget.emptyTitle,
                    message: widget.emptyMessage,
                    action: widget.showCreateButton && !widget.enableFilters
                        ? FilledButton.icon(
                            onPressed: _createReport,
                            icon: const Icon(Icons.add_a_photo_outlined),
                            label: const Text('Buat laporan pertama'),
                          )
                        : null,
                  ),
                ),
              ],
            )
          : ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              itemCount: reports.length,
              itemBuilder: (context, index) {
                final report = reports[index];
                return ReportCard(
                  report: report,
                  showReporter: widget.showReporter,
                  onTap: () => _openDetail(report),
                );
              },
            ),
    );
  }
}
