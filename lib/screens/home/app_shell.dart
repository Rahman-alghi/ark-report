import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/enums.dart';
import '../../models/user_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/firestore_service.dart';
import '../../widgets/app_header.dart';
import '../../widgets/app_nav.dart';
import '../admin/manage_buildings_screen.dart';
import '../profile/profile_screen.dart';
import '../reports/create_report_screen.dart';
import '../notifications/notifications_screen.dart';
import '../reports/report_list_screen.dart';
import '../superadmin/manage_campuses_screen.dart';
import 'home_screen.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  final _service = FirestoreService();

  int _index = 0;
  int _refresh = 0;
  String? _signature;
  List<AppTab> _tabs = const [];

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<AuthProvider>().profile!;
    final signature =
        '${profile.role.name}|${profile.campusId}|${profile.uid}|$_refresh';
    if (signature != _signature) {
      _signature = signature;
      _tabs = _buildTabs(profile);
      if (_index >= _tabs.length) _index = 0;
    }

    final header = _headerForIndex(_index);

    return Scaffold(
      body: Column(
        children: [
          AppHeader(
            title: 'Ark Report',
            subtitle: header,
            onNotificationTap: _openNotifications,
            onProfileTap: () => setState(() => _index = _tabs.length - 1),
          ),
          Expanded(
            child: IndexedStack(
              index: _index,
              children: _tabs.map((t) => t.screen).toList(),
            ),
          ),
        ],
      ),
      bottomNavigationBar: AppBottomNav(
        tabs: _tabs,
        selectedIndex: _index,
        onTap: (value) => setState(() => _index = value),
        onCreate: _openCreateReport,
      ),
    );
  }

  String _headerForIndex(int index) {
    if (_tabs.isEmpty) return 'Beranda';
    return _tabs[index].label;
  }

  void _openNotifications() {
    final profile = context.read<AuthProvider>().profile!;
    if (profile.role == UserRole.user) {
      setState(() => _index = 2);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => NotificationsScreen(
          title: 'Notifikasi',
          loader: profile.isSuperAdmin
              ? _service.getAllReports
              : () => _service.getCampusReports(profile.campusId),
        ),
      ),
    );
  }

  Future<void> _openCreateReport() async {
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const CreateReportScreen()),
    );
    if (created == true && mounted) {
      setState(() => _refresh++);
    }
  }

  List<AppTab> _buildTabs(UserModel profile) {
    if (profile.isSuperAdmin) {
      return [
        AppTab(
          label: 'Beranda',
          icon: Icons.home_outlined,
          selectedIcon: Icons.home_rounded,
          screen: HomeScreen(
            key: ValueKey('home-$_refresh'),
            onSeeAll: () => setState(() => _index = 1),
            onCreate: _openCreateReport,
          ),
        ),
        AppTab(
          label: 'Laporan',
          icon: Icons.description_outlined,
          selectedIcon: Icons.description_rounded,
          screen: ReportListScreen(
            key: ValueKey('reports-$_refresh'),
            title: 'Semua Laporan',
            loader: _service.getAllReports,
            emptyTitle: 'Belum ada laporan',
            emptyMessage: 'Laporan dari semua kampus akan muncul di sini.',
            showReporter: true,
            enableFilters: true,
            showAppBar: false,
          ),
        ),
        AppTab(
          label: 'Kampus',
          icon: Icons.school_outlined,
          selectedIcon: Icons.school_rounded,
          screen: const ManageCampusesScreen(showAppBar: false),
        ),
        AppTab(
          label: 'Profil',
          icon: Icons.person_outline_rounded,
          selectedIcon: Icons.person_rounded,
          screen: const ProfileScreen(),
        ),
      ];
    }

    if (profile.role == UserRole.admin) {
      return [
        AppTab(
          label: 'Beranda',
          icon: Icons.home_outlined,
          selectedIcon: Icons.home_rounded,
          screen: HomeScreen(
            key: ValueKey('home-$_refresh'),
            onSeeAll: () => setState(() => _index = 1),
            onCreate: _openCreateReport,
          ),
        ),
        AppTab(
          label: 'Laporan',
          icon: Icons.description_outlined,
          selectedIcon: Icons.description_rounded,
          screen: ReportListScreen(
            key: ValueKey('reports-$_refresh'),
            title: 'Laporan Kampus',
            loader: () => _service.getCampusReports(profile.campusId),
            emptyTitle: 'Belum ada laporan',
            emptyMessage:
                'Laporan dari kampus ${profile.campusName} akan muncul di sini.',
            showReporter: true,
            enableFilters: true,
            showAppBar: false,
          ),
        ),
        AppTab(
          label: 'Gedung',
          icon: Icons.apartment_outlined,
          selectedIcon: Icons.apartment_rounded,
          screen: ManageBuildingsScreen(
            campusId: profile.campusId,
            campusName: profile.campusName,
            showAppBar: false,
          ),
        ),
        AppTab(
          label: 'Profil',
          icon: Icons.person_outline_rounded,
          selectedIcon: Icons.person_rounded,
          screen: const ProfileScreen(),
        ),
      ];
    }

    return [
      AppTab(
        label: 'Beranda',
        icon: Icons.home_outlined,
        selectedIcon: Icons.home_rounded,
        screen: HomeScreen(
          key: ValueKey('home-$_refresh'),
          onSeeAll: () => setState(() => _index = 1),
          onCreate: _openCreateReport,
        ),
      ),
      AppTab(
        label: 'Laporan',
        icon: Icons.description_outlined,
        selectedIcon: Icons.description_rounded,
        screen: ReportListScreen(
          key: ValueKey('reports-$_refresh'),
          title: 'Laporan Saya',
          loader: () => _service.getMyReports(profile.uid),
          emptyTitle: 'Belum ada laporan',
          emptyMessage:
              'Laporkan kerusakan fasilitas kampus lewat tombol di bawah.',
          showAppBar: false,
        ),
      ),
      AppTab(
        label: 'Notifikasi',
        icon: Icons.notifications_outlined,
        selectedIcon: Icons.notifications_rounded,
        screen: NotificationsScreen(
          key: ValueKey('notif-$_refresh'),
          title: 'Notifikasi',
          loader: () => _service.getMyReports(profile.uid),
          showAppBar: false,
        ),
      ),
      AppTab(
        label: 'Profil',
        icon: Icons.person_outline_rounded,
        selectedIcon: Icons.person_rounded,
        screen: const ProfileScreen(),
      ),
    ];
  }
}
