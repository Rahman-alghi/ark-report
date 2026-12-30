import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/enums.dart';
import '../../core/theme.dart';
import '../../core/utils/formatters.dart';
import '../../models/report_model.dart';
import '../../models/user_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/firestore_service.dart';
import '../admin/manage_buildings_screen.dart';
import '../reports/report_list_screen.dart';
import '../superadmin/manage_admins_screen.dart';
import '../superadmin/manage_campuses_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _service = FirestoreService();

  List<ReportModel>? _reports;
  bool _loadingStats = true;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    final profile = context.read<AuthProvider>().profile;
    if (profile == null) {
      if (mounted) setState(() => _loadingStats = false);
      return;
    }
    try {
      final List<ReportModel> reports;
      if (profile.isSuperAdmin) {
        reports = await _service.getAllReports();
      } else if (profile.role == UserRole.admin) {
        reports = await _service.getCampusReports(profile.campusId);
      } else {
        reports = await _service.getMyReports(profile.uid);
      }
      if (!mounted) return;
      setState(() {
        _reports = reports;
        _loadingStats = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _reports = const [];
        _loadingStats = false;
      });
    }
  }

  Future<void> _refresh(AuthProvider auth) async {
    await auth.reloadProfile();
    await _loadStats();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final profile = auth.profile!;

    final total = _reports?.length ?? 0;
    final diproses =
        _reports?.where((r) => r.status == ReportStatus.diproses).length ?? 0;
    final selesai =
        _reports?.where((r) => r.status == ReportStatus.selesai).length ?? 0;

    return RefreshIndicator(
      onRefresh: () => _refresh(auth),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 112),
        children: [
          _ProfileCard(
            profile: profile,
            onEdit: () => _showInfoSheet(context, profile),
            onQr: () => _showQr(context, profile),
          ),
          const SizedBox(height: AppSpace.md),
          _ActivitySummary(
            loading: _loadingStats,
            total: total,
            diproses: diproses,
            selesai: selesai,
          ),
          const SizedBox(height: AppSpace.md),
          _buildMenu(context, profile, auth),
          const SizedBox(height: AppSpace.md),
          SizedBox(
            height: 48,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.errorContainer,
                foregroundColor: AppColors.onErrorContainer,
              ),
              onPressed: () => _confirmLogout(context, auth),
              icon: const Icon(Icons.logout, size: 20),
              label: const Text('Keluar dari Akun'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMenu(
    BuildContext context,
    UserModel profile,
    AuthProvider auth,
  ) {
    final theme = Theme.of(context);

    final items = <Widget>[
      _MenuItem(
        icon: Icons.person,
        title: 'Informasi Pribadi',
        subtitle: 'Data mahasiswa, email & kontak',
        iconBackground: AppColors.primaryFixed.withValues(alpha: 0.6),
        iconColor: AppColors.primary,
        onTap: () => _showInfoSheet(context, profile),
      ),
      _MenuItem(
        icon: Icons.history,
        title: 'Riwayat Laporan Saya',
        subtitle: 'Pantau semua laporan kerusakan',
        iconBackground: AppColors.secondaryFixed.withValues(alpha: 0.7),
        iconColor: AppColors.onSecondaryFixedVariant,
        onTap: () => _openReports(context, profile),
      ),
      _MenuItem(
        icon: Icons.notifications_active,
        title: 'Pengaturan Notifikasi',
        subtitle: 'Pembaruan status & pengingat',
        iconBackground: AppColors.surfaceContainerLow,
        iconColor: AppColors.primary,
        onTap: () => _toast(context, 'Pengaturan notifikasi belum tersedia.'),
      ),
      _MenuItem(
        icon: Icons.help,
        title: 'Bantuan & Panduan Kampus',
        subtitle: 'FAQ & kontak darurat fasilitas',
        iconBackground: AppColors.surfaceContainerLow,
        iconColor: AppColors.primary,
        onTap: () => _toast(context, 'Panduan kampus belum tersedia.'),
      ),
      _MenuItem(
        icon: Icons.info,
        title: 'Tentang Ark Report',
        subtitle: 'Versi 2.4.0 • Unit Sarpras Kampus',
        iconBackground: AppColors.surfaceContainerLow,
        iconColor: AppColors.primary,
        onTap: () => _showAbout(context),
      ),
      if (profile.isSuperAdmin)
        _MenuItem(
          icon: Icons.school,
          title: 'Kelola Kampus',
          subtitle: 'Data kampus & domain email',
          iconBackground: AppColors.primaryFixed.withValues(alpha: 0.6),
          iconColor: AppColors.primary,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const ManageCampusesScreen()),
          ),
        ),
      if (profile.isSuperAdmin)
        _MenuItem(
          icon: Icons.admin_panel_settings,
          title: 'Kelola Admin',
          subtitle: 'Promosikan & atur admin kampus',
          iconBackground: AppColors.primaryFixed.withValues(alpha: 0.6),
          iconColor: AppColors.primary,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const ManageAdminsScreen()),
          ),
        ),
      if (profile.isAdmin)
        _MenuItem(
          icon: Icons.apartment,
          title: 'Kelola Gedung',
          subtitle: 'Daftar gedung kampus',
          iconBackground: AppColors.primaryFixed.withValues(alpha: 0.6),
          iconColor: AppColors.primary,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => profile.isSuperAdmin
                  ? const ManageBuildingsScreen()
                  : ManageBuildingsScreen(
                      campusId: profile.campusId,
                      campusName: profile.campusName,
                    ),
            ),
          ),
        ),
      if (!profile.isAdmin)
        _MenuItem(
          icon: Icons.delete_forever,
          title: 'Hapus Akun',
          subtitle: 'Hapus permanen & daftar ulang',
          iconBackground: AppColors.errorContainer,
          iconColor: AppColors.error,
          onTap: auth.busy
              ? null
              : () => _confirmDeleteAccount(context, auth),
        ),
    ];

    final children = <Widget>[];
    for (final item in items) {
      if (children.isNotEmpty) children.add(const SizedBox(height: 4));
      children.add(item);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            'Pengaturan & Akun',
            style: theme.textTheme.titleMedium?.copyWith(
              color: AppColors.onSurface,
            ),
          ),
        ),
        const SizedBox(height: AppSpace.sm),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(AppSpace.sm),
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(AppSpace.radiusLg),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0F0F172A),
                blurRadius: 12,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Column(children: children),
        ),
      ],
    );
  }

  void _openReports(BuildContext context, UserModel profile) {
    final loader = profile.isSuperAdmin
        ? _service.getAllReports
        : profile.role == UserRole.admin
            ? () => _service.getCampusReports(profile.campusId)
            : () => _service.getMyReports(profile.uid);
    final title = profile.isSuperAdmin
        ? 'Semua Laporan'
        : profile.role == UserRole.admin
            ? 'Laporan Kampus'
            : 'Laporan Saya';

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ReportListScreen(
          title: title,
          loader: loader,
          emptyTitle: 'Belum ada laporan',
          emptyMessage: profile.isAdmin
              ? 'Laporan kampus akan muncul di sini.'
              : 'Laporkan kerusakan fasilitas kampus lewat tombol Lapor.',
          showReporter: profile.isAdmin,
          enableFilters: profile.isAdmin,
        ),
      ),
    );
  }

  void _showInfoSheet(BuildContext context, UserModel profile) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) {
        final theme = Theme.of(sheetContext);
        final idLabel =
            profile.userType == UserType.mahasiswa ? 'NIM / NIP' : 'NIP';
        final rows = <(String, String)>[
          ('Nama lengkap', profile.nama),
          (idLabel, profile.nim),
          ('Email', profile.email),
          ('Kampus', profile.campusId.isEmpty ? 'Pusat' : profile.campusName),
          ('Peran / Status', profile.userType.label),
          (
            'Verifikasi email',
            profile.emailVerified ? 'Terverifikasi' : 'Belum terverifikasi',
          ),
          ('Status akun', profile.status.label),
          (
            'Masa aktif',
            profile.isAdmin
                ? 'Tidak dibatasi untuk admin'
                : '${Formatters.date(profile.expireAt)} '
                    '(${Formatters.remainingDays(profile.expireAt)})',
          ),
        ];

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Informasi Akun', style: theme.textTheme.headlineSmall),
                const SizedBox(height: AppSpace.xs),
                Text(
                  'Data profil dikelola oleh admin kampus. Hubungi admin '
                  'untuk perubahan data.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpace.md),
                for (final row in rows)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpace.sm),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 120,
                          child: Text(
                            row.$1,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            row.$2.isEmpty ? '-' : row.$2,
                            style: theme.textTheme.bodyMedium,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showQr(BuildContext context, UserModel profile) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        final theme = Theme.of(dialogContext);
        final idLabel =
            profile.userType == UserType.mahasiswa ? 'NIM' : 'NIP';
        return AlertDialog(
          title: const Text('Kartu Kampus'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(AppSpace.md),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(AppSpace.radiusLg),
                  border: Border.all(color: AppColors.outlineVariant),
                ),
                child: const Icon(Icons.qr_code_2, size: 160),
              ),
              const SizedBox(height: AppSpace.md),
              Text(
                profile.nama,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium,
              ),
              Text(
                '$idLabel ${profile.nim}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Tutup'),
            ),
          ],
        );
      },
    );
  }

  void _showAbout(BuildContext context) {
    showAboutDialog(
      context: context,
      applicationName: 'Ark Report',
      applicationVersion: '2.4.0',
      applicationIcon: const Icon(Icons.account_balance_rounded, size: 40),
      children: const [
        Text(
          'Sistem pelaporan fasilitas kampus oleh Unit Sarpras Kampus. '
          'Laporkan kerusakan fasilitas dengan foto, lokasi, dan deskripsi.',
        ),
      ],
    );
  }

  void _toast(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _confirmLogout(BuildContext context, AuthProvider auth) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Keluar'),
        content: const Text('Yakin ingin keluar dari akun?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await auth.logout();
    }
  }

  Future<void> _confirmDeleteAccount(
    BuildContext context,
    AuthProvider auth,
  ) async {
    final password = await showDialog<String>(
      context: context,
      builder: (_) => const _DeleteAccountDialog(),
    );
    if (password == null) return;
    final ok = await auth.deleteAccount(password: password);
    if (!context.mounted) return;
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(auth.error ?? 'Gagal menghapus akun.')),
      );
    }
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({
    required this.profile,
    required this.onEdit,
    required this.onQr,
  });

  final UserModel profile;
  final VoidCallback onEdit;
  final VoidCallback onQr;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final subtitle = profile.isAdmin
        ? '${profile.role.label} • '
            '${profile.campusName.isEmpty ? 'Pusat' : profile.campusName}'
        : '${profile.userType.label} • ${profile.campusName}';
    final idLabel =
        profile.userType == UserType.mahasiswa ? 'NIM' : 'NIP';
    final initial =
        profile.nama.isNotEmpty ? profile.nama[0].toUpperCase() : '?';

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppSpace.radiusLg),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0F0F172A),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -32,
            top: -32,
            child: ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
              child: Container(
                width: 128,
                height: 128,
                decoration: BoxDecoration(
                  color: AppColors.primaryFixed.withValues(alpha: 0.4),
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpace.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    _Avatar(
                      initial: initial,
                      verified: profile.emailVerified,
                    ),
                    const SizedBox(width: AppSpace.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            profile.nama,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.headlineSmall,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: AppSpace.sm),
                          Wrap(
                            spacing: AppSpace.xs,
                            runSpacing: AppSpace.xs,
                            children: [
                              _ProfileBadge(
                                icon: Icons.badge_outlined,
                                text: '$idLabel ${profile.nim}',
                                background: AppColors.primaryFixed,
                                foreground: AppColors.onPrimaryFixedVariant,
                              ),
                              _ProfileBadge(
                                text: profile.emailVerified
                                    ? 'Terverifikasi'
                                    : 'Belum verifikasi',
                                background: profile.emailVerified
                                    ? AppColors.secondaryFixed
                                    : AppColors.errorContainer,
                                foreground: profile.emailVerified
                                    ? AppColors.onSecondaryFixedVariant
                                    : AppColors.onErrorContainer,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpace.md),
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 44,
                        child: FilledButton.icon(
                          onPressed: onEdit,
                          icon: const Icon(Icons.edit, size: 18),
                          label: const Text('Edit Profil'),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpace.sm),
                    SizedBox(
                      width: 44,
                      height: 44,
                      child: Material(
                        color: AppColors.surfaceContainerLow,
                        borderRadius:
                            BorderRadius.circular(AppSpace.radiusLg),
                        child: InkWell(
                          borderRadius:
                              BorderRadius.circular(AppSpace.radiusLg),
                          onTap: onQr,
                          child: const Icon(
                            Icons.qr_code_2,
                            size: 22,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.initial, required this.verified});

  final String initial;
  final bool verified;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 72,
      height: 72,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 72,
            height: 72,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [AppColors.primaryContainer, AppColors.primary],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Text(
              initial,
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    color: AppColors.onPrimary,
                  ),
            ),
          ),
          Positioned(
            right: -2,
            bottom: -2,
            child: Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: verified ? AppColors.primary : AppColors.outline,
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColors.surfaceContainerLowest,
                  width: 2,
                ),
              ),
              child: const Icon(
                Icons.verified,
                size: 14,
                color: AppColors.onPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileBadge extends StatelessWidget {
  const _ProfileBadge({
    this.icon,
    required this.text,
    required this.background,
    required this.foreground,
  });

  final IconData? icon;
  final String text;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.sm,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppSpace.radiusFull),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: foreground),
            const SizedBox(width: AppSpace.xs),
          ],
          Text(
            text,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: foreground,
                ),
          ),
        ],
      ),
    );
  }
}

