import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shotti_app/app/theme/app_colors.dart';
import 'package:shotti_app/app/theme/app_theme.dart';
import 'package:shotti_app/core/widgets/app_button.dart';
import 'package:shotti_app/core/widgets/app_icon_button.dart';

/// Camera / Viewfinder route entry point for Shotti.
///
/// In Phase 1, this screen establishes the dark immersive viewfinder canvas (#090A0C)
/// and HUD layout specified in docs/DESIGN_SYSTEM.md and docs/PRODUCT_SPEC.md.
/// The live camera controller and ghost overlay will be wired in Phase 2.
class CapturePlaceholderScreen extends StatelessWidget {
  const CapturePlaceholderScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cameraBackground,
      body: SafeArea(
        child: Column(
          children: [
            // Top HUD row
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTheme.space16,
                vertical: AppTheme.space8,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  AppIconButton(
                    icon: Icons.close_rounded,
                    semanticLabel: 'Close camera and return to previous screen',
                    foregroundColor: Colors.white,
                    backgroundColor: AppColors.cameraSurfaceOverlay,
                    onPressed: () {
                      if (context.canPop()) {
                        context.pop();
                      } else {
                        context.go('/home');
                      }
                    },
                  ),
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppTheme.space12,
                        vertical: AppTheme.space4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.cameraSurfaceOverlay,
                        borderRadius: BorderRadius.circular(
                          AppTheme.radiusFull,
                        ),
                      ),
                      child: const Text(
                        'Phase 2: Viewfinder',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  AppIconButton(
                    icon: Icons.info_outline_rounded,
                    semanticLabel: 'Viewfinder information',
                    foregroundColor: Colors.white,
                    backgroundColor: AppColors.cameraSurfaceOverlay,
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Phase 2 will integrate the live camera preview, reference overlay, and opacity controls.',
                          ),
                          duration: Duration(seconds: 3),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),

            // Center Viewfinder Area
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(AppTheme.space16),
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: const Color(0xFF14161B),
                    borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.12),
                    ),
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Viewfinder rule-of-thirds grid placeholder
                      Positioned.fill(
                        child: CustomPaint(painter: _ViewfinderGridPainter()),
                      ),

                      // Phase 2 Explanation Center Card
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 320),
                        child: Container(
                          padding: const EdgeInsets.all(AppTheme.space20),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.75),
                            borderRadius: BorderRadius.circular(
                              AppTheme.radiusMedium,
                            ),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.15),
                            ),
                          ),
                          child: SingleChildScrollView(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    color: AppColors.primary.withValues(
                                      alpha: 0.2,
                                    ),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.camera_alt_outlined,
                                    color: AppColors.primary,
                                    size: 26,
                                  ),
                                ),
                                const SizedBox(height: AppTheme.space12),
                                const Text(
                                  'Camera Viewfinder',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 17,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: AppTheme.space8),
                                Text(
                                  'The dark viewfinder canvas and HUD structure are established. The live camera stream, ghost reference overlay layer, and capture pipeline will be activated in Phase 2.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.75),
                                    fontSize: 13,
                                    height: 1.4,
                                  ),
                                ),
                                const SizedBox(height: AppTheme.space16),
                                AppButton(
                                  label: 'Return to Home',
                                  variant: AppButtonVariant.secondary,
                                  onPressed: () {
                                    if (context.canPop()) {
                                      context.pop();
                                    } else {
                                      context.go('/home');
                                    }
                                  },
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

            // Bottom controls placeholder
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTheme.space24,
                vertical: AppTheme.space20,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  AppIconButton(
                    icon: Icons.photo_library_outlined,
                    semanticLabel:
                        'Select reference image (scheduled for Phase 2)',
                    foregroundColor: Colors.white,
                    backgroundColor: AppColors.cameraSurfaceOverlay,
                    onPressed: null,
                    tooltip: 'Reference import (Phase 2)',
                  ),
                  // Shutter button placeholder
                  Container(
                    width: 72,
                    height: 72,
                    padding: const EdgeInsets.all(AppTheme.space4),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 3.5),
                    ),
                    child: Container(
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  AppIconButton(
                    icon: Icons.flip_camera_ios_outlined,
                    semanticLabel: 'Switch camera (scheduled for Phase 2)',
                    foregroundColor: Colors.white,
                    backgroundColor: AppColors.cameraSurfaceOverlay,
                    onPressed: null,
                    tooltip: 'Switch camera (Phase 2)',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Draws subtle rule-of-thirds grid lines for the camera viewfinder preview.
class _ViewfinderGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.08)
      ..strokeWidth = 1.0;

    final oneThirdWidth = size.width / 3;
    final twoThirdsWidth = size.width * 2 / 3;
    final oneThirdHeight = size.height / 3;
    final twoThirdsHeight = size.height * 2 / 3;

    canvas.drawLine(
      Offset(oneThirdWidth, 0),
      Offset(oneThirdWidth, size.height),
      paint,
    );
    canvas.drawLine(
      Offset(twoThirdsWidth, 0),
      Offset(twoThirdsWidth, size.height),
      paint,
    );
    canvas.drawLine(
      Offset(0, oneThirdHeight),
      Offset(size.width, oneThirdHeight),
      paint,
    );
    canvas.drawLine(
      Offset(0, twoThirdsHeight),
      Offset(size.width, twoThirdsHeight),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
