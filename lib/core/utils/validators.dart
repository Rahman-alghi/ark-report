class Validators {
  Validators._();

  static String? requiredField(String? value, [String label = 'Field']) {
    if (value == null || value.trim().isEmpty) {
      return '$label wajib diisi';
    }
    return null;
  }

  static String? email(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Email wajib diisi';
    }
    final regex = RegExp(r'^[\w.+-]+@[\w-]+(\.[\w-]+)+$');
    if (!regex.hasMatch(value.trim())) {
      return 'Format email tidak valid';
    }
    return null;
  }

  static String? password(String? value) {
    if (value == null || value.isEmpty) {
      return 'Password wajib diisi';
    }
    if (value.length < 6) {
      return 'Password minimal 6 karakter';
    }
    return null;
  }

  static String? newPassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Kata sandi wajib diisi';
    }
    if (value.length < 8) {
      return 'Kata sandi minimal 8 karakter';
    }
    return null;
  }

  static String? confirmPassword(String? value, String original) {
    if (value != original) {
      return 'Konfirmasi password tidak sama';
    }
    return null;
  }

  /// Email dianggap cocok bila domain-nya sama atau merupakan subdomain
  /// dari salah satu domain kampus. Contoh: domain "ui.ac.id" cocok untuk
  /// "budi@student.ui.ac.id".
  static bool emailMatchesDomains(String email, List<String> domains) {
    final parts = email.trim().toLowerCase().split('@');
    if (parts.length != 2) return false;
    final emailDomain = parts.last;
    for (final raw in domains) {
      final domain = raw.trim().toLowerCase();
      if (domain.isEmpty) continue;
      if (emailDomain == domain || emailDomain.endsWith('.$domain')) {
        return true;
      }
    }
    return false;
  }
}