class _ActivitySummary extends StatelessWidget {
  const _ActivitySummary({
    required this.loading,
    required this.total,
    required this.diproses,
    required this.selesai,
  });

  final bool loading;
  final int total;
  final int diproses;
  final int selesai;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Ringkasan Aktivitas',
                style: theme.textTheme.titleMedium?.copyWith(
                  color: AppColors.onSurface,
                ),
              ),
              Text(
                'Semester Ini',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.sm),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _StatCard(
                icon: Icons.assignment_outlined,
                iconBackground: AppColors.primaryFixed,
                iconColor: AppColors.onPrimaryFixedVariant,
                value: loading ? '—' : '$total',
                valueColor: AppColors.onSurface,
                label: 'Total Laporan',
              ),
              const SizedBox(width: AppSpace.sm),
              _StatCard(
                icon: Icons.hourglass_top,
                iconBackground: AppColors.secondaryFixed,
                iconColor: AppColors.onSecondaryFixedVariant,
                value: loading ? '—' : '$diproses',
                valueColor: AppColors.secondary,
                label: 'Diproses',
              ),
              const SizedBox(width: AppSpace.sm),
              _StatCard(
                icon: Icons.check_circle,
                iconBackground: AppColors.surfaceContainerLow,
                iconColor: AppColors.primary,
                value: loading ? '—' : '$selesai',
                valueColor: AppColors.primary,
                label: 'Selesai',
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.iconBackground,
    required this.iconColor,
    required this.value,
    required this.valueColor,
    required this.label,
  });

  final IconData icon;
  final Color iconBackground;
  final Color iconColor;
  final String value;
  final Color valueColor;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(AppSpace.md),
        decoration: BoxDecoration(
          color: AppColors.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(AppSpace.radiusLg),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0F0F172A),
              blurRadius: 12,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: iconBackground,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 20, color: iconColor),
            ),
            const SizedBox(height: AppSpace.xs),
            Text(
              value,
              style: theme.textTheme.headlineMedium?.copyWith(
                color: valueColor,
              ),
            ),
            Text(
              label,
              textAlign: TextAlign.center,
              style: theme.textTheme.labelSmall?.copyWith(
                color: AppColors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MenuItem extends StatelessWidget {
  const _MenuItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.iconBackground,
    required this.iconColor,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color iconBackground;
  final Color iconColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppSpace.radiusMd),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.sm,
          vertical: AppSpace.sm,
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: iconBackground,
                borderRadius: BorderRadius.circular(AppSpace.radiusMd),
              ),
              child: Icon(icon, size: 20, color: iconColor),
            ),
            const SizedBox(width: AppSpace.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: AppColors.onSurface,
                    ),
                  ),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right,
              size: 20,
              color: AppColors.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}

class _DeleteAccountDialog extends StatefulWidget {
  const _DeleteAccountDialog();

  @override
  State<_DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<_DeleteAccountDialog> {
  final _controller = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final canDelete = _controller.text.trim().isNotEmpty;

    return AlertDialog(
      title: const Text('Hapus akun?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Akun akan dihapus permanen dan kamu tidak bisa login lagi '
            'dengan email ini. Laporan yang pernah kamu buat tetap tersimpan. '
            'Untuk pindah kampus, hapus akun lalu daftar ulang.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: AppColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpace.md),
          TextField(
            controller: _controller,
            obscureText: _obscure,
            autofocus: true,
            decoration: InputDecoration(
              labelText: 'Password',
              prefixIcon: const Icon(Icons.lock_outline),
              suffixIcon: IconButton(
                icon: Icon(
                  _obscure
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
                onPressed: () => setState(() => _obscure = !_obscure),
              ),
            ),
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) {
              if (canDelete) Navigator.of(context).pop(_controller.text);
            },
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.error,
            foregroundColor: AppColors.onError,
          ),
          onPressed: canDelete
              ? () => Navigator.of(context).pop(_controller.text)
              : null,
          child: const Text('Hapus'),
        ),
      ],
    );
  }
}
