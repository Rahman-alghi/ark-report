import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../../core/theme.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  static const String _logoUrl =
      'https://lh3.googleusercontent.com/aida-public/AB6AXuBChbJOgdT2pY42JufMLREbaazHvOwfYJ7wyYCYKR7M3fXOuZl4KYSeY2K6RM3YO5dXb4u51KTWWYxN9xkaXRpoHr91sd5NLcAnwOkhgaX9fMVGDSARtGpnit27Pqk0tRaoW-GPe-6oTVkaPLvgzIHSlKZfscV51vxNbVFtgZjAW6I77H6GTxPf3cJliqu01fJ2nuGyp6uWvGMKFPedTBu_Dh_7JQur9-dMqXi1jUFo';

  late final AnimationController _entry;
  late final AnimationController _pulse;
  late final AnimationController _dots;
  late final AnimationController _progress;
  late final AnimationController _float1;
  late final AnimationController _float2;
  late final AnimationController _float3;

  @override
  void initState() {
    super.initState();
    _entry = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..forward();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat();
    _dots = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat();
    _progress = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat();
    _float1 = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3250),
    )..repeat(reverse: true);
    _float2 = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3900),
    )..repeat(reverse: true);
    _float3 = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3500),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _entry.dispose();
    _pulse.dispose();
    _dots.dispose();
    _progress.dispose();
    _float1.dispose();
    _float2.dispose();
    _float3.dispose();
    super.dispose();
  }

  double _reveal(double begin, double end) {
    final t = ((_entry.value - begin) / (end - begin)).clamp(0.0, 1.0);
    return Curves.easeOutCubic.transform(t);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: AnimatedBuilder(
        animation: Listenable.merge([
          _entry,
          _pulse,
          _dots,
          _progress,
          _float1,
          _float2,
          _float3,
        ]),
        builder: (context, _) {
          final screenHeight = MediaQuery.sizeOf(context).height;

          final float1 = _float1.value;
          final float2 = _float2.value;
          final float3 = _float3.value;

          final navyT = _pulse.value;
          final amberT = (_pulse.value + 700 / 2200) % 1.0;

          final logoP = _reveal(0, 0.625);
          final titleP = _reveal(0.183, 0.683);
          final subtitleP = _reveal(0.317, 0.817);
          final footerP = _reveal(0.433, 0.933);

          return Stack(
            children: [
              const Positioned.fill(child: _SplashBackground()),
              Positioned(
                top: -64,
                right: -64,
                child: Transform.translate(
                  offset: Offset(-10 * float1, 18 * float1),
                  child: _BlurCircle(
                    size: 256,
                    color: AppColors.primaryFixed.withValues(alpha: 0.4),
                    blur: 4,
                  ),
                ),
              ),
              Positioned(
                left: -80,
                top: screenHeight / 3 - 96,
                child: Transform.translate(
                  offset: Offset(12 * float2, -16 * float2),
                  child: _BlurCircle(
                    size: 192,
                    color: AppColors.secondaryFixed.withValues(alpha: 0.35),
                    blur: 4,
                  ),
                ),
              ),
              Positioned(
                bottom: -48,
                right: 32,
                child: Transform.translate(
                  offset: Offset(10 * float3, 14 * float3),
                  child: _BlurCircle(
                    size: 224,
                    color: AppColors.primaryContainer.withValues(alpha: 0.1),
                    blur: 12,
                  ),
                ),
              ),
              Positioned.fill(
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 32,
                      vertical: 32,
                    ),
                    child: Column(
                      children: [
                        const SizedBox(height: 16),
                        Expanded(
                          child: Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 320),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  SizedBox(
                                    width: 160,
                                    height: 160,
                                    child: Stack(
                                      alignment: Alignment.center,
                                      children: [
                                        _PulseRing(
                                          size: 160,
                                          color: AppColors.primaryContainer
                                              .withValues(alpha: 0.15),
                                          scale: 0.92 + 0.3 * navyT,
                                          opacity: 0.6 * (1 - navyT),
                                        ),
                                        _PulseRing(
                                          size: 144,
                                          color: AppColors.secondaryContainer
                                              .withValues(alpha: 0.2),
                                          scale: 0.92 + 0.26 * amberT,
                                          opacity: 0.55 * (1 - amberT),
                                        ),
                                        Transform.scale(
                                          scale: 0.82 + 0.18 * logoP,
                                          child: Opacity(
                                            opacity: logoP,
                                            child: Container(
                                              width: 128,
                                              height: 128,
                                              padding: const EdgeInsets.all(16),
                                              decoration: BoxDecoration(
                                                color: AppColors
                                                    .surfaceContainerLowest,
                                                borderRadius:
                                                    BorderRadius.circular(24),
                                                boxShadow: [
                                                  BoxShadow(
                                                    color: Colors.black
                                                        .withValues(alpha: 0.1),
                                                    blurRadius: 25,
                                                    offset: const Offset(0, 20),
                                                  ),
                                                  BoxShadow(
                                                    color: Colors.black
                                                        .withValues(alpha: 0.1),
                                                    blurRadius: 10,
                                                    offset: const Offset(0, 8),
                                                  ),
                                                ],
                                              ),
                                              child: ClipRRect(
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                                child: Image.network(
                                                  _logoUrl,
                                                  fit: BoxFit.contain,
                                                  filterQuality:
                                                      FilterQuality.high,
                                                  errorBuilder:
                                                      (context, error, stack) =>
                                                          const Icon(
                                                    Icons
                                                        .account_balance_rounded,
                                                    size: 56,
                                                    color: AppColors.primary,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 24),
                                  Transform.translate(
                                    offset: Offset(0, 14 * (1 - titleP)),
                                    child: Opacity(
                                      opacity: titleP,
                                      child: Text(
                                        'Ark Report',
                                        textAlign: TextAlign.center,
                                        style: theme.textTheme.headlineLarge
                                            ?.copyWith(
                                          color: AppColors.primaryContainer,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Transform.translate(
                                    offset: Offset(0, 14 * (1 - subtitleP)),
                                    child: Opacity(
                                      opacity: subtitleP,
                                      child: Text(
                                        'Sistem Pelaporan Fasilitas Kampus',
                                        textAlign: TextAlign.center,
                                        style: theme.textTheme.bodyMedium
                                            ?.copyWith(
                                          color: AppColors.onSurfaceVariant,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 320),
                          child: Transform.translate(
                            offset: Offset(0, 10 * (1 - footerP)),
                            child: Opacity(
                              opacity: footerP,
                              child: Column(
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: List.generate(3, (index) {
                                      final t = (_dots.value + index * 0.16) %
                                          1.0;
                                      final wave = math.sin(math.pi * t);
                                      final colors = [
                                        AppColors.primaryContainer,
                                        AppColors.secondaryContainer,
                                        AppColors.primaryContainer,
                                      ];
                                      return Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 4,
                                        ),
                                        child: Transform.translate(
                                          offset: Offset(0, -6 * wave),
                                          child: Opacity(
                                            opacity: 0.5 + 0.5 * wave,
                                            child: Container(
                                              width: 10,
                                              height: 10,
                                              decoration: BoxDecoration(
                                                color: colors[index],
                                                shape: BoxShape.circle,
                                              ),
                                            ),
                                          ),
                                        ),
                                      );
                                    }),
                                  ),
                                  const SizedBox(height: 8),
                                  SizedBox(
                                    width: 160,
                                    height: 4,
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(999),
                                      child: Stack(
                                        children: [
                                          const Positioned.fill(
                                            child: ColoredBox(
                                              color: AppColors
                                                  .surfaceContainerHigh,
                                            ),
                                          ),
                                          Positioned(
                                            left: -80 +
                                                240 *
                                                    Curves.easeInOut.transform(
                                                      _progress.value,
                                                    ),
                                            top: 0,
                                            bottom: 0,
                                            width: 80,
                                            child: const DecoratedBox(
                                              decoration: BoxDecoration(
                                                gradient: LinearGradient(
                                                  colors: [
                                                    AppColors.primaryContainer,
                                                    AppColors
                                                        .secondaryContainer,
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Memuat layanan kampus...',
                                    style: theme.textTheme.labelMedium?.copyWith(
                                      color: AppColors.onSurfaceVariant,
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    'Versi 2.4.0 • Unit Sarpras Kampus',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: AppColors.outline,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SplashBackground extends StatelessWidget {
  const _SplashBackground();

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppColors.surfaceContainerLowest,
            AppColors.surface,
            Color(0x66DCE1FF),
          ],
        ),
      ),
    );
  }
}

class _BlurCircle extends StatelessWidget {
  const _BlurCircle({
    required this.size,
    required this.color,
    required this.blur,
  });

  final double size;
  final Color color;
  final double blur;

  @override
  Widget build(BuildContext context) {
    return ImageFiltered(
      imageFilter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
    );
  }
}

class _PulseRing extends StatelessWidget {
  const _PulseRing({
    required this.size,
    required this.color,
    required this.scale,
    required this.opacity,
  });

  final double size;
  final Color color;
  final double scale;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return Transform.scale(
      scale: scale,
      child: Opacity(
        opacity: opacity.clamp(0.0, 1.0),
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
      ),
    );
  }
}
