import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_palette.dart';
import 'app_text_styles.dart';

/// Material theme built from an [AppPalette]: white cards with a thin
/// border, filled primary buttons and white buttons with a primary border.
abstract final class AppTheme {
  static ThemeData build(AppPalette p) {
    final scheme = ColorScheme(
      brightness: Brightness.light,
      primary: p.primary,
      onPrimary: p.onPrimary,
      secondary: p.primary,
      onSecondary: p.onPrimary,
      error: p.error,
      onError: Colors.white,
      surface: p.card,
      onSurface: p.text,
      onSurfaceVariant: p.textSecondary,
      outline: p.border,
      outlineVariant: p.border,
      surfaceContainerLowest: p.card,
      surfaceContainerLow: p.card,
      surfaceContainer: p.card,
      surfaceContainerHigh: p.card,
      surfaceContainerHighest: p.tint,
      primaryContainer: p.tint,
      onPrimaryContainer: p.primary,
    );

    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppDimens.radiusInput),
      borderSide: p.borderSide,
    );
    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppDimens.radiusButton),
    );
    const buttonPadding = EdgeInsets.symmetric(horizontal: 20, vertical: 14);
    const buttonMinimumSize = Size(64, AppDimens.buttonHeight);

    return ThemeData(
      useMaterial3: true,
      fontFamily: AppTextStyles.fontFamily,
      colorScheme: scheme,
      extensions: [p],
      scaffoldBackgroundColor: p.background,
      canvasColor: p.background,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      visualDensity: VisualDensity.standard,
      textTheme: TextTheme(
        displaySmall: AppTextStyles.display.copyWith(color: p.text),
        headlineSmall: AppTextStyles.headline.copyWith(color: p.text),
        titleLarge: AppTextStyles.title.copyWith(color: p.text),
        titleMedium: AppTextStyles.subtitle.copyWith(color: p.text),
        titleSmall: AppTextStyles.bodyStrong.copyWith(color: p.text),
        bodyLarge: AppTextStyles.body.copyWith(color: p.text),
        bodyMedium: AppTextStyles.body.copyWith(color: p.text),
        bodySmall: AppTextStyles.caption.copyWith(color: p.textSecondary),
        labelLarge: AppTextStyles.button.copyWith(color: p.primary),
        labelMedium: AppTextStyles.label.copyWith(color: p.text),
        labelSmall: AppTextStyles.label.copyWith(color: p.text),
      ),
      iconTheme: IconThemeData(color: p.text, size: 24),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: p.card,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        border: inputBorder,
        enabledBorder: inputBorder,
        disabledBorder: inputBorder.copyWith(
          borderSide: p.borderSide.copyWith(
            color: p.border.withValues(alpha: 0.5),
          ),
        ),
        focusedBorder: inputBorder.copyWith(
          borderSide: BorderSide(color: p.primary, width: 2.5),
        ),
        errorBorder: inputBorder.copyWith(
          borderSide: BorderSide(color: p.error, width: p.borderWidth + 0.5),
        ),
        focusedErrorBorder: inputBorder.copyWith(
          borderSide: BorderSide(color: p.error, width: 2.5),
        ),
        labelStyle: AppTextStyles.body.copyWith(color: p.textSecondary),
        floatingLabelStyle: AppTextStyles.label.copyWith(color: p.primary),
        hintStyle: AppTextStyles.body.copyWith(color: p.textSecondary),
        hintMaxLines: 3,
        helperStyle: AppTextStyles.caption.copyWith(color: p.textSecondary),
        helperMaxLines: 6,
        errorStyle: AppTextStyles.caption.copyWith(color: p.error),
        errorMaxLines: 6,
        prefixIconColor: p.textSecondary,
        suffixIconColor: p.textSecondary,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: p.primary,
          foregroundColor: p.onPrimary,
          disabledBackgroundColor: p.primary.withValues(alpha: 0.45),
          disabledForegroundColor: p.onPrimary,
          minimumSize: buttonMinimumSize,
          padding: buttonPadding,
          shape: buttonShape,
          textStyle: AppTextStyles.button,
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          backgroundColor: p.card,
          foregroundColor: p.primary,
          disabledForegroundColor: p.textSecondary,
          side: BorderSide(
            color: p.primary,
            width: p.isHighContrast ? 2.5 : 1.5,
          ),
          minimumSize: buttonMinimumSize,
          padding: buttonPadding,
          shape: buttonShape,
          textStyle: AppTextStyles.button,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: p.primary,
          minimumSize: const Size(
            AppDimens.minTapTarget,
            AppDimens.minTapTarget,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          textStyle: AppTextStyles.bodyStrong,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: p.text,
          minimumSize: const Size(
            AppDimens.minTapTarget,
            AppDimens.minTapTarget,
          ),
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (states) =>
              states.contains(WidgetState.selected) ? p.primary : p.card,
        ),
        checkColor: WidgetStatePropertyAll(p.onPrimary),
        side: BorderSide(color: p.isHighContrast ? p.text : p.border, width: 2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? p.onPrimary
              : p.textSecondary,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) =>
              states.contains(WidgetState.selected) ? p.primary : p.tint,
        ),
        trackOutlineColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? p.primary
              : p.textSecondary,
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: p.primary),
      dividerTheme: DividerThemeData(
        color: p.border,
        thickness: p.borderWidth,
        space: 1,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.card,
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(AppDimens.dialogMargin),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimens.radiusCard),
          side: p.isHighContrast ? p.borderSide : BorderSide.none,
        ),
        titleTextStyle: AppTextStyles.title.copyWith(color: p.text),
        contentTextStyle: AppTextStyles.body.copyWith(color: p.text),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.card,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: p.border,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: p.text,
        contentTextStyle: AppTextStyles.body.copyWith(color: Colors.white),
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: p.card,
        surfaceTintColor: Colors.transparent,
        headerBackgroundColor: p.primary,
        headerForegroundColor: p.onPrimary,
      ),
    );
  }
}
