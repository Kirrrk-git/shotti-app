import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shotti_app/app/theme/app_colors.dart';

double _contrastRatio(Color a, Color b) {
  final double l1 = a.computeLuminance();
  final double l2 = b.computeLuminance();
  final double hi = math.max(l1, l2);
  final double lo = math.min(l1, l2);
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  group('AppColors coral-clay tokens', () {
    test('define exact coral-clay Color hex values', () {
      expect(AppColors.clayBlushBg, const Color(0xFFFFE0F1));
      expect(AppColors.claySpecular, const Color(0xFFFFEEF7));
      expect(AppColors.clayHighlight, const Color(0xFFFA3C86));
      expect(AppColors.clayBody, const Color(0xFFF82F7C));
      expect(AppColors.clayShadow, const Color(0xFFF42775));
      expect(AppColors.clayLip, const Color(0xFFE11162));
      expect(AppColors.clayBerryInk, const Color(0xFF700934));
      expect(AppColors.clayWarmShadow, const Color(0x1E700934));
    });

    test('maintain >=4.5:1 WCAG AA contrast on small text pairings', () {
      expect(
        _contrastRatio(Colors.white, AppColors.clayLip),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrastRatio(Colors.white, AppColors.primary),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrastRatio(Colors.white, AppColors.primaryPressed),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrastRatio(AppColors.primary, AppColors.background),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrastRatio(AppColors.clayBerryInk, AppColors.clayBlushBg),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrastRatio(AppColors.textPrimary, AppColors.background),
        greaterThanOrEqualTo(4.5),
      );
    });
  });
}
