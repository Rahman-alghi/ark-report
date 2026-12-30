import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/enums.dart';
import '../../core/theme.dart';
import '../../core/utils/validators.dart';
import '../../models/campus_model.dart';
import '../../providers/auth_provider.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _namaController = TextEditingController();
  final _nimController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _terms = false;
  UserType _userType = UserType.mahasiswa;
  CampusModel? _campus;
  late Future<List<CampusModel>> _campusFuture;

  late final TapGestureRecognizer _termsRecognizer;
  late final TapGestureRecognizer _privacyRecognizer;

  @override
  void initState() {
    super.initState();
    _campusFuture = context.read<AuthProvider>().fetchCampuses();
    _termsRecognizer = TapGestureRecognizer()
      ..onTap = () => _showToast('Halaman Syarat & Ketentuan belum tersedia.');
    _privacyRecognizer = TapGestureRecognizer()
      ..onTap = () => _showToast('Halaman Kebijakan Privasi belum tersedia.');
  }

  @override
  void dispose() {
    _namaController.dispose();
    _nimController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    _termsRecognizer.dispose();
    _privacyRecognizer.dispose();
    super.dispose();
  }

  void _reloadCampuses() {
    setState(() {
      _campusFuture = context.read<AuthProvider>().fetchCampuses();
    });
  }

  void _showToast(String message, {bool success = false}) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              success ? Icons.check_circle : Icons.error,
              size: 20,
              color: success
                  ? AppColors.primaryFixedDim
                  : AppColors.secondaryContainer,
            ),
            const SizedBox(width: AppSpace.sm),
            Expanded(child: Text(message)),
          ],
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_campus == null) {
      _showToast('Pilih kampus terlebih dahulu.');
      return;
    }
    if (!_terms) {
      _showToast('Harap setujui Syarat & Ketentuan terlebih dahulu.');
      return;
    }
    FocusScope.of(context).unfocus();

    final auth = context.read<AuthProvider>();
    final ok = await auth.register(
      nama: _namaController.text,
      nim: _nimController.text,
      email: _emailController.text,
      password: _passwordController.text,
      campus: _campus!,
      userType: _userType,
    );

    if (!mounted) return;
    if (ok) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    } else {
      _showToast(auth.error ?? 'Gagal mendaftar');
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: FutureBuilder<List<CampusModel>>(
          future: _campusFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return _ErrorState(
                message: 'Gagal memuat data kampus.\n${snapshot.error}',
                onRetry: _reloadCampuses,
              );
            }
            final campuses = snapshot.data ?? const <CampusModel>[];
            if (campuses.isEmpty) {
              return _ErrorState(
                message:
                    'Belum ada data kampus di server.\nMinta admin menambahkan data kampus.',
                onRetry: _reloadCampuses,
              );
            }
            return _buildContent(context, auth, campuses);
          },
        ),
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    AuthProvider auth,
    List<CampusModel> campuses,
  ) {
    final theme = Theme.of(context);

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.md,
          vertical: AppSpace.sm,
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildTopBar(),
              const SizedBox(height: AppSpace.md),
              Text(
                'Buat Akun Baru',
                style: theme.textTheme.headlineLarge,
              ),
              const SizedBox(height: AppSpace.xs),
              Text(
                'Daftarkan akun kampus Anda untuk melaporkan kerusakan fasilitas.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: AppColors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppSpace.lg),
              Container(
                padding: const EdgeInsets.all(AppSpace.md),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(AppSpace.md),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x0A000000),
                      blurRadius: 12,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: Form(
                  key: _formKey,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildRoleSelector(theme),
                      const SizedBox(height: AppSpace.md),
                      _labeledField(
                        label: 'Nama Lengkap',
                        field: TextFormField(
                          controller: _namaController,
                          textCapitalization: TextCapitalization.words,
                          decoration: const InputDecoration(
                            hintText: 'Masukkan nama lengkap sesuai KTM/KTP',
                            prefixIcon: Icon(Icons.person_outline),
                          ),
                          validator: (v) =>
                              Validators.requiredField(v, 'Nama'),
                        ),
                      ),
                      const SizedBox(height: AppSpace.md),
                      _labeledField(
                        label: 'NIM / NIP',
                        field: TextFormField(
                          controller: _nimController,
                          keyboardType: TextInputType.text,
                          decoration: InputDecoration(
                            hintText: _userType.idHint,
                            prefixIcon: const Icon(Icons.badge_outlined),
                          ),
                          validator: (v) =>
                              Validators.requiredField(v, 'NIM/NIP'),
                        ),
                      ),
                      const SizedBox(height: AppSpace.md),
                      _labeledField(
                        label: 'Kampus',
                        field: DropdownButtonFormField<CampusModel>(
                          initialValue: _campus,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            hintText: 'Pilih kampus',
                            prefixIcon: Icon(Icons.school_outlined),
                          ),
                          items: campuses
                              .map(
                                (c) => DropdownMenuItem(
                                  value: c,
                                  child: Text(
                                    '${c.nama} — ${c.kota}',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (value) =>
                              setState(() => _campus = value),
                          validator: (value) =>
                              value == null ? 'Pilih kampus' : null,
                        ),
                      ),
                      const SizedBox(height: AppSpace.md),
                      _labeledField(
                        label: 'Email Kampus',
                        field: TextFormField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          autofillHints: const [AutofillHints.email],
                          decoration: const InputDecoration(
                            hintText: 'nama@kampus.ac.id',
                            prefixIcon: Icon(Icons.email_outlined),
                          ),
                          validator: (value) {
                            final base = Validators.email(value);
                            if (base != null) return base;
                            if (_campus != null &&
                                !Validators.emailMatchesDomains(
                                  value!,
                                  _campus!.domains,
                                )) {
                              return 'Email harus berdomain '
                                  '${_campus!.domains.join(', ')}';
                            }
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(height: AppSpace.md),
                      _buildPasswordField(theme),
                      const SizedBox(height: AppSpace.md),
                      _buildConfirmField(),
                      const SizedBox(height: AppSpace.sm),
                      _buildTerms(theme),
                      const SizedBox(height: AppSpace.md),
                      _buildSubmitButton(auth, theme),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpace.lg),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Sudah punya akun?',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                  TextButton(
                    onPressed: auth.busy
                        ? null
                        : () => Navigator.of(context).maybePop(),
                    child: Text(
                      'Masuk di sini',
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: AppColors.primaryContainer,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.lg),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Material(
          color: AppColors.surfaceContainerLowest,
          shape: const CircleBorder(),
          elevation: 1,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () => Navigator.of(context).maybePop(),
            child: const SizedBox(
              width: 40,
              height: 40,
              child: Icon(Icons.arrow_back, size: 20),
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.sm,
            vertical: AppSpace.xs,
          ),
          decoration: BoxDecoration(
            color: AppColors.primaryFixed,
            borderRadius: BorderRadius.circular(AppSpace.radiusFull),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.verified_user,
                size: 16,
                color: AppColors.primary,
              ),
              const SizedBox(width: AppSpace.xs),
              Text(
                'Portal Resmi Kampus',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: AppColors.primary,
                    ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildRoleSelector(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Peran / Status',
          style: theme.textTheme.labelMedium?.copyWith(
            color: AppColors.onSurface,
          ),
        ),
        const SizedBox(height: AppSpace.xs),
        Container(
          padding: const EdgeInsets.all(AppSpace.xs),
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLow,
            borderRadius: BorderRadius.circular(AppSpace.radiusLg),
          ),
          child: Row(
            children: [
              for (final type in UserType.values)
                Expanded(
                  child: _RolePill(
                    label: type.label,
                    selected: _userType == type,
                    onTap: () => setState(() => _userType = type),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _labeledField({required String label, required Widget field}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: AppColors.onSurface,
              ),
        ),
        const SizedBox(height: AppSpace.xs),
        field,
      ],
    );
  }

  Widget _buildPasswordField(ThemeData theme) {
    return _labeledField(
      label: 'Kata Sandi',
      field: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextFormField(
            controller: _passwordController,
            obscureText: _obscurePassword,
            autofillHints: const [AutofillHints.newPassword],
            decoration: InputDecoration(
              hintText: 'Minimal 8 karakter',
              prefixIcon: const Icon(Icons.lock_outline),
              suffixIcon: IconButton(
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
                onPressed: () => setState(
                  () => _obscurePassword = !_obscurePassword,
                ),
              ),
            ),
            validator: Validators.newPassword,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: AppSpace.sm),
          _PasswordStrength(value: _passwordController.text),
        ],
      ),
    );
  }

  Widget _buildConfirmField() {
    return _labeledField(
      label: 'Konfirmasi Kata Sandi',
      field: TextFormField(
        controller: _confirmController,
        obscureText: _obscureConfirm,
        autofillHints: const [AutofillHints.newPassword],
        decoration: InputDecoration(
          hintText: 'Ulangi kata sandi',
          prefixIcon: const Icon(Icons.lock_reset_outlined),
          suffixIcon: IconButton(
            icon: Icon(
              _obscureConfirm
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined,
            ),
            onPressed: () => setState(
              () => _obscureConfirm = !_obscureConfirm,
            ),
          ),
        ),
        validator: (value) =>
            Validators.confirmPassword(value, _passwordController.text),
        onChanged: (_) => setState(() {}),
      ),
    );
  }

  Widget _buildTerms(ThemeData theme) {
    final bodyStyle = theme.textTheme.bodySmall?.copyWith(
      color: AppColors.onSurfaceVariant,
      height: 1.5,
    );
    final linkStyle = theme.textTheme.labelMedium?.copyWith(
      color: AppColors.primaryContainer,
    );

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => setState(() => _terms = !_terms),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 20,
            height: 20,
            margin: const EdgeInsets.only(top: 1),
            decoration: BoxDecoration(
              color: _terms
                  ? AppColors.primaryContainer
                  : AppColors.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(AppSpace.radiusSm),
            ),
            child: _terms
                ? const Icon(
                    Icons.check,
                    size: 16,
                    color: AppColors.onPrimary,
                  )
                : null,
          ),
          const SizedBox(width: AppSpace.sm),
          Expanded(
            child: Text.rich(
              TextSpan(
                style: bodyStyle,
                children: [
                  const TextSpan(text: 'Saya menyetujui '),
                  TextSpan(
                    text: 'Syarat & Ketentuan',
                    style: linkStyle,
                    recognizer: _termsRecognizer,
                  ),
                  const TextSpan(text: ' serta '),
                  TextSpan(
                    text: 'Kebijakan Privasi',
                    style: linkStyle,
                    recognizer: _privacyRecognizer,
                  ),
                  const TextSpan(text: ' Ark Report.'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSubmitButton(AuthProvider auth, ThemeData theme) {
    return FilledButton(
      onPressed: auth.busy ? null : _submit,
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.primaryContainer,
      ),
      child: auth.busy
          ? const SizedBox(
              height: 20,
              width: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.onPrimary,
              ),
            )
          : Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: const [
                Text('Daftar Akun'),
                SizedBox(width: AppSpace.sm),
                Icon(Icons.arrow_forward, size: 20),
              ],
            ),
    );
  }
}

class _RolePill extends StatelessWidget {
  const _RolePill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(
          vertical: AppSpace.sm,
          horizontal: AppSpace.xs,
        ),
        decoration: BoxDecoration(
          color: selected ? AppColors.primaryContainer : Colors.transparent,
          borderRadius: BorderRadius.circular(AppSpace.radiusMd),
          boxShadow: selected
              ? const [
                  BoxShadow(
                    color: Color(0x14000000),
                    blurRadius: 6,
                    offset: Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: selected
                      ? AppColors.onPrimary
                      : AppColors.onSurfaceVariant,
                ),
          ),
        ),
      ),
    );
  }
}

class _PasswordStrength extends StatelessWidget {
  const _PasswordStrength({required this.value});

  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final length = value.length;
    final bar1 = length > 0;
    final bar2 = length >= 6;
    final bar3 = length >= 8 && RegExp(r'[A-Z0-9]').hasMatch(value);

    late final String label;
    late final Color color;
    if (length == 0) {
      label = 'Min. 8 karakter';
      color = AppColors.outline;
    } else if (length < 6) {
      label = 'Lemah';
      color = AppColors.error;
    } else if (length < 8) {
      label = 'Sedang';
      color = AppColors.secondary;
    } else {
      label = 'Kuat';
      color = AppColors.primaryContainer;
    }

    Widget bar(bool active, Color barColor) {
      return Expanded(
        child: SizedBox(
          height: 4,
          child: LayoutBuilder(
            builder: (context, constraints) => ClipRRect(
              borderRadius: BorderRadius.circular(AppSpace.radiusFull),
              child: Container(
                color: AppColors.surfaceContainerHigh,
                alignment: Alignment.centerLeft,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  height: 4,
                  width: active ? constraints.maxWidth : 0,
                  color: barColor,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Row(
      children: [
        bar(bar1, AppColors.error),
        const SizedBox(width: AppSpace.xs),
        bar(bar2, AppColors.secondaryContainer),
        const SizedBox(width: AppSpace.xs),
        bar(bar3, AppColors.primaryContainer),
        const SizedBox(width: AppSpace.xs),
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(color: color),
        ),
      ],
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_outlined, size: 56),
            const SizedBox(height: AppSpace.md),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: AppSpace.md),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Coba lagi'),
            ),
          ],
        ),
      ),
    );
  }
}
