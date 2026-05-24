import 'package:flutter/material.dart';

class AppTheme {
  static const _seed = Color(0xff1f6feb);
  static const _success = Color(0xff2aa876);
  static const _warning = Color(0xffe0a324);

  static ThemeData get light {
    final scheme =
        ColorScheme.fromSeed(seedColor: _seed, brightness: Brightness.light);
    return _base(scheme).copyWith(
      scaffoldBackgroundColor: const Color(0xfff7f9fc),
      cardColor: Colors.white,
    );
  }

  static ThemeData get dark {
    final scheme =
        ColorScheme.fromSeed(seedColor: _seed, brightness: Brightness.dark);
    return _base(scheme).copyWith(
      scaffoldBackgroundColor: const Color(0xff0d1117),
      cardColor: const Color(0xff161b22),
    );
  }

  static ThemeData _base(ColorScheme scheme) {
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      visualDensity: VisualDensity.standard,
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        margin: EdgeInsets.zero,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          minimumSize: const Size(48, 46),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          minimumSize: const Size(48, 46),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
        filled: true,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
      extensions: const [
        MetricColors(success: _success, warning: _warning),
      ],
    );
  }
}

class MetricColors extends ThemeExtension<MetricColors> {
  const MetricColors({required this.success, required this.warning});

  final Color success;
  final Color warning;

  @override
  MetricColors copyWith({Color? success, Color? warning}) {
    return MetricColors(
        success: success ?? this.success, warning: warning ?? this.warning);
  }

  @override
  MetricColors lerp(ThemeExtension<MetricColors>? other, double t) {
    if (other is! MetricColors) return this;
    return MetricColors(
      success: Color.lerp(success, other.success, t) ?? success,
      warning: Color.lerp(warning, other.warning, t) ?? warning,
    );
  }
}
