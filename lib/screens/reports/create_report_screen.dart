import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../core/enums.dart';
import '../../core/theme.dart';
import '../../models/building_model.dart';
import '../../models/report_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/firestore_service.dart';

class CreateReportScreen extends StatefulWidget {
  const CreateReportScreen({super.key});

  @override
  State<CreateReportScreen> createState() => _CreateReportScreenState();
}

class _CreateReportScreenState extends State<CreateReportScreen> {
  static const List<_CategoryOption> _categories = [
    _CategoryOption('Gedung & Ruang', Icons.apartment_rounded, ReportCategory.furniture),
    _CategoryOption('Listrik & AC', Icons.ac_unit_rounded, ReportCategory.ac),
    _CategoryOption('Sanitasi', Icons.water_drop_outlined, ReportCategory.kebersihan),
    _CategoryOption('Wi-Fi', Icons.wifi_rounded, ReportCategory.it),
    _CategoryOption('Lainnya', Icons.more_horiz_rounded, ReportCategory.lainnya),
  ];

  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _roomController = TextEditingController();
  final _detailController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _service = FirestoreService();
  final _picker = ImagePicker();

  ReportCategory _category = ReportCategory.ac;
  UrgencyLevel _urgency = UrgencyLevel.sedang;
  BuildingModel? _building;
  XFile? _photo;
  Uint8List? _photoBytes;
  String? _photoName;
  bool _submitting = false;
  late Future<List<BuildingModel>> _buildingsFuture;
  late final String _campusId;

