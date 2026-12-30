import 'package:flutter/material.dart';

import '../../core/enums.dart';
import '../../models/campus_model.dart';
import '../../models/user_model.dart';
import '../../services/firestore_service.dart';
import '../../widgets/empty_state.dart';

class ManageAdminsScreen extends StatefulWidget {
  const ManageAdminsScreen({super.key, this.showAppBar = true});

  final bool showAppBar;

  @override
  State<ManageAdminsScreen> createState() => _ManageAdminsScreenState();
}

class _ManageAdminsScreenState extends State<ManageAdminsScreen> {
  final _service = FirestoreService();

  List<UserModel> _users = const [];
  List<CampusModel> _campuses = const [];
  bool _loading = true;
  bool _working = false;
  Object? _error;

  List<UserModel> get _admins =>
      _users.where((user) => user.role == UserRole.admin).toList();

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
      final users = await _service.getUsers();
      final campuses = await _service.getCampuses();
      if (!mounted) return;
      setState(() {
        _users = users;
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

  Future<void> _addAdmin() async {
    if (_campuses.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tambahkan data kampus terlebih dahulu'),
        ),
      );
      return;
    }
    final request = await showDialog<_PromotionRequest>(
      context: context,
      builder: (_) => _AddAdminDialog(campuses: _campuses),
    );
    if (request == null) return;
    await _promoteByEmail(request.email, request.campus);
  }

  Future<void> _promoteByEmail(String email, CampusModel campus) async {
    setState(() => _working = true);
    try {
      final user = await _service.findUserByEmail(email);
      if (user == null) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Pengguna "$email" belum terdaftar. Minta user daftar dulu.',
            ),
          ),
        );
        return;
      }
      if (user.isSuperAdmin) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Super admin tidak bisa diubah')),
        );
        return;
      }
      await _service.promoteToAdmin(uid: user.uid, campus: campus);
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${user.nama} sekarang admin ${campus.nama}'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mempromosikan admin: $e')),
      );
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _changeCampus(UserModel admin) async {
    if (_campuses.isEmpty) return;
    CampusModel? currentCampus;
    for (final campus in _campuses) {
      if (campus.id == admin.campusId) {
        currentCampus = campus;
        break;
      }
    }
    final campus = await showDialog<CampusModel>(
      context: context,
      builder: (_) => _CampusPickerDialog(
        campuses: _campuses,
        initial: currentCampus,
      ),
    );
    if (campus == null) return;
    setState(() => _working = true);
    try {
      await _service.promoteToAdmin(uid: admin.uid, campus: campus);
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${admin.nama} dipindah ke ${campus.nama}'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memindahkan admin: $e')),
      );
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _demoteAdmin(UserModel admin) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Jadikan pengguna biasa'),
        content: Text(
          'Cabut akses admin dari ${admin.nama}? '
          'Akun akan menjadi pengguna biasa di kampus ${admin.campusName}.',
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
            child: const Text('Cabut'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    setState(() => _working = true);
    try {
      await _service.demoteToUser(admin.uid);
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Admin ${admin.nama} dicabut')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mencabut admin: $e')),
      );
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: widget.showAppBar
          ? AppBar(title: const Text('Kelola Admin'))
          : null,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _working ? null : _addAdmin,
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('Tambah Admin'),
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
        title: 'Gagal memuat data admin',
        message: '$_error',
        action: OutlinedButton.icon(
          onPressed: _load,
          icon: const Icon(Icons.refresh),
          label: const Text('Coba lagi'),
        ),
      );
    }
    final admins = _admins;
    if (admins.isEmpty) {
      return EmptyState(
        icon: Icons.admin_panel_settings_outlined,
        title: 'Belum ada admin',
        message:
            'Promosikan pengguna yang sudah terdaftar menjadi admin kampus.',
        action: FilledButton.icon(
          onPressed: _addAdmin,
          icon: const Icon(Icons.person_add_alt_1),
          label: const Text('Tambah admin'),
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
        itemCount: admins.length,
        itemBuilder: (context, index) {
          final admin = admins[index];
          return Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: CircleAvatar(
                child: Text(
                  admin.nama.isNotEmpty ? admin.nama[0].toUpperCase() : '?',
                ),
              ),
              title: Text(admin.nama),
              subtitle: Text('${admin.email}\n${admin.campusName}'),
              isThreeLine: true,
              trailing: _working
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : PopupMenuButton<String>(
                      onSelected: (value) {
                        if (value == 'campus') {
                          _changeCampus(admin);
                        } else if (value == 'demote') {
                          _demoteAdmin(admin);
                        }
                      },
                      itemBuilder: (context) => const [
                        PopupMenuItem(
                          value: 'campus',
                          child: Text('Pindah kampus'),
                        ),
                        PopupMenuItem(
                          value: 'demote',
                          child: Text('Jadikan pengguna'),
                        ),
                      ],
                    ),
            ),
          );
        },
      ),
    );
  }
}

class _PromotionRequest {
  const _PromotionRequest({required this.email, required this.campus});

  final String email;
  final CampusModel campus;
}

class _AddAdminDialog extends StatefulWidget {
  const _AddAdminDialog({required this.campuses});

  final List<CampusModel> campuses;

  @override
  State<_AddAdminDialog> createState() => _AddAdminDialogState();
}

class _AddAdminDialogState extends State<_AddAdminDialog> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  CampusModel? _campus;

  @override
  void initState() {
    super.initState();
    _campus = widget.campuses.isNotEmpty ? widget.campuses.first : null;
  }

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    if (_campus == null) return;
    Navigator.of(context).pop(
      _PromotionRequest(
        email: _emailController.text.trim().toLowerCase(),
        campus: _campus!,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Tambah / Ubah Admin'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Email pengguna',
                  hintText: 'email@bsi.ac.id',
                ),
                validator: (value) {
                  final email = (value ?? '').trim();
                  if (email.isEmpty) return 'Email wajib diisi';
                  final regex = RegExp(r'^[\w.+-]+@[\w-]+(\.[\w-]+)+$');
                  if (!regex.hasMatch(email)) return 'Format email tidak valid';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<CampusModel>(
                initialValue: _campus,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Kampus'),
                items: widget.campuses
                    .map(
                      (campus) => DropdownMenuItem(
                        value: campus,
                        child: Text(
                          campus.nama,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (value) => setState(() => _campus = value),
                validator: (value) =>
                    value == null ? 'Pilih kampus' : null,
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

class _CampusPickerDialog extends StatefulWidget {
  const _CampusPickerDialog({required this.campuses, this.initial});

  final List<CampusModel> campuses;
  final CampusModel? initial;

  @override
  State<_CampusPickerDialog> createState() => _CampusPickerDialogState();
}

class _CampusPickerDialogState extends State<_CampusPickerDialog> {
  CampusModel? _campus;

  @override
  void initState() {
    super.initState();
    _campus = widget.initial ??
        (widget.campuses.isNotEmpty ? widget.campuses.first : null);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Pindah Kampus'),
      content: DropdownButtonFormField<CampusModel>(
        initialValue: _campus,
        isExpanded: true,
        decoration: const InputDecoration(labelText: 'Kampus'),
        items: widget.campuses
            .map(
              (campus) => DropdownMenuItem(
                value: campus,
                child: Text(campus.nama, overflow: TextOverflow.ellipsis),
              ),
            )
            .toList(),
        onChanged: (value) => setState(() => _campus = value),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () {
            if (_campus != null) {
              Navigator.of(context).pop(_campus);
            }
          },
          child: const Text('Pindah'),
        ),
      ],
    );
  }
}
