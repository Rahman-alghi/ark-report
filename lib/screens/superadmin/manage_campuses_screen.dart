import 'package:flutter/material.dart';

import '../../models/campus_model.dart';
import '../../services/firestore_service.dart';
import '../../widgets/empty_state.dart';
import '../admin/manage_buildings_screen.dart';

class ManageCampusesScreen extends StatefulWidget {
  const ManageCampusesScreen({super.key, this.showAppBar = true});

  final bool showAppBar;

  @override
  State<ManageCampusesScreen> createState() => _ManageCampusesScreenState();
}

class _ManageCampusesScreenState extends State<ManageCampusesScreen> {
  final _service = FirestoreService();

  List<CampusModel> _campuses = const [];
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
      final campuses = await _service.getCampuses();
      if (!mounted) return;
      setState(() {
        _campuses = campuses;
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

  Future<void> _addCampus() async {
    final campus = await showDialog<CampusModel>(
      context: context,
      builder: (_) => const _CampusFormDialog(),
    );
    if (campus == null) return;
    try {
      await _service.saveCampus(campus: campus);
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Kampus ditambahkan')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menambah kampus: $e')),
      );
    }
  }

  Future<void> _editCampus(CampusModel campus) async {
    final updated = await showDialog<CampusModel>(
      context: context,
      builder: (_) => _CampusFormDialog(initial: campus),
    );
    if (updated == null) return;
    try {
      await _service.saveCampus(id: campus.id, campus: updated);
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Kampus diperbarui')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengubah kampus: $e')),
      );
    }
  }

  Future<void> _deleteCampus(CampusModel campus) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus kampus'),
        content: Text(
          'Hapus "${campus.nama}"? Data gedung, admin, dan laporan yang '
          'terkait tidak otomatis terhapus. Pastikan sudah dipindahkan.',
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
      await _service.deleteCampus(campus.id);
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Kampus dihapus')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menghapus kampus: $e')),
      );
    }
  }

  void _openBuildings(CampusModel campus) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ManageBuildingsScreen(
          campusId: campus.id,
          campusName: campus.nama,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: widget.showAppBar
          ? AppBar(title: const Text('Kelola Kampus'))
          : null,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addCampus,
        icon: const Icon(Icons.add),
        label: const Text('Tambah Kampus'),
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return EmptyState(
        icon: Icons.cloud_off_outlined,
        title: 'Gagal memuat kampus',
        message: '$_error',
        action: OutlinedButton.icon(
          onPressed: _load,
          icon: const Icon(Icons.refresh),
          label: const Text('Coba lagi'),
        ),
      );
    }
    if (_campuses.isEmpty) {
      return EmptyState(
        icon: Icons.school_outlined,
        title: 'Belum ada kampus',
        message: 'Tambahkan kampus pertamamu.',
        action: FilledButton.icon(
          onPressed: _addCampus,
          icon: const Icon(Icons.add),
          label: const Text('Tambah kampus'),
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
        itemCount: _campuses.length,
        itemBuilder: (context, index) {
          final campus = _campuses[index];
          return Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: const Icon(Icons.school_outlined),
              title: Text(campus.nama),
              subtitle: Text(
                '${campus.kota}\n${campus.domains.join(', ')}',
              ),
              isThreeLine: true,
              trailing: PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'buildings') {
                    _openBuildings(campus);
                  } else if (value == 'edit') {
                    _editCampus(campus);
                  } else if (value == 'delete') {
                    _deleteCampus(campus);
                  }
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(
                    value: 'buildings',
                    child: Text('Kelola Gedung'),
                  ),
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

class _CampusFormDialog extends StatefulWidget {
  const _CampusFormDialog({this.initial});

  final CampusModel? initial;

  @override
  State<_CampusFormDialog> createState() => _CampusFormDialogState();
}

class _CampusFormDialogState extends State<_CampusFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nama;
  late final TextEditingController _kota;
  late final TextEditingController _domains;

  @override
  void initState() {
    super.initState();
    _nama = TextEditingController(text: widget.initial?.nama ?? '');
    _kota = TextEditingController(text: widget.initial?.kota ?? '');
    _domains = TextEditingController(
      text: widget.initial?.domains.join(', ') ?? '',
    );
  }

  @override
  void dispose() {
    _nama.dispose();
    _kota.dispose();
    _domains.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final domains = _domains.text
        .split(',')
        .map((value) => value.trim().toLowerCase())
        .where((value) => value.isNotEmpty)
        .toList();
    Navigator.of(context).pop(
      CampusModel(
        id: widget.initial?.id ?? '',
        nama: _nama.text.trim(),
        kota: _kota.text.trim(),
        domains: domains,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.initial == null ? 'Tambah Kampus' : 'Ubah Kampus',
      ),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nama,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Nama kampus'),
                validator: (value) =>
                    (value == null || value.trim().isEmpty)
                        ? 'Nama wajib diisi'
                        : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _kota,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Kota'),
                validator: (value) =>
                    (value == null || value.trim().isEmpty)
                        ? 'Kota wajib diisi'
                        : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _domains,
                decoration: const InputDecoration(
                  labelText: 'Domain email',
                  helperText:
                      'Pisahkan dengan koma. Contoh: bsi.ac.id, student.bsi.ac.id',
                ),
                validator: (value) {
                  final domains = (value ?? '')
                      .split(',')
                      .map((e) => e.trim())
                      .where((e) => e.isNotEmpty)
                      .toList();
                  if (domains.isEmpty) return 'Minimal satu domain';
                  return null;
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: _submit,
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}
