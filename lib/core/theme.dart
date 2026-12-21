import 'package:flutter/material.dart';

import 'constants.dart';

/// Centralized visual theme for ByteFeed.
///
/// Keeps colors, typography, component styling and visual spacing
/// consistent throughout the application.
class AppTheme {
  AppTheme._();

  // ============================================================
  // Brand colors
  // ============================================================

  static const Color seedColor = Color(0xFF3563E9);

  static const Color _primary = Color(0xFF3563E9);

  static const Color _primaryContainer = Color(0xFFE8EEFF);

  static const Color _onPrimaryContainer = Color(0xFF2044AD);

  static const Color _secondary = Color(0xFF52658A);

  static const Color _secondaryContainer = Color(0xFFE8EEFA);

  static const Color _onSecondaryContainer = Color(0xFF263B62);

  // ============================================================
  // Surfaces and backgrounds
  // ============================================================

  static const Color _background = Color(0xFFF6F8FC);

  static const Color _surface = Color(0xFFFFFFFF);

  static const Color _surfaceLow = Color(0xFFFFFFFF);

  static const Color _surfaceContainer = Color(0xFFF0F3F9);

  static const Color _surfaceHigh = Color(0xFFEBF0F7);

  static const Color _surfaceHighest = Color(0xFFE7ECF4);

  // ============================================================
  // Text and border colors
  // ============================================================

  static const Color _primaryText = Color(0xFF172033);

  static const Color _secondaryText = Color(0xFF536176);

  static const Color _outline = Color(0xFF8794A8);

  static const Color _border = Color(0xFFDDE3EE);

  // ============================================================
  // Feedback colors
  // ============================================================

  static const Color _error = Color(0xFFB42318);

  static const Color _errorContainer = Color(0xFFFEECEB);

  static const Color _onErrorContainer = Color(0xFF851D17);

  static const Color _snackBarBackground = Color(0xFF182338);

  // ============================================================
  // Shared component dimensions
  // ============================================================

  static const double _buttonRadius = 14;

  static const double _inputRadius = 14;

  static const double _dialogRadius = 24;

  static const double _minimumButtonHeight = 50;

  // ============================================================
  // Main application theme
  // ============================================================

  static ThemeData light() {
    final scheme = _buildColorScheme();

    final baseTheme = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: scheme,
    );

    final textTheme = _buildTextTheme(
      baseTheme.textTheme,
    );

    return baseTheme.copyWith(
      colorScheme: scheme,

      scaffoldBackgroundColor: _background,

      canvasColor: _surface,

      textTheme: textTheme,

      visualDensity: VisualDensity.standard,

      materialTapTargetSize: MaterialTapTargetSize.padded,

      // ========================================================
      // App bars
      // ========================================================

      appBarTheme: const AppBarThemeData(
        centerTitle: false,
        backgroundColor: _background,
        foregroundColor: _primaryText,
        surfaceTintColor: Colors.transparent,
        shadowColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleSpacing: AppConstants.screenPadding,
        titleTextStyle: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w700,
          color: _primaryText,
          letterSpacing: -0.5,
          height: 1.25,
        ),
        iconTheme: IconThemeData(
          color: _primaryText,
          size: 24,
        ),
        actionsIconTheme: IconThemeData(
          color: _primaryText,
          size: 23,
        ),
      ),

      // ========================================================
      // Cards
      // ========================================================

