import 'package:flutter/material.dart';

/// Warna yang punya arti khusus di buku kas, bukan status Material.
@immutable
class FinTrackColors extends ThemeExtension<FinTrackColors> {
  const FinTrackColors({
    required this.income,
    required this.incomeSurface,
    required this.expense,
    required this.expenseSurface,
    required this.balanceSurface,
    required this.onBalanceSurface,
  });

  static const ink = Color(0xFF193A38);
  static const teal = Color(0xFF23645B);
  static const mint = Color(0xFFD9EFE4);
  static const sage = Color(0xFF9AC6AE);

  static const light = FinTrackColors(
    income: teal,
    incomeSurface: mint,
    expense: Color(0xFF93482F),
    expenseSurface: Color(0xFFF7E5D9),
    balanceSurface: ink,
    onBalanceSurface: Color(0xFFF3FAF5),
  );

  static const dark = FinTrackColors(
    income: Color(0xFFA5D9BE),
    incomeSurface: Color(0xFF23453A),
    expense: Color(0xFFF0B398),
    expenseSurface: Color(0xFF4B3027),
    balanceSurface: Color(0xFF204643),
    onBalanceSurface: Color(0xFFF3FAF5),
  );

  final Color income;
  final Color incomeSurface;
  final Color expense;
  final Color expenseSurface;
  final Color balanceSurface;
  final Color onBalanceSurface;

  static FinTrackColors of(BuildContext context) {
    final theme = Theme.of(context);
    return theme.extension<FinTrackColors>() ??
        (theme.brightness == Brightness.dark ? dark : light);
  }

  @override
  FinTrackColors copyWith({
    Color? income,
    Color? incomeSurface,
    Color? expense,
    Color? expenseSurface,
    Color? balanceSurface,
    Color? onBalanceSurface,
  }) => FinTrackColors(
    income: income ?? this.income,
    incomeSurface: incomeSurface ?? this.incomeSurface,
    expense: expense ?? this.expense,
    expenseSurface: expenseSurface ?? this.expenseSurface,
    balanceSurface: balanceSurface ?? this.balanceSurface,
    onBalanceSurface: onBalanceSurface ?? this.onBalanceSurface,
  );

  @override
  FinTrackColors lerp(FinTrackColors? other, double t) {
    if (other == null) return this;
    return FinTrackColors(
      income: Color.lerp(income, other.income, t)!,
      incomeSurface: Color.lerp(incomeSurface, other.incomeSurface, t)!,
      expense: Color.lerp(expense, other.expense, t)!,
      expenseSurface: Color.lerp(expenseSurface, other.expenseSurface, t)!,
      balanceSurface: Color.lerp(balanceSurface, other.balanceSurface, t)!,
      onBalanceSurface: Color.lerp(
        onBalanceSurface,
        other.onBalanceSurface,
        t,
      )!,
    );
  }
}

abstract final class FinTrackTheme {
  static final ThemeData light = _build(Brightness.light);
  static final ThemeData dark = _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final ledger = isDark ? FinTrackColors.dark : FinTrackColors.light;
    final scheme = ColorScheme.fromSeed(
      seedColor: FinTrackColors.teal,
      brightness: brightness,
      primary: isDark ? const Color(0xFF99D4C2) : FinTrackColors.teal,
      onPrimary: isDark ? const Color(0xFF102E2A) : Colors.white,
      primaryContainer: ledger.incomeSurface,
      onPrimaryContainer: isDark ? FinTrackColors.mint : FinTrackColors.ink,
      secondary: isDark ? const Color(0xFFB4CDBD) : const Color(0xFF4C6658),
      onSecondary: isDark ? const Color(0xFF1F352A) : Colors.white,
      secondaryContainer: isDark
          ? const Color(0xFF30483C)
          : const Color(0xFFDEEAE0),
      onSecondaryContainer: isDark ? FinTrackColors.mint : FinTrackColors.ink,
      surface: isDark ? const Color(0xFF142321) : const Color(0xFFF3F7F2),
      onSurface: isDark ? const Color(0xFFE2F0E8) : FinTrackColors.ink,
      surfaceContainerLow: isDark
          ? const Color(0xFF1B2E2B)
          : const Color(0xFFFCFDF9),
      surfaceContainer: isDark
          ? const Color(0xFF213430)
          : const Color(0xFFECF2EA),
      surfaceContainerHigh: isDark
          ? const Color(0xFF293D37)
          : const Color(0xFFE5EEE6),
      surfaceContainerHighest: isDark
          ? const Color(0xFF324843)
          : const Color(0xFFDEE9E0),
      onSurfaceVariant: isDark
          ? const Color(0xFFB2C8BF)
          : const Color(0xFF4C655D),
      outline: isDark ? const Color(0xFF83A098) : const Color(0xFF6A837A),
      outlineVariant: isDark
          ? const Color(0xFF3F5751)
          : const Color(0xFFCEDCD2),
      error: isDark ? const Color(0xFFFFB5A6) : const Color(0xFF9C4030),
      onError: isDark ? const Color(0xFF53190F) : Colors.white,
      errorContainer: isDark
          ? const Color(0xFF713125)
          : const Color(0xFFFFDAD2),
      onErrorContainer: isDark
          ? const Color(0xFFFFDAD2)
          : const Color(0xFF3D0802),
    );
    final base = ThemeData(useMaterial3: true, colorScheme: scheme);
    final fieldRadius = BorderRadius.circular(12);
    final cardRadius = BorderRadius.circular(16);
    final buttonShape = RoundedRectangleBorder(borderRadius: fieldRadius);

    return base.copyWith(
      extensions: [ledger],
      textTheme: base.textTheme.copyWith(
        headlineSmall: base.textTheme.headlineSmall?.copyWith(
          fontWeight: FontWeight.w700,
          letterSpacing: -0.5,
        ),
        titleLarge: base.textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w700,
          letterSpacing: -0.35,
        ),
        titleMedium: base.textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w700,
        ),
      ),
      scaffoldBackgroundColor: scheme.surface,
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: base.textTheme.titleLarge?.copyWith(
          color: scheme.onSurface,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.35,
        ),
      ),
      cardTheme: CardThemeData(
        color: scheme.surfaceContainerLow,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: cardRadius,
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      dividerTheme: DividerThemeData(color: scheme.outlineVariant),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerLow,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(borderRadius: fieldRadius),
        enabledBorder: OutlineInputBorder(
          borderRadius: fieldRadius,
          borderSide: BorderSide(color: scheme.outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: fieldRadius,
          borderSide: BorderSide(color: scheme.primary, width: 2),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(shape: buttonShape),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(shape: buttonShape),
      ),
      chipTheme: base.chipTheme.copyWith(
        shape: RoundedRectangleBorder(borderRadius: fieldRadius),
        selectedColor: scheme.secondaryContainer,
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        elevation: 0,
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        shape: RoundedRectangleBorder(borderRadius: cardRadius),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: cardRadius),
      ),
      snackBarTheme: SnackBarThemeData(
        shape: RoundedRectangleBorder(borderRadius: fieldRadius),
      ),
    );
  }
}
