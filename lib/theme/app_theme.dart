import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// ============================================================
/// APP COLORS
/// Seluruh warna aplikasi UnandSpace dikumpulkan di sini.
/// ============================================================
class AppColors {
  AppColors._();

  // Warna utama
  static const Color primary = Color(0xFF026230);
  static const Color primaryLight = Color(0xFFD8F7E6);
  static const Color accent = Color(0xFF007C2F);
  static const Color onPrimary = Colors.white;

  // Tema terang
  static const Color background = Colors.white;
  static const Color surface = Colors.white;
  static const Color surfaceAlt = Color(0xFFF4F6F5);
  static const Color surfaceTint = Color(0xFFF4F6F5);
  static const Color chipBg = Color(0xFFE8F0FE);
  static const Color chipBackground = Color(0xFFEAF1ED);
  static const Color border = Color(0xFFE1E6E3);
  static const Color divider = Color(0xFFE1E6E3);
  static const Color outline = Color(0xFFD6E4F5);
  static const Color textDark = Color(0xFF0F1B2D);
  static const Color textPrimary = Color(0xFF1B1F1D);
  static const Color textMuted = Color(0xFF5B6470);
  static const Color textSecondary = Color(0xFF5B6660);
  static const Color textHint = Color(0xFF8A938E);
  static const Color avatarBg = Color(0xFFE2EFE9);

  // Status dan pesan
  static const Color error = Color(0xFFDC2626);
  static const Color success = Color(0xFF026230);
  static const Color dangerSurface = Color(0xFFFDE8E8);
  static const Color errorSurface = Color(0xFFFDE8E8);
  static const Color dangerBg = Color(0xFFFDE8E8);
  static const Color dangerFg = Color(0xFFC62828);
  static const Color disabledSurface = Color(0xFFE8EAEC);
  static const Color disabledText = Color(0xFF7A8288);

  // Status laporan
  static const Color statusWaitingBg = Color(0xFFFFF1CC);
  static const Color statusWaitingFg = Color(0xFF7A5700);
  static const Color statusProcessBg = Color(0xFFDCEBFF);
  static const Color statusProcessFg = Color(0xFF0B4A99);
  static const Color statusRejectedBg = Color(0xFFE8EAEC);
  static const Color statusRejectedFg = Color(0xFF4A5258);

  // Tema gelap
  static const Color darkPrimary = Color(0xFF80D5A5);
  static const Color darkBackground = Colors.black;
  static const Color darkSurface = Color(0xFF202923);
  static const Color darkSurfaceVariant = Color(0xFF2C3630);
  static const Color darkChipBg = Color(0xFF2A3A2E);
  static const Color darkBorder = Color(0xFF39443D);
  static const Color darkTextPrimary = Color(0xFFE1E8E3);
  static const Color darkTextSecondary = Color(0xFFADB9B1);
  static const Color darkAvatarBg = Color(0xFF1B3A25);
  static const Color darkError = Color(0xFFEF5350);
  static const Color darkSuccess = Color(0xFF80D5A5);
  static const Color darkOnPrimary = Color(0xFF00391A);
  static const Color darkPrimaryContainer = Color(0xFF174D30);
  static const Color darkTextHint = Color(0xFF7F8B83);
  static const Color darkDangerBg = Color(0xFF3B1F1F);
  static const Color darkDangerFg = Color(0xFFFF8A80);

  // Status laporan (tema gelap)
  static const Color darkStatusWaitingBg = Color(0xFF3D3210);
  static const Color darkStatusWaitingFg = Color(0xFFFFD36B);
  static const Color darkStatusProcessBg = Color(0xFF16304F);
  static const Color darkStatusProcessFg = Color(0xFF9CC8FF);
  static const Color darkStatusRejectedBg = Color(0xFF2C3630);
  static const Color darkStatusRejectedFg = Color(0xFFB8C2BB);
}

/// ============================================================
/// APP TYPOGRAPHY
/// ============================================================
class AppTypography {
  AppTypography._();

  static const double pageTitle = 18;
  static const double sectionTitle = 14.5;
  static const double body = 13;
  static const double label = 12;
  static const double caption = 11;
  static const double micro = 10;
}

/// ============================================================
/// APP THEME
/// ============================================================
class SoftPageTransitionsBuilder extends PageTransitionsBuilder {
  const SoftPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    // Gunakan transisi 100% solid (tanpa transparansi/Fade tumpuk) agar tidak
    // menimbulkan efek bayang-bayang (ghosting) dari halaman di belakangnya.
    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    final secondaryCurved = CurvedAnimation(
      parent: secondaryAnimation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );

