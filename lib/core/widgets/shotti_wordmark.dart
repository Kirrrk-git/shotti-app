import 'package:flutter/material.dart';

/// Seamless Shotti brand wordmark uniting the background-free `S`-camera emblem
/// (`assets/brand/shotti_s_mark.png`) directly with playful rounded `Fredoka`
/// `"hotti"` typography in matching brand pink gradient.
class ShottiWordmark extends StatelessWidget {
  const ShottiWordmark({super.key, this.height = 30.0, this.textColor});

  final double height;
  final Color? textColor;

  static const LinearGradient _brandPinkGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFA428B), Color(0xFFF62B7A), Color(0xFFE01064)],
  );

  @override
  Widget build(BuildContext context) {
    final Widget wordText = Text(
      'hotti',
      maxLines: 1,
      softWrap: false,
      style: TextStyle(
        fontFamily: 'Fredoka',
        fontSize: height * 1.0,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.6,
        height: 1.0,
        color: textColor ?? Colors.white,
      ),
    );

    return Semantics(
      label: 'Shotti',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Image.asset(
            'assets/brand/shotti_s_mark.png',
            height: height * 1.12,
            fit: BoxFit.contain,
            filterQuality: FilterQuality.high,
          ),
          Transform.translate(
            offset: Offset(-height * 0.11, height * 0.02),
            child: textColor != null
                ? wordText
                : ShaderMask(
                    blendMode: BlendMode.srcIn,
                    shaderCallback: (bounds) =>
                        _brandPinkGradient.createShader(bounds),
                    child: wordText,
                  ),
          ),
        ],
      ),
    );
  }
}
