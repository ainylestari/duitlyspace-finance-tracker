import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Palet comic: biru pastel dominan + outline navy tebal.
class C {
  static const bg = Color(0xFFCFE8FF);
  static const ink = Color(0xFF1B2440);
  static const sky = Color(0xFF8EC5FF);
  static const yellow = Color(0xFFFFE066);
  static const pink = Color(0xFFFFB3D1);
  static const mint = Color(0xFFA8EBCB);
  static const income = Color(0xFF1FA971);
  static const expense = Color(0xFFE5484D);
  static const muted = Color(0x991B2440);
}

const kBorder = 2.5;

const kPalette = [
  C.yellow, C.pink, C.sky, C.mint,
  Color(0xFFFFC48A), Color(0xFFC9B6FF), Color(0xFF9AE6E6), Color(0xFFFFA1A1),
];

/// Gaya judul ala komik.
TextStyle head(double size, {Color color = C.ink}) =>
    GoogleFonts.bangers(fontSize: size, color: color, letterSpacing: 1);

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: const Color(0xFF3D8BFD)).copyWith(
    primary: const Color(0xFF3D8BFD),
    onPrimary: Colors.white,
    secondary: C.yellow,
    onSecondary: C.ink,
    surface: Colors.white,
    onSurface: C.ink,
    outline: C.ink,
  );
  final base = ThemeData(useMaterial3: true, colorScheme: scheme);
  final text = GoogleFonts.fredokaTextTheme(base.textTheme)
      .apply(bodyColor: C.ink, displayColor: C.ink);

  OutlineInputBorder ob(double w) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: C.ink, width: w),
      );

  return base.copyWith(
    scaffoldBackgroundColor: C.bg,
    textTheme: text,
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      foregroundColor: C.ink,
      centerTitle: false,
      titleTextStyle: head(30),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: ob(2),
      enabledBorder: ob(2),
      focusedBorder: ob(3),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: Colors.white,
      selectedColor: C.yellow,
      side: const BorderSide(color: C.ink, width: 2),
      shape: const StadiumBorder(),
      showCheckmark: false,
      labelStyle: GoogleFonts.fredoka(fontWeight: FontWeight.w600, color: C.ink),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? C.yellow : Colors.white),
        foregroundColor: const WidgetStatePropertyAll(C.ink),
        side: const WidgetStatePropertyAll(BorderSide(color: C.ink, width: 2)),
        textStyle: WidgetStatePropertyAll(GoogleFonts.fredoka(fontWeight: FontWeight.w600)),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: C.yellow,
        foregroundColor: C.ink,
        elevation: 0,
        side: const BorderSide(color: C.ink, width: kBorder),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: head(20),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: C.ink,
        textStyle: GoogleFonts.fredoka(fontWeight: FontWeight.w700),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: C.yellow,
      foregroundColor: C.ink,
      elevation: 0,
      highlightElevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: C.ink, width: kBorder),
      ),
      extendedTextStyle: head(20),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      indicatorColor: C.yellow,
      indicatorShape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: C.ink, width: 2),
      ),
      labelTextStyle: WidgetStatePropertyAll(
          GoogleFonts.fredoka(fontSize: 12, fontWeight: FontWeight.w600, color: C.ink)),
      iconTheme: const WidgetStatePropertyAll(IconThemeData(color: C.ink)),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: C.ink,
      contentTextStyle: GoogleFonts.fredoka(color: Colors.white),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    dividerTheme: const DividerThemeData(color: C.ink, thickness: 1.5),
    switchTheme: const SwitchThemeData(
      trackOutlineColor: WidgetStatePropertyAll(C.ink),
      trackOutlineWidth: WidgetStatePropertyAll(2),
    ),
  );
}

// ---------- komponen komik ----------

/// Kartu dengan outline tebal + bayangan keras.
class ComicCard extends StatelessWidget {
  final Widget child;
  final Color color;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final double radius;
  final double shadow;

  const ComicCard({
    super.key,
    required this.child,
    this.color = Colors.white,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    this.radius = 18,
    this.shadow = 4,
  });

  @override
  Widget build(BuildContext context) {
    final box = Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: C.ink, width: kBorder),
        boxShadow: [BoxShadow(color: C.ink, offset: Offset(shadow, shadow))],
      ),
      child: child,
    );
    if (onTap == null) return box;
    return GestureDetector(behavior: HitTestBehavior.opaque, onTap: onTap, child: box);
  }
}

/// Label miring seperti stiker.
class Sticker extends StatelessWidget {
  final String text;
  final Color color;
  final double angle;
  const Sticker(this.text, this.color, {super.key, this.angle = -0.04});

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: angle,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: C.ink, width: 2),
        ),
        child: Text(text, style: head(16)),
      ),
    );
  }
}

class ComicIcon extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final Color color;
  const ComicIcon(this.icon, this.onTap, {super.key, this.color = Colors.white});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(color: C.ink, width: kBorder),
          boxShadow: const [BoxShadow(color: C.ink, offset: Offset(2, 2))],
        ),
        child: Icon(icon, color: C.ink),
      ),
    );
  }
}

class _Halftone extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const gap = 20.0;
    final pts = <Offset>[];
    var row = 0;
    for (double y = 8; y < size.height; y += gap) {
      final off = (row++ % 2) * gap / 2;
      for (double x = 8 + off; x < size.width; x += gap) {
        pts.add(Offset(x, y));
      }
    }
    canvas.drawPoints(
      ui.PointMode.points,
      pts,
      Paint()
        ..color = const Color(0x73FFFFFF)
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Scaffold dengan latar titik-titik halftone.
class ComicScaffold extends StatelessWidget {
  final PreferredSizeWidget? appBar;
  final Widget body;
  final Widget? fab;
  final Widget? bottom;
  const ComicScaffold({super.key, this.appBar, required this.body, this.fab, this.bottom});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: C.bg,
      appBar: appBar,
      floatingActionButton: fab,
      bottomNavigationBar: bottom,
      body: Stack(children: [
        Positioned.fill(child: RepaintBoundary(child: CustomPaint(painter: _Halftone()))),
        Positioned.fill(child: body),
      ]),
    );
  }
}

AppBar comicBar(String title, {List<Widget>? actions}) =>
    AppBar(title: Text(title), actions: actions);