    return SlideTransition(
      position: Tween<Offset>(
        begin: const Offset(1.0, 0.0),
        end: Offset.zero,
      ).animate(curved),
      child: SlideTransition(
        position: Tween<Offset>(
          begin: Offset.zero,
          end: const Offset(-0.22, 0.0),
        ).animate(secondaryCurved),
        child: DecoratedBox(
          decoration: const BoxDecoration(
            boxShadow: [
              BoxShadow(
                color: Color(0x18000000),
                blurRadius: 16,
                offset: Offset(-4, 0),
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}

class AppTheme {
  AppTheme._();

  static const PageTransitionsTheme _softTransitions = PageTransitionsTheme(
    builders: {
      TargetPlatform.android: SoftPageTransitionsBuilder(),
      TargetPlatform.iOS: SoftPageTransitionsBuilder(),
      TargetPlatform.windows: SoftPageTransitionsBuilder(),
      TargetPlatform.macOS: SoftPageTransitionsBuilder(),
      TargetPlatform.linux: SoftPageTransitionsBuilder(),
    },
  );

  static ThemeData get light {
    const scheme = ColorScheme.light(
      primary: AppColors.primary,
      onPrimary: AppColors.onPrimary,
      primaryContainer: AppColors.primaryLight,
      onPrimaryContainer: AppColors.primary,
      secondary: AppColors.accent,
      onSecondary: Colors.white,
      surface: AppColors.surface,
      onSurface: AppColors.textPrimary,
      error: AppColors.error,
      onError: Colors.white,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: scheme,
      fontFamily: GoogleFonts.plusJakartaSans().fontFamily,
      scaffoldBackgroundColor: AppColors.background,
      canvasColor: AppColors.background,
      dividerColor: AppColors.divider,
      pageTransitionsTheme: _softTransitions,

      textTheme: const TextTheme(
        titleLarge: TextStyle(
          fontSize: AppTypography.pageTitle,
          fontWeight: FontWeight.w700,
          color: AppColors.textDark,
        ),
        titleMedium: TextStyle(
          fontSize: AppTypography.sectionTitle,
          fontWeight: FontWeight.w700,
          color: AppColors.textDark,
        ),
        bodyLarge: TextStyle(
          fontSize: AppTypography.body,
          color: AppColors.textDark,
        ),
        bodyMedium: TextStyle(
          fontSize: AppTypography.label,
          color: AppColors.textDark,
        ),
        bodySmall: TextStyle(
          fontSize: AppTypography.caption,
          color: AppColors.textMuted,
        ),
        labelLarge: TextStyle(
          fontSize: AppTypography.label,
          fontWeight: FontWeight.w600,
        ),
        labelMedium: TextStyle(
          fontSize: AppTypography.caption,
          fontWeight: FontWeight.w600,
        ),
      ),

      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: TextStyle(
          fontSize: AppTypography.pageTitle,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
        ),
      ),

      cardTheme: const CardThemeData(
        color: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
      ),

      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.border),
        ),
        titleTextStyle: const TextStyle(
          color: AppColors.textDark,
          fontSize: AppTypography.pageTitle,
          fontWeight: FontWeight.w700,
        ),
        contentTextStyle: const TextStyle(
          color: AppColors.textMuted,
          fontSize: AppTypography.body,
          height: 1.45,
        ),
      ),

      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          minimumSize: const Size(64, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary,
          minimumSize: const Size(64, 44),
          side: const BorderSide(color: AppColors.border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        hintStyle: const TextStyle(color: AppColors.textHint),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.divider),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.divider),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: AppColors.primary,
            width: 1.6,
          ),
        ),
      ),

      iconTheme: const IconThemeData(
        color: AppColors.textSecondary,
      ),

      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: AppColors.surface,
        selectedItemColor: AppColors.primary,
        unselectedItemColor: AppColors.textMuted,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),

