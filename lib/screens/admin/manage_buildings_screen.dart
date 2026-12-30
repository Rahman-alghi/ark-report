import 'package:flutter/material.dart';

import '../../models/building_model.dart';
import '../../models/campus_model.dart';
import '../../services/firestore_service.dart';
import '../../widgets/empty_state.dart';

class ManageBuildingsScreen extends StatefulWidget {
  const ManageBuildingsScreen({
    super.key,
    this.campusId,
    this.campusName,
    this.showAppBar = true,
  });

  /// Jika null, layar ini dipakai super admin dan menampilkan pilihan kampus.
  final String? campusId;
  final String? campusName;
  final bool showAppBar;

  @override
  State<ManageBuildingsScreen> createState() => _ManageBuildingsScreenState();
}

class _ManageBuildingsScreenState extends State<ManageBuildingsScreen> {
  final _service = FirestoreService();

  List<CampusModel> _campuses = const [];
  CampusModel? _campus;
  List<BuildingModel> _buildings = const [];
  bool _loading = true;
  bool _loadingCampuses = false;
  Object? _error;

  bool get _isSuperAdminView => widget.campusId == null;

  @override
  void initState() {
    super.initState();
    if (widget.campusId != null) {
      _campus = CampusModel(
        id: widget.campusId!,
        nama: widget.campusName ?? '',
        kota: '',
        domains: const [],
      );
      _loadBuildings();
    } else {
      _initCampuses();
    }
  }

  Future<void> _initCampuses() async {
    setState(() {
      _loadingCampuses = true;
      _error = null;
    });
    try {
      final campuses = await _service.getCampuses();
      if (!mounted) return;
      setState(() {
        _campuses = campuses;
        _campus = campuses.isNotEmpty ? campuses.first : null;
        _loadingCampuses = false;
      });
      if (_campus != null) {
        await _loadBuildings();
      } else {
        setState(() => _loading = false);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e;
        _loading = false;
        _loadingCampuses = false;
      });
    }
  }

  Future<void> _loadBuildings() async {
    final campus = _campus;
    if (campus == null) {
      setState(() {
        _buildings = const [];
        _loading = false;
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final buildings = await _service.getBuildings(campus.id);
      if (!mounted) return;
      setState(() {
        _buildings = buildings;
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

  Future<String?> _askName({required String title, String? initial}) async {
    final controller = TextEditingController(text: initial ?? '');
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            labelText: 'Nama gedung',
            hintText: 'Contoh: Gedung A',
          ),
          onSubmitted: (value) =>
              Navigator.of(dialogContext).pop(value.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(controller.text.trim()),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (result == null || result.isEmpty) return null;
    return result;
  }

  Future<void> _addBuilding() async {
    final name = await _askName(title: 'Tambah Gedung');
    if (name == null || _campus == null) return;
    try {
      await _service.addBuilding(campusId: _campus!.id, nama: name);
      await _loadBuildings();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gedung ditambahkan')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menambah gedung: $e')),
      );
    }
  }

  Future<void> _editBuilding(BuildingModel building) async {
    final name = await _askName(title: 'Ubah Gedung', initial: building.nama);
    if (name == null) return;
    try {
      await _service.updateBuilding(id: building.id, nama: name);
      await _loadBuildings();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gedung diperbarui')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengubah gedung: $e')),
      );
    }
  }

  Future<void> _deleteBuilding(BuildingModel building) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus gedung'),
        content: Text(
          'Hapus "${building.nama}"? Laporan lama yang memakai gedung ini '
          'tidak akan terhapus.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await _service.deleteBuilding(building.id);
      await _loadBuildings();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gedung dihapus')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menghapus gedung: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: widget.showAppBar
          ? AppBar(title: const Text('Kelola Gedung'))
          : null,
      floatingActionButton: _campus == null
          ? null
          : FloatingActionButton.extended(
              onPressed: _addBuilding,
              icon: const Icon(Icons.add),
              label: const Text('Tambah Gedung'),
            ),
      body: Column(
        children: [
          if (_isSuperAdminView)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: _buildCampusSelector(),
            )
          else if (_campus!.nama.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Row(
                children: [
                  const Icon(Icons.school_outlined, size: 18),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      _campus!.nama,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ),
                ],
              ),
            ),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  Widget _buildCampusSelector() {
    if (_loadingCampuses) {
      return const LinearProgressIndicator();
    }
    if (_campuses.isEmpty) {
      return const SizedBox.shrink();
    }
    return DropdownButtonFormField<CampusModel>(
      initialValue: _campus,
      isExpanded: true,
      decoration: const InputDecoration(
        labelText: 'Pilih kampus',
        prefixIcon: Icon(Icons.school_outlined),
      ),
      items: _campuses
          .map(
            (campus) => DropdownMenuItem(
              value: campus,
              child: Text(campus.nama, overflow: TextOverflow.ellipsis),
            ),
          )
          .toList(),
      onChanged: (value) {
        if (value == null) return;
        setState(() => _campus = value);
        _loadBuildings();
      },
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return EmptyState(
        icon: Icons.cloud_off_outlined,
        title: 'Gagal memuat gedung',
        message: '$_error',
        action: OutlinedButton.icon(
          onPressed: _isSuperAdminView ? _initCampuses : _loadBuildings,
          icon: const Icon(Icons.refresh),
          label: const Text('Coba lagi'),
        ),
      );
    }
    if (_campus == null) {
      return const EmptyState(
        icon: Icons.school_outlined,
        title: 'Belum ada kampus',
        message: 'Tambahkan data kampus terlebih dahulu.',
      );
    }
    if (_buildings.isEmpty) {
      return EmptyState(
        icon: Icons.apartment_outlined,
        title: 'Belum ada gedung',
        message: 'Tambahkan gedung untuk kampus ini.',
        action: FilledButton.icon(
          onPressed: _addBuilding,
          icon: const Icon(Icons.add),
          label: const Text('Tambah gedung'),
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _loadBuildings,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
        itemCount: _buildings.length,
        itemBuilder: (context, index) {
          final building = _buildings[index];
          return Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: const Icon(Icons.apartment_outlined),
              title: Text(building.nama),
              trailing: PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'edit') {
                    _editBuilding(building);
                  } else if (value == 'delete') {
                    _deleteBuilding(building);
                  }
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(value: 'edit', child: Text('Ubah')),
                  PopupMenuItem(value: 'delete', child: Text('Hapus')),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