      cardTheme: const CardThemeData(
        color: _surface,
        surfaceTintColor: Colors.transparent,
        shadowColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(
            Radius.circular(AppConstants.cardRadius),
          ),
          side: BorderSide(
            color: _border,
            width: 1,
          ),
        ),
      ),

      // ========================================================
      // Text fields and search inputs
      // ========================================================

      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: _surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        hintStyle: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w400,
          color: _secondaryText,
          letterSpacing: 0,
        ),
        labelStyle: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: _secondaryText,
        ),
        floatingLabelStyle: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: _primary,
        ),
        errorStyle: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          height: 1.35,
          color: _error,
        ),
        errorMaxLines: 3,
        prefixIconColor: _secondaryText,
        suffixIconColor: _secondaryText,
        border: _inputBorder(
          color: _border,
        ),
        enabledBorder: _inputBorder(
          color: _border,
        ),
        focusedBorder: _inputBorder(
          color: _primary,
          width: 1.7,
        ),
        disabledBorder: _inputBorder(
          color: _border,
        ),
        errorBorder: _inputBorder(
          color: _error,
          width: 1.2,
        ),
        focusedErrorBorder: _inputBorder(
          color: _error,
          width: 1.7,
        ),
      ),

      // ========================================================
      // Primary action buttons
      // ========================================================

      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: _primary,
          foregroundColor: Colors.white,
          disabledBackgroundColor: _primaryContainer,
          disabledForegroundColor: _secondaryText,
          minimumSize: const Size(
            64,
            _minimumButtonHeight,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 14,
          ),
          elevation: 0,
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            letterSpacing: 0,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(
              _buttonRadius,
            ),
          ),
          animationDuration: AppConstants.animationDuration,
        ),
      ),

      // ========================================================
      // Outlined buttons
      // ========================================================

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: _primary,
          backgroundColor: _surface,
          disabledForegroundColor: _secondaryText,
          minimumSize: const Size(
            64,
            _minimumButtonHeight,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 14,
          ),
          side: const BorderSide(
            color: _border,
            width: 1.2,
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            letterSpacing: 0,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(
              _buttonRadius,
            ),
          ),
          animationDuration: AppConstants.animationDuration,
        ),
      ),

      // ========================================================
      // Text buttons
      // ========================================================

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: _primary,
          minimumSize: const Size(48, 44),
          padding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 10,
          ),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            letterSpacing: 0,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          animationDuration: AppConstants.animationDuration,
        ),
      ),

      // ========================================================
      // Bottom navigation
      // ========================================================

      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: _surface,
        surfaceTintColor: Colors.transparent,
        shadowColor: Colors.transparent,
        elevation: 0,
        height: 72,
        indicatorColor: _primaryContainer,
        indicatorShape: const StadiumBorder(),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: WidgetStateProperty.resolveWith<IconThemeData>(
          (states) {
            final selected = states.contains(
              WidgetState.selected,
            );

            return IconThemeData(
              color: selected ? _primary : _secondaryText,
              size: 24,
            );
          },
        ),
        labelTextStyle: WidgetStateProperty.resolveWith<TextStyle>(
          (states) {
            final selected = states.contains(
              WidgetState.selected,
            );

            return TextStyle(
              fontSize: 12,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? _primary : _secondaryText,
              letterSpacing: 0,
            );
          },
        ),
      ),

      // ========================================================
      // List tiles
      // ========================================================

      listTileTheme: const ListTileThemeData(
        iconColor: _secondaryText,
        textColor: _primaryText,
        selectedColor: _primary,
        selectedTileColor: _primaryContainer,
        contentPadding: EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 2,
        ),
        titleTextStyle: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w500,
          color: _primaryText,
          height: 1.35,
        ),
        subtitleTextStyle: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w400,
          color: _secondaryText,
          height: 1.4,
        ),
      ),

      // ========================================================
      // Dividers
      // ========================================================

      dividerTheme: const DividerThemeData(
        color: _border,
        thickness: 1,
        space: 1,
      ),

      // ========================================================
      // Dialogs
      // ========================================================

      dialogTheme: const DialogThemeData(
        backgroundColor: _surface,
        surfaceTintColor: Colors.transparent,
        elevation: 3,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(
            Radius.circular(_dialogRadius),
          ),
        ),
        titleTextStyle: TextStyle(
          fontSize: 21,
          fontWeight: FontWeight.w700,
          color: _primaryText,
          letterSpacing: -0.3,
          height: 1.3,
        ),
        contentTextStyle: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w400,
          color: _secondaryText,
          height: 1.5,
        ),
      ),

      // ========================================================
      // SnackBars and temporary feedback
      // ========================================================

      snackBarTheme: const SnackBarThemeData(
        backgroundColor: _snackBarBackground,
        behavior: SnackBarBehavior.floating,
        elevation: 3,
        actionTextColor: Color(0xFFACC4FF),
        disabledActionTextColor: Color(0xFFB6C0D1),
        contentTextStyle: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: Colors.white,
          height: 1.4,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(
            Radius.circular(14),
          ),
        ),
        insetPadding: EdgeInsets.fromLTRB(
          16,
          8,
          16,
          16,
        ),
      ),

      // ========================================================
      // Loading indicators
      // ========================================================

      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: _primary,
        linearTrackColor: _primaryContainer,
        refreshBackgroundColor: _surface,
      ),

      // ========================================================
      // Text selection and cursor
      // ========================================================

      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: _primary,
        selectionColor: Color(0x403563E9),
        selectionHandleColor: _primary,
      ),

      // ========================================================
      // Bottom sheets
      // ========================================================

      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: _surface,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: _surface,
        showDragHandle: true,
        dragHandleColor: _outline,
        dragHandleSize: Size(40, 4),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(24),
          ),
        ),
      ),

      // ========================================================
      // Tooltips
      // ========================================================

      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: _snackBarBackground,
          borderRadius: BorderRadius.circular(8),
        ),
        textStyle: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: Colors.white,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 8,
        ),
      ),
    );
  }

  // ============================================================
  // Color scheme
  // ============================================================

  static ColorScheme _buildColorScheme() {
    return ColorScheme.fromSeed(
      seedColor: seedColor,
      brightness: Brightness.light,
    ).copyWith(
      primary: _primary,
      onPrimary: Colors.white,
      primaryContainer: _primaryContainer,
      onPrimaryContainer: _onPrimaryContainer,
      secondary: _secondary,
      onSecondary: Colors.white,
      secondaryContainer: _secondaryContainer,
      onSecondaryContainer: _onSecondaryContainer,
      surface: _surface,
      onSurface: _primaryText,
      onSurfaceVariant: _secondaryText,
      surfaceContainerLowest: _surface,
      surfaceContainerLow: _surfaceLow,
      surfaceContainer: _surfaceContainer,
      surfaceContainerHigh: _surfaceHigh,
      surfaceContainerHighest: _surfaceHighest,
      outline: _outline,
      outlineVariant: _border,
      error: _error,
      onError: Colors.white,
      errorContainer: _errorContainer,
      onErrorContainer: _onErrorContainer,
      inverseSurface: _snackBarBackground,
      onInverseSurface: Colors.white,
      inversePrimary: const Color(0xFFACC4FF),
      surfaceTint: _primary,
      shadow: const Color(0xFF172033),
      scrim: Colors.black,
    );
  }

  // ============================================================
  // Typography
  // ============================================================

  static TextTheme _buildTextTheme(TextTheme base) {
    return base.copyWith(
      headlineLarge: base.headlineLarge?.copyWith(
        fontSize: 32,
        fontWeight: FontWeight.w800,
        color: _primaryText,
        letterSpacing: -0.8,
        height: 1.2,
      ),
      headlineMedium: base.headlineMedium?.copyWith(
        fontSize: 28,
        fontWeight: FontWeight.w700,
        color: _primaryText,
        letterSpacing: -0.6,
        height: 1.25,
      ),
      headlineSmall: base.headlineSmall?.copyWith(
        fontSize: 24,
        fontWeight: FontWeight.w700,
        color: _primaryText,
        letterSpacing: -0.5,
        height: 1.3,
      ),
      titleLarge: base.titleLarge?.copyWith(
        fontSize: 21,
        fontWeight: FontWeight.w700,
        color: _primaryText,
        letterSpacing: -0.4,
        height: 1.3,
      ),
      titleMedium: base.titleMedium?.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: _primaryText,
        letterSpacing: -0.15,
        height: 1.35,
      ),
      titleSmall: base.titleSmall?.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: _primaryText,
        letterSpacing: 0,
        height: 1.35,
      ),
      bodyLarge: base.bodyLarge?.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w400,
        color: _primaryText,
        letterSpacing: 0,
        height: 1.5,
      ),
      bodyMedium: base.bodyMedium?.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        color: _primaryText,
        letterSpacing: 0,
        height: 1.45,
      ),
      bodySmall: base.bodySmall?.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        color: _secondaryText,
        letterSpacing: 0,
        height: 1.4,
      ),
      labelLarge: base.labelLarge?.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: _primaryText,
        letterSpacing: 0,
        height: 1.35,
      ),
      labelMedium: base.labelMedium?.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: _secondaryText,
        letterSpacing: 0,
        height: 1.35,
      ),
      labelSmall: base.labelSmall?.copyWith(
        fontSize: 11,
        fontWeight: FontWeight.w500,
        color: _secondaryText,
        letterSpacing: 0,
        height: 1.3,
      ),
    );
  }

  // ============================================================
  // Shared input border builder
  // ============================================================

  static OutlineInputBorder _inputBorder({
    required Color color,
    double width = 1,
  }) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(
        _inputRadius,
      ),
      borderSide: BorderSide(
        color: color,
        width: width,
      ),
    );
  }
}
