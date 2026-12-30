import 'package:flutter/material.dart';

import '../core/theme.dart';

class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 32});

  static const String assetUrl =
      'https://lh3.googleusercontent.com/aida-public/AB6AXuC7BII9IgThrNV8n98ZrZuJuqfI4fnG-42VoQNZkwyPRhd7690Jm5uuUR2Z1WDvsiYWQB_kRJop0BQhgF7bzJtgy-TrEmfIOZSp2bnk3yXFLBEBon2urzopxnr22ZcGaN4_m4JTgyDv6-wLSoWUAP9fQL_iOQQ5S3jnYujfKkDLneL60GtnvnrF64wgYTzBkNf8mcYUM8iXLi8xVq4uNCaGtdvujHY21Bp4l8MXl53t';

  final double size;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppSpace.radiusMd),
      child: Image.network(
        assetUrl,
        height: size,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.high,
        errorBuilder: (context, error, stackTrace) => Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(AppSpace.radiusMd),
          ),
          child: Icon(
            Icons.account_balance_rounded,
            size: size * 0.6,
            color: AppColors.onPrimary,
          ),
        ),
      ),
    );
  }
}
