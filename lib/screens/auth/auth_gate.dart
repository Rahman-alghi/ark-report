import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/enums.dart';
import '../../core/theme.dart';
import '../../providers/auth_provider.dart';
import '../home/app_shell.dart';
import 'expired_screen.dart';
import 'inactive_screen.dart';
import 'login_screen.dart';
import 'splash_screen.dart';
import 'verify_email_screen.dart';

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  static const Duration _splashDuration = Duration(milliseconds: 2600);

  bool _splashElapsed = false;
  Timer? _splashTimer;

  @override
  void initState() {
    super.initState();
    _splashTimer = Timer(_splashDuration, () {
      if (mounted) setState(() => _splashElapsed = true);
    });
  }

  @override
  void dispose() {
    _splashTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    if (auth.initializing || !_splashElapsed) return const SplashScreen();
    if (!auth.isLoggedIn) return const LoginScreen();
    if (auth.needsEmailVerification) return const VerifyEmailScreen();

    final profile = auth.profile;
    if (profile == null) return const _ProfileErrorScreen();
    if (profile.status == AccountStatus.inactive) {
      return const InactiveAccountScreen();
    }
    if (profile.isExpired) return const ExpiredScreen();

    return const AppShell();
  }
}

class _ProfileErrorScreen extends StatelessWidget {
  const _ProfileErrorScreen();

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpace.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 72,
                  height: 72,
                  decoration: const BoxDecoration(
                    color: AppColors.errorContainer,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.person_off_outlined,
                    size: 32,
                    color: AppColors.error,
                  ),
                ),
                const SizedBox(height: AppSpace.md),
                Text(
                  'Profil tidak ditemukan',
                  style: theme.textTheme.headlineSmall,
                ),
                const SizedBox(height: AppSpace.sm),
                Text(
                  'Data profil akunmu belum tersedia di server. Coba muat ulang, '
                  'atau hubungi admin.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpace.lg),
                FilledButton.icon(
                  onPressed: () => auth.reloadProfile(),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Muat ulang'),
                ),
                TextButton(
                  onPressed: () => auth.logout(),
                  child: const Text('Keluar'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
