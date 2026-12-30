import 'package:flutter_test/flutter_test.dart';

import 'package:ark_report/core/utils/formatters.dart';
import 'package:ark_report/core/utils/validators.dart';

void main() {
  group('Validators.emailMatchesDomains', () {
    test('cocok dengan domain yang sama', () {
      expect(
        Validators.emailMatchesDomains('budi@ui.ac.id', ['ui.ac.id']),
        isTrue,
      );
    });

    test('cocok dengan subdomain', () {
      expect(
        Validators.emailMatchesDomains('budi@student.ui.ac.id', ['ui.ac.id']),
        isTrue,
      );
    });

    test('menolak domain lain', () {
      expect(
        Validators.emailMatchesDomains('budi@gmail.com', ['ui.ac.id']),
        isFalse,
      );
    });
  });

  group('Formatters.addMonths', () {
    test('menambah 6 bulan dengan benar', () {
      final result = Formatters.addMonths(DateTime(2026, 1, 15), 6);
      expect(result, DateTime(2026, 7, 15));
    });

    test('menangani akhir bulan', () {
      final result = Formatters.addMonths(DateTime(2026, 8, 31), 6);
      expect(result, DateTime(2027, 2, 28));
    });
  });
}
