import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/enums.dart';
import '../../core/theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/report_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/firestore_service.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/report_card.dart';
import '../reports/report_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.onSeeAll,
    required this.onCreate,
  });

  final VoidCallback onSeeAll;
  final VoidCallback onCreate;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const List<_CategoryChip> _chips = [
    _CategoryChip('Semua', null),
    _CategoryChip('Gedung & Ruang', {ReportCategory.furniture}),
    _CategoryChip('Listrik & AC', {ReportCategory.listrik, ReportCategory.ac}),
    _CategoryChip('Sanitasi', {ReportCategory.kebersihan}),
    _CategoryChip('Wi-Fi', {ReportCategory.it}),
  ];

  final _service = FirestoreService();

  List<ReportModel> _reports = const [];
  int _selectedChip = 0;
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

    final profile = context.read<AuthProvider>().profile!;
    try {
      final reports = switch (profile.role) {
        UserRole.user => await _service.getMyReports(profile.uid),
        UserRole.admin => await _service.getCampusReports(profile.campusId),
        UserRole.superAdmin => await _service.getAllReports(),
      };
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

  List<ReportModel> get _filteredReports {
    final categories = _chips[_selectedChip].categories;
    if (categories == null) return _reports;
    return _reports.where((r) => categories.contains(r.category)).toList();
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
    final profile = context.watch<AuthProvider>().profile!;
    final campus =
        profile.campusName.isEmpty ? 'Kampus Utama' : profile.campusName;

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 112),
        children: [
          _buildGreeting(context, profile.nama, campus),
          const SizedBox(height: AppSpace.lg),
          _buildQuickReport(context),
          const SizedBox(height: AppSpace.lg),
          _buildStats(context),
          const SizedBox(height: AppSpace.lg),
          _buildChips(context),
          const SizedBox(height: AppSpace.md),
          _buildRecentReports(context),
        ],
      ),
    );
  }

  Widget _buildGreeting(BuildContext context, String name, String campus) {
    final theme = Theme.of(context);

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Halo, ${Formatters.firstName(name)}!',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.headlineSmall,
              ),
              const SizedBox(height: AppSpace.xs),
              Text(
                '$campus • Pelaporan Fasilitas',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpace.sm),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.sm,
            vertical: AppSpace.xs,
          ),
          decoration: const BoxDecoration(
            color: AppColors.primaryFixed,
            borderRadius: BorderRadius.all(Radius.circular(AppSpace.radiusFull)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                'Siap Lapor',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: AppColors.onPrimaryFixedVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildQuickReport(BuildContext context) {
    final theme = Theme.of(context);

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppSpace.radiusLg),
      child: Stack(
        children: [
          Positioned(
            right: -32,
            top: -32,
            child: Container(
              width: 144,
              height: 144,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.surfaceTint.withValues(alpha: 0.3),
              ),
            ),
          ),
          Positioned(
            left: -24,
            bottom: -40,
            child: Container(
              width: 112,
              height: 112,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.secondaryContainer.withValues(alpha: 0.15),
              ),
            ),
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpace.md),
            decoration: const BoxDecoration(
              color: AppColors.primaryContainer,
              borderRadius:
                  BorderRadius.all(Radius.circular(AppSpace.radiusLg)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'LAPOR CEPAT',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: AppColors.onPrimaryContainer,
                              letterSpacing: 1.2,
                            ),
                          ),
                          const SizedBox(height: AppSpace.xs),
                          Text(
                            'Laporkan Kerusakan',
                            style: theme.textTheme.headlineSmall?.copyWith(
                              color: AppColors.surfaceContainerLowest,
                            ),
                          ),
                          const SizedBox(height: AppSpace.xs),
                          Text(
                            'Ambil foto kerusakan fasilitas kampus untuk ditindaklanjuti',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: AppColors.primaryFixedDim,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpace.sm),
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainerLowest
                            .withValues(alpha: 0.12),
                        borderRadius:
                            BorderRadius.circular(AppSpace.radiusLg),
                      ),
                      child: const Icon(
                        Icons.construction_rounded,
                        color: AppColors.secondaryFixedDim,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpace.md),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.secondaryContainer,
                      foregroundColor: AppColors.onSecondaryFixedVariant,
                      elevation: 1,
                    ),
                    onPressed: widget.onCreate,
                    icon: const Icon(Icons.photo_camera, size: 20),
                    label: const Text('Buat Laporan Foto'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStats(BuildContext context) {
    final theme = Theme.of(context);
    final total = _reports.length;
    final processed =
        _reports.where((r) => r.status == ReportStatus.diproses).length;
    final done =
        _reports.where((r) => r.status == ReportStatus.selesai).length;

    final stats = [
      _Stat('Total Laporan', total, AppColors.primary),
      _Stat('Diproses', processed, AppColors.secondary),
      _Stat('Selesai', done, AppColors.surfaceTint),
    ];

    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: AppSpace.sm,
      crossAxisSpacing: AppSpace.sm,
      childAspectRatio: 1.35,
      children: stats
          .map(
            (stat) => Container(
              padding: const EdgeInsets.all(AppSpace.sm),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLowest,
                borderRadius:
                    BorderRadius.circular(AppSpace.radiusLg),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x0A000000),
                    blurRadius: 6,
                    offset: Offset(0, 1),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    stat.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                  Text(
                    '${stat.value}',
                    style: theme.textTheme.headlineMedium?.copyWith(
                      color: stat.color,
                    ),
                  ),
                ],
              ),
            ),
          )
          .toList(),
    );
  }

  Widget _buildChips(BuildContext context) {
    return SizedBox(
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _chips.length,
        separatorBuilder: (_, _) => const SizedBox(width: AppSpace.sm),
        itemBuilder: (context, index) {
          final selected = _selectedChip == index;
          return FilterChip(
            label: Text(_chips[index].label),
            selected: selected,
            showCheckmark: false,
            onSelected: (_) => setState(() => _selectedChip = index),
            backgroundColor: AppColors.surfaceContainerLowest,
            selectedColor: AppColors.primary,
            side: BorderSide.none,
            elevation: selected ? 0 : 1,
            shadowColor: const Color(0x14000000),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppSpace.radiusFull),
            ),
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.md),
            labelStyle: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: selected
                      ? AppColors.onPrimary
                      : AppColors.onSurfaceVariant,
                ),
          );
        },
      ),
    );
  }

  Widget _buildRecentReports(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Laporan Terbaru', style: theme.textTheme.headlineSmall),
            TextButton(
              onPressed: widget.onSeeAll,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Lihat Semua',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: AppColors.primary,
                    ),
                  ),
                  const Icon(Icons.chevron_right, size: 16),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.xs),
        if (_loading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpace.xl),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_error != null)
          EmptyState(
            icon: Icons.cloud_off_outlined,
            title: 'Gagal memuat laporan',
            message: '$_error',
            action: OutlinedButton.icon(
              onPressed: _load,
              icon: const Icon(Icons.refresh),
              label: const Text('Coba lagi'),
            ),
          )
        else
          _buildReportList(),
      ],
    );
  }

  Widget _buildReportList() {
    final reports = _filteredReports.take(3).toList();

    if (reports.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: AppSpace.xl),
        decoration: BoxDecoration(
          color: AppColors.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(AppSpace.radiusLg),
        ),
        child: const EmptyState(
          icon: Icons.inbox_outlined,
          title: 'Belum ada laporan',
          message: 'Laporan terbaru akan muncul di sini.',
        ),
      );
    }

    return Column(
      children: reports
          .map(
            (report) => ReportCard(
              report: report,
              onTap: () => _openDetail(report),
            ),
          )
          .toList(),
    );
  }
}

class _CategoryChip {
  const _CategoryChip(this.label, this.categories);

  final String label;
  final Set<ReportCategory>? categories;
}

class _Stat {
  const _Stat(this.label, this.value, this.color);

  final String label;
  final int value;
  final Color color;
}
