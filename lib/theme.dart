import 'package:flutter/material.dart';

/// Uygulamanın renk, yazı ve hareket ayarları tek yerde.
class AppColors {
  static const forest = Color(0xFF234823); // ana yazı ve birincil buton
  static const leaf = Color(
    0xFF3F7A33,
  ); // halka, ikon ve bağlantı yeşili (forest ailesinden)
  static const fog = Color(0xFFE7EDDE); // sayfa arka planı (adaçayı yeşili)
  static const mist = Color(
    0xFFC5DFAA,
  ); // açık yeşil yüzey: seçili sekme, "Bugün" çipi, 3D disk
  static const ink = Color(0xFF303030); // ikincil koyu yazı
  static const surface = Colors.white;
  static const muted = Color(0xFF5E6E55);

  /// Sulama her yerde bu mavi
  static const water = Color(0xFF1B64C8);
  static const waterSoft = Color(0xFFDCE8F8);

  /// Gübreleme her yerde bu sarı
  static const fertilize = Color(0xFFF9CF5D);
  static const fertilizeSoft = Color(0xFFFBEFC8);

  /// Gübre görev satırındaki ikon dairesi (hardal)
  static const fertilizeCircle = Color(0xFFE3B766);

  static const danger = Color(0xFFC23B32);
  static const dangerSoft = Color(0xFFF8E0DD);
}

class AppText {
  static const display = 'Figtree';
  static const body = 'Figtree';

  // Başlıklar ağır değil: 600, sıkı satır yüksekliği (getplanta.com ölçümü 500/1.0)
  static const hero = TextStyle(
    fontFamily: display,
    fontWeight: FontWeight.w600,
    fontSize: 46,
    height: 1.05,
    letterSpacing: -0.5,
    color: AppColors.forest,
  );
  static const h1 = TextStyle(
    fontFamily: display,
    fontWeight: FontWeight.w600,
    fontSize: 30,
    height: 1.05,
    letterSpacing: -0.5,
    color: AppColors.forest,
  );
  static const h2 = TextStyle(
    fontFamily: display,
    fontWeight: FontWeight.w600,
    fontSize: 21,
    height: 1.1,
    letterSpacing: -0.5,
    color: AppColors.forest,
  );
}

/// Hareket süreleri ve eğrileri
class Motion {
  static const easeOut = Cubic(0.23, 1, 0.32, 1);
  static const easeInOut = Cubic(0.77, 0, 0.175, 1);

  /// Renk ve arka plan geçişleri: 150ms, Cubic(0.4, 0, 0.2, 1) (getplanta.com ölçümü)
  static const standard = Cubic(0.4, 0, 0.2, 1);
  static const color = Duration(milliseconds: 150);
  static const press = Duration(milliseconds: 140);
  static const fast = Duration(milliseconds: 220);
  static const enter = Duration(milliseconds: 560);

  /// Sistemde "hareketi azalt" açıksa true
  static bool reduced(BuildContext context) =>
      MediaQuery.of(context).disableAnimations;
}

