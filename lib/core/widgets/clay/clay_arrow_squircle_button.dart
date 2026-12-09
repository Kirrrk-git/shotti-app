import 'package:flutter/material.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/core/widgets/clay/_clay_pressable_lip.dart';

/// Surface contrast variants for [ClayArrowSquircleButton].
enum ClaySquircleTone { onCoral, onLight }

/// 54x54 rounded-square (r = 18) clay arrow trigger with a depressible 3D lip.
class ClayArrowSquircleButton extends StatelessWidget {
  const ClayArrowSquircleButton({
    super.key,
    required this.onPressed,
    this.tone = ClaySquircleTone.onLight,
    this.semanticLabel = 'Continue',
  });

  final VoidCallback? onPressed;
  final ClaySquircleTone tone;
  final String semanticLabel;

  _SquirclePalette _palette(bool enabled) {
    if (!enabled) {
      return const _SquirclePalette(
        faceColor: AppColors.surfaceSoft,
        lipColor: AppColors.divider,
        borderColor: AppColors.divider,
        iconColor: AppColors.textMuted,
      );
    }

    return switch (tone) {
      ClaySquircleTone.onCoral => const _SquirclePalette(
        faceColor: AppColors.surface,
        lipColor: AppColors.clayLip,
        borderColor: AppColors.clayBlushBg,
        topSheenColor: AppColors.clayBlushBg,
        iconColor: AppColors.clayLip,
      ),
      ClaySquircleTone.onLight => _SquirclePalette(
        faceGradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.clayHighlight, AppColors.clayLip],
        ),
        lipColor: AppColors.primaryPressed,
        borderColor: AppColors.primaryPressed,
        topSheenColor: AppColors.claySpecular.withValues(alpha: 0.45),
        iconColor: Colors.white,
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final bool enabled = onPressed != null;
    final _SquirclePalette colors = _palette(enabled);

    return ClayPressableLip(
      onPressed: onPressed,
      semanticLabel: semanticLabel,
      borderRadius: 18.0,
      lipHeight: 3.5,
      faceColor: colors.faceColor,
      faceGradient: colors.faceGradient,
      lipColor: colors.lipColor,
      borderColor: colors.borderColor,
      topSheenColor: colors.topSheenColor,
      constraints: const BoxConstraints.tightFor(width: 54.0, height: 54.0),
      child: Center(
        child: Icon(
          Icons.arrow_forward_rounded,
          size: 22,
          color: colors.iconColor,
        ),
      ),
    );
  }
}

class _SquirclePalette {
  const _SquirclePalette({
    this.faceColor,
    this.faceGradient,
    required this.lipColor,
    required this.borderColor,
    this.topSheenColor,
    required this.iconColor,
  });

  final Color? faceColor;
  final Gradient? faceGradient;
  final Color lipColor;
  final Color borderColor;
  final Color? topSheenColor;
  final Color iconColor;
}