      navigationBarTheme: const NavigationBarThemeData(
        backgroundColor: AppColors.surface,
        indicatorColor: AppColors.primaryLight,
        surfaceTintColor: Colors.transparent,
      ),

      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
      ),

      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.primary,
      ),

      dividerTheme: const DividerThemeData(
        color: AppColors.border,
        thickness: 1,
        space: 1,
      ),

      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith<Color?>(
          (states) => states.contains(WidgetState.selected)
              ? Colors.white
              : AppColors.textSecondary,
        ),
        trackColor: WidgetStateProperty.resolveWith<Color?>(
          (states) => states.contains(WidgetState.selected)
              ? AppColors.primary
              : AppColors.disabledSurface,
        ),
        trackOutlineColor: WidgetStateProperty.resolveWith<Color?>(
          (states) => states.contains(WidgetState.selected)
              ? Colors.transparent
              : AppColors.border,
        ),
      ),

      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith<Color?>(
          (states) => states.contains(WidgetState.selected) ? AppColors.primary : null,
        ),
        checkColor: WidgetStatePropertyAll<Color>(Colors.white),
        side: const BorderSide(color: AppColors.textSecondary, width: 1.5),
      ),

      listTileTheme: const ListTileThemeData(
        iconColor: AppColors.textSecondary,
        textColor: AppColors.textPrimary,
      ),

      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: AppColors.surface,
        showDragHandle: true,
      ),

      popupMenuTheme: const PopupMenuThemeData(
        color: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        textStyle: TextStyle(color: AppColors.textPrimary, fontSize: AppTypography.body),
      ),

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: AppColors.primary),
      ),
    );
  }

  static ThemeData get dark {
    const scheme = ColorScheme.dark(
      primary: AppColors.darkPrimary,
      onPrimary: Color(0xFF00391A),
      primaryContainer: Color(0xFF174D30),
      onPrimaryContainer: Color(0xFFD8F7E6),
      secondary: AppColors.darkSuccess,
      onSecondary: Color(0xFF00391A),
      surface: AppColors.darkSurface,
      onSurface: AppColors.darkTextPrimary,
      error: AppColors.darkError,
      onError: Colors.white,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      fontFamily: GoogleFonts.plusJakartaSans().fontFamily,
      scaffoldBackgroundColor: AppColors.darkBackground,
      canvasColor: AppColors.darkBackground,
      dividerColor: AppColors.darkBorder,
      pageTransitionsTheme: _softTransitions,

      textTheme: const TextTheme(
        titleLarge: TextStyle(
          fontSize: AppTypography.pageTitle,
          fontWeight: FontWeight.w700,
          color: AppColors.darkTextPrimary,
        ),
        titleMedium: TextStyle(
          fontSize: AppTypography.sectionTitle,
          fontWeight: FontWeight.w700,
          color: AppColors.darkTextPrimary,
        ),
        bodyLarge: TextStyle(
          fontSize: AppTypography.body,
          color: AppColors.darkTextPrimary,
        ),
        bodyMedium: TextStyle(
          fontSize: AppTypography.label,
          color: AppColors.darkTextPrimary,
        ),
        bodySmall: TextStyle(
          fontSize: AppTypography.caption,
          color: AppColors.darkTextSecondary,
        ),
        labelLarge: TextStyle(
          fontSize: AppTypography.label,
          fontWeight: FontWeight.w600,
          color: AppColors.darkTextPrimary,
        ),
        labelMedium: TextStyle(
          fontSize: AppTypography.caption,
          fontWeight: FontWeight.w600,
          color: AppColors.darkTextPrimary,
        ),
      ),

      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.darkBackground,
        foregroundColor: AppColors.darkTextPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: TextStyle(
          fontSize: AppTypography.pageTitle,
          fontWeight: FontWeight.w700,
          color: AppColors.darkTextPrimary,
        ),
      ),

      cardTheme: const CardThemeData(
        color: AppColors.darkSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
      ),

      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.darkSurface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.darkBorder),
        ),
        titleTextStyle: const TextStyle(
          color: AppColors.darkTextPrimary,
          fontSize: AppTypography.pageTitle,
          fontWeight: FontWeight.w700,
        ),
        contentTextStyle: const TextStyle(
          color: AppColors.darkTextSecondary,
          fontSize: AppTypography.body,
          height: 1.45,
        ),
      ),

      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.darkPrimary,
          foregroundColor: const Color(0xFF00391A),
          minimumSize: const Size(64, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.darkPrimary,
          minimumSize: const Size(64, 44),
          side: const BorderSide(color: AppColors.darkBorder),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.darkSurfaceVariant,
        hintStyle: const TextStyle(
          color: AppColors.darkTextSecondary,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.darkBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.darkBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: AppColors.darkPrimary,
            width: 1.6,
          ),
        ),
      ),

      iconTheme: const IconThemeData(
        color: AppColors.darkTextSecondary,
      ),

      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: AppColors.darkSurface,
        selectedItemColor: AppColors.darkPrimary,
        unselectedItemColor: AppColors.darkTextSecondary,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),

      navigationBarTheme: const NavigationBarThemeData(
        backgroundColor: AppColors.darkSurface,
        indicatorColor: Color(0xFF174D30),
        surfaceTintColor: Colors.transparent,
      ),

      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.darkSurfaceVariant,
        contentTextStyle: TextStyle(
          color: AppColors.darkTextPrimary,
        ),
      ),

      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.darkPrimary,
      ),

      dividerTheme: const DividerThemeData(
        color: AppColors.darkBorder,
        thickness: 1,
        space: 1,
      ),

      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith<Color?>(
          (states) => states.contains(WidgetState.selected)
              ? AppColors.darkOnPrimary
              : AppColors.darkTextSecondary,
        ),
        trackColor: WidgetStateProperty.resolveWith<Color?>(
          (states) => states.contains(WidgetState.selected)
              ? AppColors.darkPrimary
              : AppColors.darkSurfaceVariant,
        ),
        trackOutlineColor: WidgetStateProperty.resolveWith<Color?>(
          (states) => states.contains(WidgetState.selected)
              ? Colors.transparent
              : AppColors.darkBorder,
        ),
      ),

      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith<Color?>(
          (states) => states.contains(WidgetState.selected) ? AppColors.darkPrimary : null,
        ),
        checkColor: WidgetStatePropertyAll<Color>(AppColors.darkOnPrimary),
        side: const BorderSide(color: AppColors.darkTextSecondary, width: 1.5),
      ),

      listTileTheme: const ListTileThemeData(
        iconColor: AppColors.darkTextSecondary,
        textColor: AppColors.darkTextPrimary,
      ),

      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.darkSurface,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: AppColors.darkSurface,
        showDragHandle: true,
      ),

      popupMenuTheme: const PopupMenuThemeData(
        color: AppColors.darkSurface,
        surfaceTintColor: Colors.transparent,
        textStyle: TextStyle(color: AppColors.darkTextPrimary, fontSize: AppTypography.body),
      ),

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: AppColors.darkPrimary),
      ),
    );
  }
}