/// Sayfa geçişi: yeni sayfa sağdan hafifçe kayarak ve belirerek gelir,
/// alttaki sayfa biraz sola çekilip söner. Hareket azaltılmışsa yalnızca solma.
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
    final reduce = Motion.reduced(context);
    final inCurve = CurvedAnimation(
      parent: animation,
      curve: Motion.easeOut,
      reverseCurve: Curves.easeIn,
    );
    final outCurve = CurvedAnimation(
      parent: secondaryAnimation,
      curve: Motion.easeOut,
    );
    if (reduce) return FadeTransition(opacity: inCurve, child: child);
    return SlideTransition(
      position: Tween(
        begin: Offset.zero,
        end: const Offset(-0.06, 0),
      ).animate(outCurve),
      child: FadeTransition(
        opacity: Tween(begin: 1.0, end: 0.55).animate(outCurve),
        child: SlideTransition(
          position: Tween(
            begin: const Offset(0.12, 0),
            end: Offset.zero,
          ).animate(inCurve),
          child: FadeTransition(opacity: inCurve, child: child),
        ),
      ),
    );
  }
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.leaf,
    primary: AppColors.forest,
    onPrimary: Colors.white,
    secondary: AppColors.water,
    surface: AppColors.surface,
    error: AppColors.danger,
  );
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: AppText.body,
  );
  const radius = BorderRadius.all(Radius.circular(12));
  return base.copyWith(
    scaffoldBackgroundColor: AppColors.fog,
    textTheme: base.textTheme.apply(
      bodyColor: AppColors.forest,
      displayColor: AppColors.forest,
    ),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.iOS: SoftPageTransitionsBuilder(),
        TargetPlatform.android: SoftPageTransitionsBuilder(),
      },
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.fog,
      surfaceTintColor: Colors.transparent,
      foregroundColor: AppColors.forest,
      elevation: 0,
      titleTextStyle: TextStyle(
        fontFamily: AppText.display,
        fontWeight: FontWeight.w600,
        fontSize: 20,
        letterSpacing: -0.5,
        color: AppColors.forest,
      ),
    ),
    inputDecorationTheme: const InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      labelStyle: TextStyle(
        color: AppColors.muted,
        fontWeight: FontWeight.w500,
      ),
      floatingLabelStyle: TextStyle(
        color: AppColors.forest,
        fontWeight: FontWeight.w600,
      ),
      border: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: Color(0x1F234823)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: AppColors.forest, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: AppColors.danger),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: AppColors.danger, width: 2),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.forest,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(56),
        shape: const StadiumBorder(),
        textStyle: const TextStyle(
          fontFamily: AppText.body,
          fontWeight: FontWeight.w600,
          fontSize: 16,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.forest,
        minimumSize: const Size.fromHeight(56),
        shape: const StadiumBorder(),
        side: const BorderSide(color: Color(0x33234823)),
        textStyle: const TextStyle(
          fontFamily: AppText.body,
          fontWeight: FontWeight.w600,
          fontSize: 16,
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.forest,
        minimumSize: const Size(44, 44),
        textStyle: const TextStyle(
          fontFamily: AppText.body,
          fontWeight: FontWeight.w700,
          fontSize: 15,
        ),
      ),
    ),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.forest,
      contentTextStyle: TextStyle(
        fontFamily: AppText.body,
        color: Colors.white,
        fontWeight: FontWeight.w500,
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: AppColors.mist,
      surfaceTintColor: Colors.transparent,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => TextStyle(
          fontFamily: AppText.body,
          fontSize: 12,
          fontWeight: s.contains(WidgetState.selected)
              ? FontWeight.w700
              : FontWeight.w500,
          color: AppColors.forest,
        ),
      ),
    ),
  );
}

/// Kart gölgesi: 0 10 15 -3 ve 0 4 6 -4, siyah %10 (getplanta.com ölçümü)
const List<BoxShadow> cardShadow = [
  BoxShadow(
    color: Color(0x1A000000),
    blurRadius: 15,
    spreadRadius: -3,
    offset: Offset(0, 10),
  ),
  BoxShadow(
    color: Color(0x1A000000),
    blurRadius: 6,
    spreadRadius: -4,
    offset: Offset(0, 4),
  ),
];

/// Görselin üstündeki bilgi çiplerinin gölgesi: 0 20 25 -5 ve 0 8 10 -6, siyah %10
const List<BoxShadow> chipShadow = [
  BoxShadow(
    color: Color(0x1A000000),
    blurRadius: 25,
    spreadRadius: -5,
    offset: Offset(0, 20),
  ),
  BoxShadow(
    color: Color(0x1A000000),
    blurRadius: 10,
    spreadRadius: -6,
    offset: Offset(0, 8),
  ),
];

const _months = [
  'Ocak',
  'Şubat',
  'Mart',
  'Nisan',
  'Mayıs',
  'Haziran',
  'Temmuz',
  'Ağustos',
  'Eylül',
  'Ekim',
  'Kasım',
  'Aralık',
];

/// 7 Aralık 2026
String trDate(DateTime d) => '${d.day} ${_months[d.month - 1]} ${d.year}';

/// 7 Aralık, 14:05
String trDateTime(DateTime d) =>
    '${d.day} ${_months[d.month - 1]}, ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
