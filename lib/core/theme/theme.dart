import 'package:material_ui/material_ui.dart';

import 'package:hisab_sathi/core/design/tokens.dart';

/// Li Ador Noirrit (lipighor.com) — পুরো অ্যাপের একটাই ফন্ট।
const appFont = 'LiAdorNoirrit';

const brand = Color(0xFF0F766E); // গাঢ় টিল
const brandDark = Color(0xFF4DB6AC); // ডার্ক মোডে একটু হালকা
const bakiColor = Color(0xFFDC2626); // বাকি = লাল
const jomaColor = Color(0xFF059669); // জমা = সবুজ

// ক্রয়-বিক্রয় মডিউল: বিক্রয় = জমার মতো সবুজ (টাকা আসছে), ক্রয় = বাকির মতো লাল
// (টাকা যাচ্ছে), রিপোর্ট/প্রোডাক্ট = নিউট্রাল ব্র্যান্ড রঙ।
const saleColor = jomaColor;
const purchaseColor = bakiColor;
const reportColor = Color(
  0xFF7C3AED,
); // বেগুনি — পাওনা/দেনার রঙের সাথে না মিশতে
const expenseColor = Color(0xFFEA580C); // কমলা — সাধারণ (ক্যাটেগরি) ব্যয়

/// অ্যাপ-জোড়া থিম — Material 3 Expressive।
///
/// সব বাটন, FAB আর আইকন বাটন Expressive ভ্যারিয়েন্টে (গোল পিল আকার, চাপলে
/// একটু চৌকো হয়ে যায়), ২০২৫-এর টাইপোগ্রাফি, বড় কোণার কার্ড আর শিট। কোনো
/// স্ক্রিনে আলাদা করে রঙ/আকার না দিয়ে এখানকার মান ব্যবহার করুন — তাহলে সব
/// জায়গায় একই রকম দেখায়।
ThemeData buildTheme(Brightness brightness) {
  final light = brightness == Brightness.light;
  final accent = light ? brand : brandDark;
  final cs = ColorScheme.fromSeed(
    seedColor: brand,
    brightness: brightness,
  ).copyWith(primary: accent);

  // হালকা ধূসর পটভূমির ওপর সাদা কার্ড — Android-এর নিজের সেটিংস অ্যাপের মতো
  // স্তর, তাই কার্ডে আলাদা বর্ডার লাগে না।
  final background = light ? cs.surfaceContainerLow : cs.surface;
  final cardColor = light ? cs.surfaceContainerLowest : cs.surfaceContainer;
  final fieldColor = light
      ? cs.surfaceContainerHigh
      : cs.surfaceContainerHighest;

  const expressive = StyleVariant.material3Expressive;
  const buttonText = TextStyle(
    fontFamily: appFont,
    fontSize: FontSize.body,
    fontWeight: FontWeight.w600,
  );
  // ফর্মের মূল বাটন পুরো চওড়া, আঙুলে চাপার মতো উঁচু। সাবধান: Row-এর ভেতরে
  // Expanded ছাড়া FilledButton/OutlinedButton বসালে অসীম চওড়া চেয়ে লেআউট
  // ভেঙে পুরো পাতা ফাঁকা হয় — সেখানে style-এ minimumSize: Size(64, 40) দিন
  // (যেমন প্রোফাইল হেডারের লগইন বাটন)।
  const primaryButtonSize = Size.fromHeight(56);

  OutlineInputBorder field(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: AppRadius.all(AppRadius.lg),
        borderSide: color == Colors.transparent
            ? BorderSide.none
            : BorderSide(color: color, width: width),
      );

  return ThemeData(
    useMaterial3: true,
    fontFamily: appFont,
    colorScheme: cs,
    typography: Typography.material2025(colorScheme: cs),
    scaffoldBackgroundColor: background,
    canvasColor: background,
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {TargetPlatform.android: FadeForwardsPageTransitionsBuilder()},
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: background,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleSpacing: Space.page,
      titleTextStyle: TextStyle(
        fontFamily: appFont,
        fontSize: FontSize.headline,
        fontWeight: FontWeight.w700,
        color: cs.onSurface,
      ),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: cardColor,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: AppRadius.all(AppRadius.xl)),
    ),
    listTileTheme: ListTileThemeData(
      iconColor: cs.onSurfaceVariant,
      contentPadding: const EdgeInsets.symmetric(horizontal: Space.lg),
      minVerticalPadding: Space.md,
      shape: RoundedRectangleBorder(borderRadius: AppRadius.all(AppRadius.lg)),
      titleTextStyle: TextStyle(
        fontFamily: appFont,
        fontSize: FontSize.body,
        fontWeight: FontWeight.w600,
        color: cs.onSurface,
      ),
      subtitleTextStyle: TextStyle(
        fontFamily: appFont,
        fontSize: FontSize.small,
        color: cs.onSurfaceVariant,
      ),
    ),
    dividerTheme: DividerThemeData(
      color: cs.outlineVariant.withValues(alpha: .6),
      space: 1,
      thickness: 1,
    ),
    iconTheme: IconThemeData(color: cs.onSurfaceVariant, size: 24),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: fieldColor,
      prefixIconColor: cs.onSurfaceVariant,
      suffixIconColor: cs.onSurfaceVariant,
      // সব ঘর এক উচ্চতা, এক মাপের লেখা; সামনে সবসময় আইকন (টাকার ঘরে AppIcons.amount)।
      // টাকার ঘরের লেখা মোটা হলেও hint সাধারণ থাকে।
      hintStyle: TextStyle(
        fontFamily: appFont,
        fontSize: FontSize.body,
        fontWeight: FontWeight.w400,
        color: cs.onSurfaceVariant,
      ),
      labelStyle: TextStyle(
        fontFamily: appFont,
        fontSize: FontSize.body,
        color: cs.onSurfaceVariant,
      ),
      prefixIconConstraints: const BoxConstraints(minWidth: 48, minHeight: 48),
      suffixIconConstraints: const BoxConstraints(minWidth: 48, minHeight: 48),
      constraints: const BoxConstraints(minHeight: 56),
      border: field(Colors.transparent),
      enabledBorder: field(Colors.transparent),
      focusedBorder: field(cs.primary, 2),
      errorBorder: field(cs.error),
      focusedErrorBorder: field(cs.error, 2),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: Space.lg,
        vertical: Space.lg,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      variant: expressive,
      style: FilledButton.styleFrom(
        sizeVariant: ButtonSizeVariant.medium,
        minimumSize: primaryButtonSize,
        textStyle: buttonText,
      ),
    ),
    // বাতিল/মুছুন — পাশের ভরাট বাটনের সমান মাপ ও আকৃতি, শুধু আউটলাইন
    outlinedButtonTheme: OutlinedButtonThemeData(
      variant: expressive,
      style: OutlinedButton.styleFrom(
        sizeVariant: ButtonSizeVariant.medium,
        minimumSize: primaryButtonSize,
        textStyle: buttonText,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      variant: expressive,
      style: TextButton.styleFrom(textStyle: buttonText),
    ),
    elevatedButtonTheme: const ElevatedButtonThemeData(variant: expressive),
    iconButtonTheme: const IconButtonThemeData(variant: expressive),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      variant: expressive,
      backgroundColor: cs.primary,
      foregroundColor: cs.onPrimary,
      extendedTextStyle: buttonText,
    ),
    chipTheme: ChipThemeData(
      shape: RoundedRectangleBorder(borderRadius: AppRadius.all(AppRadius.sm)),
      side: BorderSide(color: cs.outlineVariant),
      backgroundColor: cardColor,
      selectedColor: cs.secondaryContainer,
      checkmarkColor: cs.onSecondaryContainer,
      labelStyle: TextStyle(
        fontFamily: appFont,
        fontSize: FontSize.small,
        color: cs.onSurface,
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        selectedBackgroundColor: cs.secondaryContainer,
        selectedForegroundColor: cs.onSecondaryContainer,
        textStyle: const TextStyle(
          fontFamily: appFont,
          fontSize: FontSize.small,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      showDragHandle: true,
      backgroundColor: cs.surfaceContainerLow,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.x2l),
        ),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: cs.surfaceContainerHigh,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: AppRadius.all(AppRadius.x2l)),
      titleTextStyle: TextStyle(
        fontFamily: appFont,
        fontSize: FontSize.headline,
        fontWeight: FontWeight.w700,
        color: cs.onSurface,
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: AppRadius.all(AppRadius.md)),
      contentTextStyle: TextStyle(
        fontFamily: appFont,
        fontSize: FontSize.body,
        color: cs.onInverseSurface,
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: cs.surfaceContainer,
      indicatorColor: cs.primaryContainer,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      height: 76,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(
          size: 24,
          color: s.contains(WidgetState.selected)
              ? cs.onPrimaryContainer
              : cs.onSurfaceVariant,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => TextStyle(
          fontFamily: appFont,
          fontSize: FontSize.small,
          fontWeight: s.contains(WidgetState.selected)
              ? FontWeight.w700
              : FontWeight.w400,
          color: s.contains(WidgetState.selected)
              ? cs.onSurface
              : cs.onSurfaceVariant,
        ),
      ),
    ),
  );
}