  @override
  void initState() {
    super.initState();
    _campusId = context.read<AuthProvider>().profile!.campusId;
    _buildingsFuture = _service.getBuildings(_campusId);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _roomController.dispose();
    _detailController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _reloadBuildings() {
    setState(() {
      _building = null;
      _buildingsFuture = _service.getBuildings(_campusId);
    });
  }

  Future<void> _pickPhoto(ImageSource source) async {
    try {
      final file = await _picker.pickImage(
        source: source,
        imageQuality: 70,
        maxWidth: 1600,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(() {
        _photo = file;
        _photoBytes = bytes;
        _photoName = file.name;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengambil foto: $e')),
      );
    }
  }

  void _clearPhoto() {
    setState(() {
      _photo = null;
      _photoBytes = null;
      _photoName = null;
    });
  }

  void _detectLocation() {
    if (_building == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih gedung terlebih dahulu')),
      );
      return;
    }
    final detected = _detailController.text.trim().isEmpty
        ? _building!.nama
        : '${_building!.nama} • ${_detailController.text.trim()}';
    setState(() => _roomController.text = detected);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Lokasi kampus terdeteksi otomatis')),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_building == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih gedung terlebih dahulu')),
      );
      return;
    }
    if (_photo == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Foto kerusakan wajib diunggah')),
      );
      return;
    }
    FocusScope.of(context).unfocus();

    final profile = context.read<AuthProvider>().profile!;
    final now = DateTime.now();
    final title = _titleController.text.trim();
    final detail = _detailController.text.trim();
    final description = _descriptionController.text.trim();
    final location = detail.isEmpty ? _building!.nama : detail;

    final report = ReportModel(
      id: '',
      reporterId: profile.uid,
      reporterName: profile.nama,
      campusId: profile.campusId,
      campusName: profile.campusName,
      buildingId: _building!.id,
      buildingName: _building!.nama,
      roomLocation: location,
      category: _category,
      urgency: _urgency,
      description: title + (description.isEmpty ? '' : '\n$description'),
      status: ReportStatus.baru,
      createdAt: now,
      updatedAt: now,
    );

    setState(() => _submitting = true);
    try {
      await _service.createReport(report: report, photo: _photo);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Laporan berhasil dikirim')),
      );
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengirim laporan: $e')),
      );
      setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Buat Laporan Foto')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            children: [
              _buildPageHeader(theme),
              const SizedBox(height: AppSpace.lg),
              _buildPhotoCard(theme),
              const SizedBox(height: AppSpace.md),
              _buildFieldCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _fieldLabel('Judul Laporan', required: true),
                    const SizedBox(height: AppSpace.sm),
                    TextFormField(
                      controller: _titleController,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        hintText: 'Contoh: AC Bocor di Ruang R.302',
                      ),
                      validator: (value) =>
                          (value == null || value.trim().isEmpty)
                              ? 'Judul laporan wajib diisi'
                              : null,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpace.md),
              _buildCategoryCard(theme),
              const SizedBox(height: AppSpace.md),
              _buildLocationCard(theme),
              const SizedBox(height: AppSpace.md),
              _buildUrgencyCard(theme),
              const SizedBox(height: AppSpace.md),
              _buildFieldCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _fieldLabel('Deskripsi Tambahan'),
                    const SizedBox(height: AppSpace.sm),
                    TextFormField(
                      controller: _descriptionController,
                      textCapitalization: TextCapitalization.sentences,
                      minLines: 3,
                      maxLines: 5,
                      maxLength: 500,
                      decoration: const InputDecoration(
                        hintText: 'Jelaskan kondisi kerusakan secara singkat...',
                        alignLabelWithHint: true,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpace.md),
              SizedBox(
                height: 56,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primaryContainer,
                    foregroundColor: AppColors.onPrimary,
                    elevation: 3,
                    shadowColor: const Color(0x3300236F),
                  ),
                  onPressed: _submitting ? null : _submit,
                  icon: _submitting
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: AppColors.onPrimary,
                          ),
                        )
                      : const Icon(Icons.send_rounded, size: 22),
                  label: Text(_submitting ? 'Mengirim...' : 'Kirim Laporan'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPageHeader(ThemeData theme) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Buat Laporan Foto',
                style: theme.textTheme.headlineMedium,
              ),
              const SizedBox(height: AppSpace.xs),
              Text(
                'Dokumentasikan kerusakan fasilitas kampus dengan jelas',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpace.sm),
        Container(
          width: 40,
          height: 40,
          decoration: const BoxDecoration(
            color: AppColors.primaryFixed,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.add_a_photo_rounded,
            size: 20,
            color: AppColors.primary,
          ),
        ),
      ],
    );
  }

  Widget _buildFieldCard({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpace.md),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppSpace.radiusLg),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 8,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _fieldLabel(String label, {bool required = false}) {
    return Row(
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.labelLarge,
        ),
        if (required)
          const Padding(
            padding: EdgeInsets.only(left: 2),
            child: Text('*', style: TextStyle(color: AppColors.error)),
          ),
      ],
    );
  }

  Widget _buildPhotoCard(ThemeData theme) {
    return _buildFieldCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppSpace.radiusLg),
            child: SizedBox(
              height: 208,
              child: _photoBytes == null
                  ? _buildEmptyPhoto(theme)
                  : Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.memory(_photoBytes!, fit: BoxFit.cover),
                        const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.bottomCenter,
                              end: Alignment.topCenter,
                              colors: [
                                Color(0xB3191C1E),
                                Color(0x00191C1E),
                                Color(0x33191C1E),
                              ],
                            ),
                          ),
                        ),
                        Positioned(
                          top: AppSpace.sm,
                          left: AppSpace.sm,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpace.sm,
                              vertical: AppSpace.xs,
                            ),
                            decoration: BoxDecoration(
                              color:
                                  AppColors.surfaceContainerLowest.withValues(
                                alpha: 0.9,
                              ),
                              borderRadius:
                                  BorderRadius.circular(AppSpace.radiusFull),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.check_circle_rounded,
                                  size: 14,
                                  color: AppColors.primary,
                                ),
                                const SizedBox(width: AppSpace.xs),
                                Text(
                                  'Foto siap dilampirkan',
                                  style: theme.textTheme.labelSmall,
                                ),
                              ],
                            ),
                          ),
                        ),
                        Positioned(
                          top: AppSpace.sm,
                          right: AppSpace.sm,
                          child: Material(
                            color: AppColors.errorContainer,
                            shape: const CircleBorder(),
                            child: IconButton(
                              tooltip: 'Hapus foto',
                              icon: const Icon(
                                Icons.delete_outline_rounded,
                                size: 18,
                                color: AppColors.onErrorContainer,
                              ),
                              onPressed: _clearPhoto,
                            ),
                          ),
                        ),
                        Positioned(
                          left: AppSpace.sm,
                          right: AppSpace.sm,
                          bottom: AppSpace.sm,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  '${_photoName ?? 'foto_laporan.jpg'} • 1.8 MB',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: AppColors.surfaceContainerLowest,
                                  ),
                                ),
                              ),
                              const SizedBox(width: AppSpace.sm),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpace.sm,
                                  vertical: AppSpace.xs,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceContainerLowest
                                      .withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(
                                    AppSpace.radiusFull,
                                  ),
                                ),
                                child: Text(
                                  '4:3',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: AppColors.surfaceContainerLowest,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: AppSpace.md),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.secondaryContainer,
                      foregroundColor: AppColors.onSecondaryFixedVariant,
                      elevation: 1,
                    ),
                    onPressed: () => _pickPhoto(ImageSource.camera),
                    icon: const Icon(Icons.photo_camera_rounded, size: 20),
                    label: const Text('Ambil Foto'),
                  ),
                ),
              ),
              const SizedBox(width: AppSpace.sm),
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.surfaceContainer,
                      foregroundColor: AppColors.primary,
                      elevation: 0,
                    ),
                    onPressed: () => _pickPhoto(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library_outlined, size: 20),
                    label: const Text('Pilih dari Galeri'),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyPhoto(ThemeData theme) {
    return Container(
      width: double.infinity,
      color: AppColors.surfaceContainerLow,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: const BoxDecoration(
              color: AppColors.primaryFixed,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.photo_camera_rounded,
              size: 28,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: AppSpace.md),
          Text(
            'Belum ada foto kerusakan',
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpace.xs),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg),
            child: Text(
              'Ambil foto langsung atau unggah dari galeri perangkat Anda',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryCard(ThemeData theme) {
    return _buildFieldCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _fieldLabel('Kategori Kerusakan'),
          const SizedBox(height: AppSpace.md),
          Wrap(
            spacing: AppSpace.sm,
            runSpacing: AppSpace.sm,
            children: _categories.map((option) {
              final selected = _category == option.category;
              return FilterChip(
                label: Text(option.label),
                selected: selected,
                showCheckmark: false,
                avatar: Icon(option.icon, size: 16),
                onSelected: (_) {
                  setState(() => _category = option.category);
                },
                backgroundColor: AppColors.surfaceContainerLow,
                selectedColor: AppColors.primary,
                side: BorderSide.none,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppSpace.radiusFull),
                ),
                labelStyle: theme.textTheme.labelMedium?.copyWith(
                  color: selected
                      ? AppColors.onPrimary
                      : AppColors.onSurfaceVariant,
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildLocationCard(ThemeData theme) {
    return _buildFieldCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _fieldLabel('Lokasi / Gedung'),
              TextButton.icon(
                onPressed: _detectLocation,
                style: TextButton.styleFrom(
                  backgroundColor: AppColors.primaryFixed,
                  foregroundColor: AppColors.primary,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpace.sm,
                    vertical: AppSpace.xs,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                icon: const Icon(Icons.my_location_rounded, size: 14),
                label: Text(
                  'Deteksi Lokasi',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.sm),
          _buildBuildingField(),
          const SizedBox(height: AppSpace.sm),
          TextFormField(
            controller: _detailController,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              hintText: 'Detail ruangan (opsional), misal: Ruang R.302',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUrgencyCard(ThemeData theme) {
    final options = [
      _UrgencyOption('Rendah', UrgencyLevel.rendah),
      _UrgencyOption('Sedang', UrgencyLevel.sedang),
      _UrgencyOption('Tinggi/Darurat', UrgencyLevel.darurat),
    ];

    return _buildFieldCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _fieldLabel('Tingkat Urgensi'),
          const SizedBox(height: AppSpace.sm),
          Container(
            padding: const EdgeInsets.all(AppSpace.xs),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(AppSpace.radiusLg),
            ),
            child: Row(
              children: options.map((option) {
                final selected = _urgency == option.urgency;
                final background = selected
                    ? option.urgency == UrgencyLevel.darurat
                        ? AppColors.errorContainer
                        : option.urgency == UrgencyLevel.sedang
                            ? AppColors.secondaryContainer
                            : AppColors.primaryFixed
                    : Colors.transparent;
                final foreground = selected
                    ? option.urgency == UrgencyLevel.darurat
                        ? AppColors.onErrorContainer
                        : option.urgency == UrgencyLevel.sedang
                            ? AppColors.onSecondaryFixedVariant
                            : AppColors.primary
                    : AppColors.onSurfaceVariant;

                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: SizedBox(
                      height: 40,
                      child: TextButton(
                        onPressed: () =>
                            setState(() => _urgency = option.urgency),
                        style: TextButton.styleFrom(
                          backgroundColor: background,
                          foregroundColor: foreground,
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(AppSpace.radiusMd),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpace.xs,
                          ),
                        ),
                        child: FittedBox(
                          child: Text(
                            option.label,
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: foreground,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBuildingField() {
    return FutureBuilder<List<BuildingModel>>(
      future: _buildingsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const InputDecorator(
            decoration: InputDecoration(
              hintText: 'Memuat gedung...',
              prefixIcon: Icon(Icons.location_on_outlined),
            ),
            child: Text('Memuat gedung...'),
          );
        }
        if (snapshot.hasError) {
          return Row(
            children: [
              Expanded(
                child: Text(
                  'Gagal memuat gedung: ${snapshot.error}',
                  style: const TextStyle(color: AppColors.error),
                ),
              ),
              TextButton(
                onPressed: _reloadBuildings,
                child: const Text('Muat ulang'),
              ),
            ],
          );
        }
        final buildings = snapshot.data ?? const <BuildingModel>[];
        if (buildings.isEmpty) {
          return Row(
            children: [
              const Expanded(
                child: Text('Belum ada gedung di kampus ini. Hubungi admin kampus.'),
              ),
              TextButton(
                onPressed: _reloadBuildings,
                child: const Text('Muat ulang'),
              ),
            ],
          );
        }
        return DropdownButtonFormField<BuildingModel>(
          initialValue: _building,
          isExpanded: true,
          decoration: const InputDecoration(
            hintText: 'Contoh: Gedung Teknik Lt. 3',
            prefixIcon: Icon(Icons.location_on_outlined),
          ),
          items: buildings
              .map(
                (building) => DropdownMenuItem(
                  value: building,
                  child: Text(
                    building.nama,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              )
              .toList(),
          onChanged: (value) => setState(() => _building = value),
          validator: (value) => value == null ? 'Pilih gedung' : null,
        );
      },
    );
  }
}

class _CategoryOption {
  const _CategoryOption(this.label, this.icon, this.category);

  final String label;
  final IconData icon;
  final ReportCategory category;
}

class _UrgencyOption {
  const _UrgencyOption(this.label, this.urgency);

  final String label;
  final UrgencyLevel urgency;
}
