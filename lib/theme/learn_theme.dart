import 'package:material_ui/material_ui.dart';

import 'package:foodprint_mobile/theme/app_theme.dart';

/// Website colours the Educational Hub needs on top of [AppColors].
class LearnColors {
  static const inkMute = Color(0xFF9AA091);
  static const danger = Color(0xFFB5462F);
  static const dangerTint = Color(0xFFF8E9E5);
}

/// Text styles from the FoodPrint design system (Figma "Design System").
/// Each names its font: dialogs replace the inherited text style instead of
/// merging with it.
class LearnText {
  /// Big page title on the article list ("Learn to see food waste …").
  static const pageTitle = TextStyle(
    fontFamily: 'RobotoCondensed',
    fontSize: 28,
    fontWeight: FontWeight.w600,
    height: 1.15,
    color: AppColors.green700,
  );

  /// Article title on the detail page.
  static const articleTitle = TextStyle(
    fontFamily: 'Manrope',
    fontSize: 28,
    fontWeight: FontWeight.w700,
    height: 1.2,
    color: AppColors.green800,
  );

  /// "Heading/Card": card titles and empty-state titles.
  static const cardTitle = TextStyle(
    fontFamily: 'Manrope',
    fontSize: 20,
    fontWeight: FontWeight.w600,
    height: 1.25,
    color: AppColors.green700,
  );

  /// "Body/Article": the article text, easy to read on a phone.
  static const article = TextStyle(
    fontFamily: 'Manrope',
    fontSize: 17,
    height: 1.8,
    color: AppColors.ink,
  );

  /// "Body/Small": lead text, excerpts, comments.
  static const small = TextStyle(
    fontFamily: 'Manrope',
    fontSize: 14,
    height: 1.6,
    color: AppColors.inkSoft,
  );

  /// Text typed into a field (the website's inputs use the small size).
  static const input = TextStyle(
    fontFamily: 'Manrope',
    fontSize: 14,
    color: AppColors.ink,
  );

  /// "Label/Default": field labels and names.
  static const label = TextStyle(
    fontFamily: 'Manrope',
    fontSize: 14,
    fontWeight: FontWeight.w600,
    height: 1.4,
    color: AppColors.green800,
  );

  /// "Caption/Default": dates and counts.
  static const caption = TextStyle(
    fontFamily: 'Manrope',
    fontSize: 12,
    height: 1.5,
    color: AppColors.inkSoft,
  );
}

const _pill = StadiumBorder();
const _buttonText = TextStyle(
  fontFamily: 'Manrope',
  fontSize: 14,
  fontWeight: FontWeight.w600,
);

OutlineInputBorder _inputBorder(Color color, [double width = 1]) =>
    OutlineInputBorder(
      borderRadius: const BorderRadius.all(Radius.circular(10)),
      borderSide: BorderSide(color: color, width: width),
    );

/// The website's look (Manrope, pill buttons, flat bordered fields), applied
/// on top of the app theme. The shared green app bar is kept.
ThemeData learnTheme(ThemeData base) {
  final textTheme = base.textTheme.apply(
    fontFamily: 'Manrope',
    bodyColor: AppColors.ink,
    displayColor: AppColors.ink,
  );
  return base.copyWith(
    scaffoldBackgroundColor: Colors.white,
    textTheme: textTheme,
    appBarTheme: base.appBarTheme.copyWith(
      titleTextStyle: textTheme.titleLarge?.copyWith(
        color: Colors.white,
        fontWeight: FontWeight.w600,
      ),
    ),
    dividerTheme: const DividerThemeData(
      color: AppColors.line,
      thickness: 1,
      space: 1,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(Size(64, 44)),
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: 22),
        ),
        shape: const WidgetStatePropertyAll(_pill),
        textStyle: const WidgetStatePropertyAll(_buttonText),
        // The website fades a busy button to 60% instead of greying it.
        backgroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.disabled)
              ? AppColors.green600.withValues(alpha: 0.6)
              : AppColors.green600,
        ),
        foregroundColor: const WidgetStatePropertyAll(Colors.white),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(Size(64, 44)),
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: 22),
        ),
        shape: const WidgetStatePropertyAll(_pill),
        textStyle: const WidgetStatePropertyAll(_buttonText),
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.disabled)
              ? AppColors.green700.withValues(alpha: 0.6)
              : AppColors.green700,
        ),
        side: const WidgetStatePropertyAll(
          BorderSide(color: AppColors.green600),
        ),
        overlayColor: const WidgetStatePropertyAll(AppColors.green100),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.green700,
        textStyle: _buttonText,
        shape: _pill,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      hintStyle: const TextStyle(color: LearnColors.inkMute, fontSize: 14),
      errorStyle: const TextStyle(
        color: LearnColors.danger,
        fontSize: 14,
        fontWeight: FontWeight.w600,
      ),
      errorMaxLines: 3,
      border: _inputBorder(AppColors.line),
      enabledBorder: _inputBorder(AppColors.line),
      disabledBorder: _inputBorder(AppColors.line),
      focusedBorder: _inputBorder(AppColors.green600, 1.5),
      errorBorder: _inputBorder(LearnColors.danger),
      focusedErrorBorder: _inputBorder(LearnColors.danger, 1.5),
    ),
    chipTheme: base.chipTheme.copyWith(
      backgroundColor: Colors.white,
      selectedColor: AppColors.green600,
      showCheckmark: false,
      shape: const StadiumBorder(side: BorderSide(color: AppColors.green600)),
      side: const BorderSide(color: AppColors.green600),
      labelStyle: const TextStyle(
        fontFamily: 'Manrope',
        fontSize: 14,
        color: AppColors.green700,
      ),
      secondaryLabelStyle: const TextStyle(
        fontFamily: 'Manrope',
        fontSize: 14,
        color: Colors.white,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    ),
    // "Alert / Success" from the design system, floating like a toast.
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.green100,
      contentTextStyle: TextStyle(
        fontFamily: 'Manrope',
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: AppColors.green700,
      ),
      actionTextColor: AppColors.green800,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(10)),
      ),
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(18)),
      ),
      titleTextStyle: LearnText.cardTitle,
      contentTextStyle: LearnText.small,
    ),
    popupMenuTheme: const PopupMenuThemeData(
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(10)),
        side: BorderSide(color: AppColors.line),
      ),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: AppColors.green600,
    ),
  );
}

/// Gives a screen of this module the website look. The rest of the app keeps
/// the shared theme.
class LearnTheme extends StatelessWidget {
  const LearnTheme({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Theme(data: learnTheme(Theme.of(context)), child: child);
  }
}