/// ============================================================
/// THEME CONTEXT EXTENSION
/// Gunakan context.adaptive... di dalam halaman/widget.
/// ============================================================
extension ThemeContextExtension on BuildContext {
  bool get isDarkMode =>
      Theme.of(this).brightness == Brightness.dark;

  Color get adaptivePrimary =>
      isDarkMode ? AppColors.darkPrimary : AppColors.primary;

  Color get adaptiveBackground =>
      Theme.of(this).scaffoldBackgroundColor;

  Color get adaptiveSurface =>
      Theme.of(this).colorScheme.surface;

  Color get adaptiveSurfaceVariant =>
      isDarkMode
          ? AppColors.darkSurfaceVariant
          : AppColors.chipBackground;

  Color get adaptiveBorder =>
      isDarkMode ? AppColors.darkBorder : AppColors.divider;

  Color get adaptiveTextPrimary =>
      Theme.of(this).colorScheme.onSurface;

  Color get adaptiveTextSecondary =>
      isDarkMode
          ? AppColors.darkTextSecondary
          : AppColors.textSecondary;

  Color get adaptiveAvatarBg =>
      isDarkMode ? AppColors.darkAvatarBg : AppColors.avatarBg;

  // --- Tambahan agar halaman tidak lagi memakai warna terang yang kaku ---

  /// Latar kartu/kotak sekunder (menggantikan AppColors.surfaceAlt).
  Color get adaptiveSurfaceAlt =>
      isDarkMode ? AppColors.darkSurfaceVariant : AppColors.surfaceAlt;

  /// Latar lembut berwarna hijau (menggantikan AppColors.primaryLight).
  Color get adaptivePrimaryContainer =>
      isDarkMode ? AppColors.darkPrimaryContainer : AppColors.primaryLight;

  /// Warna teks/ikon di atas warna primer (tombol, avatar, centang).
  Color get adaptiveOnPrimary =>
      isDarkMode ? AppColors.darkOnPrimary : AppColors.onPrimary;

  Color get adaptiveTextHint =>
      isDarkMode ? AppColors.darkTextHint : AppColors.textHint;

  Color get adaptiveError =>
      isDarkMode ? AppColors.darkError : AppColors.error;

  Color get adaptiveSuccess =>
      isDarkMode ? AppColors.darkSuccess : AppColors.success;

  Color get adaptiveDangerBg =>
      isDarkMode ? AppColors.darkDangerBg : AppColors.dangerBg;

  Color get adaptiveDangerFg =>
      isDarkMode ? AppColors.darkDangerFg : AppColors.dangerFg;

  Color get adaptiveDisabledSurface =>
      isDarkMode ? AppColors.darkSurfaceVariant : AppColors.disabledSurface;

  Color get adaptiveDisabledText =>
      isDarkMode ? AppColors.darkTextHint : AppColors.disabledText;
}

/// Kompatibilitas untuk halaman lama.
/// Tidak memaksakan tema terang.
class FaizThemed extends StatelessWidget {
  const FaizThemed({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}
