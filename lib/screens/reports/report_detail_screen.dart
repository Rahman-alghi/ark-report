import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/enums.dart';
import '../../core/utils/formatters.dart';
import '../../models/comment_model.dart';
import '../../models/report_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/firestore_service.dart';
import '../../widgets/status_chip.dart';

class ReportDetailScreen extends StatefulWidget {
  const ReportDetailScreen({super.key, required this.reportId});

  final String reportId;

  @override
  State<ReportDetailScreen> createState() => _ReportDetailScreenState();
}

class _ReportDetailScreenState extends State<ReportDetailScreen> {
  final _service = FirestoreService();
  final _commentController = TextEditingController();

  ReportModel? _report;
  List<CommentModel> _comments = const [];
  bool _loading = true;
  Object? _error;
  bool _sendingComment = false;
  bool _updatingStatus = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final report = await _service.getReport(widget.reportId);
      if (report == null) {
        throw Exception('Laporan tidak ditemukan');
      }
      final comments = await _service.getComments(widget.reportId);
      if (!mounted) return;
      setState(() {
        _report = report;
        _comments = comments;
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

  bool get _canManage {
    final profile = context.read<AuthProvider>().profile;
    final report = _report;
    if (profile == null || report == null) return false;
    if (profile.isSuperAdmin) return true;
    return profile.role == UserRole.admin &&
        profile.campusId == report.campusId;
  }

  Future<void> _changeStatus(ReportStatus status) async {
    final report = _report!;
    final controller = TextEditingController(text: report.adminNote);
    final note = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Ubah status ke "${status.label}"'),
        content: TextField(
          controller: controller,
          maxLines: 3,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            labelText: status == ReportStatus.ditolak
                ? 'Alasan penolakan (wajib)'
                : 'Catatan untuk pelapor (opsional)',
            alignLabelWithHint: true,
          ),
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

    if (note == null) return;
    if (status == ReportStatus.ditolak && note.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Alasan penolakan wajib diisi')),
      );
      return;
    }

    if (!mounted) return;
    final profile = context.read<AuthProvider>().profile!;
    setState(() => _updatingStatus = true);
    try {
      await _service.updateReportStatus(
        reportId: report.id,
        status: status,
        adminNote: note,
        handlerId: profile.uid,
        handlerName: profile.nama,
      );
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Status diubah menjadi ${status.label}')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengubah status: $e')),
      );
    } finally {
      if (mounted) setState(() => _updatingStatus = false);
    }
  }

  Future<void> _sendComment() async {
    final text = _commentController.text.trim();
    if (text.isEmpty) return;
    final profile = context.read<AuthProvider>().profile!;
    setState(() => _sendingComment = true);
    try {
      await _service.addComment(
        reportId: widget.reportId,
        comment: CommentModel(
          id: '',
          authorId: profile.uid,
          authorName: profile.nama,
          authorRole: profile.role,
          message: text,
          createdAt: DateTime.now(),
        ),
      );
      _commentController.clear();
      final comments = await _service.getComments(widget.reportId);
      if (!mounted) return;
      setState(() {
        _comments = comments;
        _sendingComment = false;
      });
      FocusScope.of(context).unfocus();
    } catch (e) {
      if (!mounted) return;
      setState(() => _sendingComment = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengirim komentar: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Detail Laporan')),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_outlined, size: 56),
              const SizedBox(height: 12),
              Text('Gagal memuat detail: $_error', textAlign: TextAlign.center),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: _load,
                icon: const Icon(Icons.refresh),
                label: const Text('Coba lagi'),
              ),
            ],
          ),
        ),
      );
    }

    final report = _report!;
    final theme = Theme.of(context);

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (report.photoUrl.isNotEmpty)
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: CachedNetworkImage(
                imageUrl: report.photoUrl,
                height: 220,
                width: double.infinity,
                fit: BoxFit.cover,
                placeholder: (context, url) => Container(
                  height: 220,
                  color: theme.colorScheme.surfaceContainerHighest,
                  child: const Center(child: CircularProgressIndicator()),
                ),
                errorWidget: (context, url, error) => Container(
                  height: 220,
                  color: theme.colorScheme.surfaceContainerHighest,
                  child: const Center(
                    child: Icon(Icons.broken_image_outlined, size: 48),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 16),
          Row(
            children: [
              StatusChip(status: report.status),
              const SizedBox(width: 8),
              UrgencyBadge(urgency: report.urgency),
            ],
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                children: [
                  _InfoRow(
                    icon: Icons.apartment_outlined,
                    label: 'Gedung',
                    value: report.buildingName,
                  ),
                  _InfoRow(
                    icon: Icons.place_outlined,
                    label: 'Ruangan',
                    value: report.roomLocation,
                  ),
                  _InfoRow(
                    icon: Icons.category_outlined,
                    label: 'Kategori',
                    value: report.category.label,
                  ),
                  _InfoRow(
                    icon: Icons.school_outlined,
                    label: 'Kampus',
                    value: report.campusName,
                  ),
                  _InfoRow(
                    icon: Icons.person_outline,
                    label: 'Pelapor',
                    value: report.reporterName,
                  ),
                  _InfoRow(
                    icon: Icons.schedule_outlined,
                    label: 'Dilaporkan',
                    value: Formatters.dateTime(report.createdAt),
                  ),
                  _InfoRow(
                    icon: Icons.update_outlined,
                    label: 'Terakhir diubah',
                    value: Formatters.dateTime(report.updatedAt),
                  ),
                  if (report.handlerName.isNotEmpty)
                    _InfoRow(
                      icon: Icons.handyman_outlined,
                      label: 'Ditangani oleh',
                      value: report.handlerName,
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          _SectionCard(
            title: 'Deskripsi',
            child: Text(
              report.description,
              style: theme.textTheme.bodyMedium,
            ),
          ),
          if (report.adminNote.isNotEmpty) ...[
            const SizedBox(height: 16),
            _SectionCard(
              title: 'Catatan admin',
              child: Text(
                report.adminNote,
                style: theme.textTheme.bodyMedium,
              ),
            ),
          ],
          if (_canManage) ...[
            const SizedBox(height: 16),
            _SectionCard(
              title: 'Tindakan admin',
              child: _updatingStatus
                  ? const Center(child: CircularProgressIndicator())
                  : Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        OutlinedButton.icon(
                          onPressed: report.status == ReportStatus.diproses
                              ? null
                              : () => _changeStatus(ReportStatus.diproses),
                          icon: const Icon(Icons.build_outlined),
                          label: const Text('Proses'),
                        ),
                        FilledButton.tonalIcon(
                          onPressed: report.status == ReportStatus.selesai
                              ? null
                              : () => _changeStatus(ReportStatus.selesai),
                          icon: const Icon(Icons.check_circle_outline),
                          label: const Text('Selesai'),
                        ),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: theme.colorScheme.error,
                          ),
                          onPressed: report.status == ReportStatus.ditolak
                              ? null
                              : () => _changeStatus(ReportStatus.ditolak),
                          icon: const Icon(Icons.cancel_outlined),
                          label: const Text('Tolak'),
                        ),
                      ],
                    ),
            ),
          ],
          const SizedBox(height: 24),
          Text(
            'Komentar (${_comments.length})',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          if (_comments.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                'Belum ada komentar.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            )
          else
            for (final comment in _comments) _CommentBubble(comment: comment),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: TextField(
                  controller: _commentController,
                  minLines: 1,
                  maxLines: 4,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    hintText: 'Tulis komentar...',
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                onPressed: _sendingComment ? null : _sendComment,
                icon: _sendingComment
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.send_rounded),
              ),
            ],
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      dense: true,
      visualDensity: VisualDensity.compact,
      leading: Icon(icon, size: 20),
      title: Text(
        label,
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
      subtitle: Text(
        value.isEmpty ? '-' : value,
        style: theme.textTheme.bodyMedium,
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            child,
          ],
        ),
      ),
    );
  }
}

class _CommentBubble extends StatelessWidget {
  const _CommentBubble({required this.comment});

  final CommentModel comment;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isStaff = comment.authorRole != UserRole.user;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isStaff
            ? theme.colorScheme.primaryContainer.withValues(alpha: 0.5)
            : theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  comment.authorName.isEmpty ? 'Pengguna' : comment.authorName,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              if (isStaff)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Text(
                    comment.authorRole.label,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              Text(
                Formatters.dateTime(comment.createdAt),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(comment.message, style: theme.textTheme.bodyMedium),
        ],
      ),
    );
  }
}
