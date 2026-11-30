import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../core/store.dart';
import '../core/js.dart';

/// 🎨 ألوان بنيان الجديدة: كحلي غامق + تيل (أخضر مزرق) + دهبي — هادية وفخمة ومريحة للعين
const kAc = Color(0xFF0F766E), kAcD = Color(0xFF115E59), kInk = Color(0xFF0F172A), kMuted = Color(0xFF64748B), kBg = Color(0xFFF4F6F9), kBd = Color(0xFFE6EAF0),
    kOk = Color(0xFF059669), kGreen = Color(0xFF047857), kRed = Color(0xFFDC2626), kTeal = Color(0xFF0D9488), kNavy = Color(0xFF14304A);
// أسماء قديمة لسه مستخدمة
const kPaper = kBg, kSand = Color(0xFFF1F5F9), kTerra = Color(0xFFD97706), kGold = Color(0xFFC08A2E);

/// ألوان الكروت (متناسقة مع بعض)
const kCC = [Color(0xFF0F766E), Color(0xFF4F46E5), Color(0xFFD97706), Color(0xFF0284C7), Color(0xFF7C3AED), Color(0xFFE11D48), Color(0xFF059669), Color(0xFF475569)];

ThemeData bunyanTheme() => ThemeData(
      useMaterial3: true,
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      fontFamily: 'Plex',
      colorScheme: ColorScheme.fromSeed(seedColor: kAc, primary: kAc, secondary: kTeal, surface: Colors.white, onSurface: kInk, outlineVariant: kBd),
      scaffoldBackgroundColor: kBg,
      textTheme: const TextTheme(bodyMedium: TextStyle(color: kInk, height: 1.45), bodySmall: TextStyle(color: kMuted), titleMedium: TextStyle(color: kInk, fontWeight: FontWeight.w700)),
      appBarTheme: const AppBarTheme(backgroundColor: Colors.white, shadowColor: Color(0x140F172A), foregroundColor: kInk, elevation: 0, scrolledUnderElevation: .5, centerTitle: false, surfaceTintColor: Colors.white, titleTextStyle: TextStyle(fontFamily: 'Plex', fontSize: 18, fontWeight: FontWeight.w800, color: kInk)),
      cardTheme: CardTheme(color: Colors.white, elevation: 0, margin: const EdgeInsets.symmetric(vertical: 4), shadowColor: Colors.transparent, surfaceTintColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: kBd))),
      listTileTheme: const ListTileThemeData(contentPadding: EdgeInsetsDirectional.fromSTEB(14, 2, 10, 2), minVerticalPadding: 10, horizontalTitleGap: 12, iconColor: kAc, titleTextStyle: TextStyle(fontFamily: 'Plex', fontSize: 15, fontWeight: FontWeight.w700, color: kInk), subtitleTextStyle: TextStyle(fontFamily: 'Plex', fontSize: 12.5, color: kMuted, height: 1.4)),
      filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(backgroundColor: kAc, foregroundColor: Colors.white, minimumSize: const Size(0, 44), padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), textStyle: const TextStyle(fontFamily: 'Plex', fontWeight: FontWeight.w700, fontSize: 14.5))),
      elevatedButtonTheme: ElevatedButtonThemeData(style: ElevatedButton.styleFrom(elevation: 0, backgroundColor: kAc, foregroundColor: Colors.white, minimumSize: const Size(0, 44), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), textStyle: const TextStyle(fontFamily: 'Plex', fontWeight: FontWeight.w700))),
      outlinedButtonTheme: OutlinedButtonThemeData(style: OutlinedButton.styleFrom(foregroundColor: kInk, backgroundColor: Colors.white, minimumSize: const Size(0, 40), padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8), side: const BorderSide(color: kBd), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), textStyle: const TextStyle(fontFamily: 'Plex', fontWeight: FontWeight.w700))),
      textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(foregroundColor: kAc, textStyle: const TextStyle(fontFamily: 'Plex', fontWeight: FontWeight.w700), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)))),
      segmentedButtonTheme: SegmentedButtonThemeData(style: ButtonStyle(side: const WidgetStatePropertyAll(BorderSide(color: kBd)), shape: WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))), textStyle: const WidgetStatePropertyAll(TextStyle(fontFamily: 'Plex', fontWeight: FontWeight.w700, fontSize: 13)))),
      floatingActionButtonTheme: FloatingActionButtonThemeData(backgroundColor: kAc, foregroundColor: Colors.white, elevation: 2, highlightElevation: 4, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), extendedSizeConstraints: const BoxConstraints.tightFor(height: 44), extendedPadding: const EdgeInsets.symmetric(horizontal: 16), extendedIconLabelSpacing: 6, iconSize: 20, extendedTextStyle: const TextStyle(fontFamily: 'Plex', fontWeight: FontWeight.w800, fontSize: 13.5)),
      inputDecorationTheme: InputDecorationTheme(filled: true, fillColor: Colors.white, isDense: true, contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12), labelStyle: const TextStyle(color: kMuted, fontWeight: FontWeight.w600), floatingLabelStyle: const TextStyle(color: kAc, fontWeight: FontWeight.w700), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: kBd)), enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: kBd)), focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: kAc, width: 1.6))),
      chipTheme: ChipThemeData(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(99)), side: const BorderSide(color: kBd), backgroundColor: Colors.white, selectedColor: kAc, checkmarkColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2), labelStyle: TextStyle(fontFamily: 'Plex', fontWeight: FontWeight.w700, fontSize: 13, color: WidgetStateColor.resolveWith((st) => st.contains(WidgetState.selected) ? Colors.white : kInk))),
      dividerTheme: const DividerThemeData(color: Color(0xFFEDF0F4), thickness: 1, space: 18),
      snackBarTheme: SnackBarThemeData(behavior: SnackBarBehavior.floating, backgroundColor: kInk, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), contentTextStyle: const TextStyle(fontFamily: 'Plex', color: Colors.white, fontWeight: FontWeight.w600)),
      dialogTheme: DialogTheme(backgroundColor: Colors.white, surfaceTintColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)), titleTextStyle: const TextStyle(fontFamily: 'Plex', fontSize: 17, fontWeight: FontWeight.w800, color: kInk)),
      bottomSheetTheme: const BottomSheetThemeData(backgroundColor: Colors.white, surfaceTintColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24)))),
      popupMenuTheme: PopupMenuThemeData(color: Colors.white, surfaceTintColor: Colors.white, elevation: 6, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: kAc),
      switchTheme: SwitchThemeData(thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Colors.white : null), trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? kAc : null)),
    );

/// 🧱 ظل الكروت الموحّد (خفيف جداً — الكارت بيبان من الحدود مش من الضل)
const kShadow = [BoxShadow(color: Color(0x0D0F172A), blurRadius: 12, offset: Offset(0, 3), spreadRadius: -2)];
/// لون قوي ومقروء من أي لون (أغمق شوية للنصوص)
Color deep(Color c) => Color.alphaBlend(Colors.black.withOpacity(.12), c);

/// 🔲 مربع أيقونة/إيموجي ملوّن خفيف — موحّد في كل التطبيق
class IcoBox extends StatelessWidget {
  final String? emoji; final IconData? icon; final Color c; final double size;
  const IcoBox({super.key, this.emoji, this.icon, this.c = kAc, this.size = 38});
  @override
  Widget build(BuildContext context) => Container(
        width: size, height: size, alignment: Alignment.center,
        decoration: BoxDecoration(color: c.withOpacity(.10), borderRadius: BorderRadius.circular(size * .32)),
        child: icon != null ? Icon(icon, size: size * .52, color: deep(c)) : Text(emoji ?? '', style: TextStyle(fontSize: size * .47)),
      );
}

/// 🃏 سطح أبيض موحّد (كارت)
class Surf extends StatelessWidget {
  final Widget child; final EdgeInsets pad; final Color? color; final Color? border; final VoidCallback? onTap; final double r;
  const Surf({super.key, required this.child, this.pad = const EdgeInsets.all(14), this.color, this.border, this.onTap, this.r = 18});
  @override
  Widget build(BuildContext context) {
    final box = Ink(decoration: BoxDecoration(color: color ?? Colors.white, borderRadius: BorderRadius.circular(r), border: Border.all(color: border ?? kBd), boxShadow: kShadow), child: Padding(padding: pad, child: child));
    return Material(color: Colors.transparent, child: onTap == null ? box : InkWell(borderRadius: BorderRadius.circular(r), onTap: onTap, child: box));
  }
}

final _nf = NumberFormat('#,##0', 'en');
/// زي $() في بنيان: رقم بالدرهم
String money(num v) { if (Priv.on) return '•••••'; final r = v.isNaN ? 0 : v.round(); return '${r < 0 ? '-' : ''}${_nf.format(r.abs())}'; }

/// 👁 رقم متغبّش: لما العين شغالة الأرقام بتبان ضبابة (الأرقام الحقيقية مش موجودة تحتها — مايتقريش حتى لو اتصوّر)
Widget pv(Widget w) => Priv.on ? ImageFiltered(imageFilter: ui.ImageFilter.blur(sigmaX: 5.5, sigmaY: 5.5, tileMode: TileMode.decal), child: w) : w;
Widget ptxt(String s, {TextStyle? style, int? maxLines, TextOverflow? overflow, TextAlign? textAlign}) =>
    Priv.on ? pv(Text(s.replaceAll(RegExp(r'\d'), '8'), style: style, maxLines: maxLines, overflow: overflow, textAlign: textAlign)) : Text(s, style: style, maxLines: maxLines, overflow: overflow, textAlign: textAlign);
String moneyRaw(num v) { final r = v.isNaN ? 0 : v.round(); return '${r < 0 ? '-' : ''}${_nf.format(r.abs())}'; }

/// 👁 العين: إخفاء الأرقام وأسماء الاستديوهات (زي القديم)
class Priv {
  static bool get on => Store.I.cfg['hide'] == true;
  /// اسم الاستديو
  static String un(dynamic name) => on ? '••••' : str(name);
  /// نص فيه أسماء استديوهات (زي التنبيهات)
  static String txt(String s) {
    if (!on) return s;
    var o = s; for (final u in objs(Store.I.S['units'])) { final n = str(u['name']); if (n.length > 1) o = o.replaceAll(n, '••••'); }
    return o.replaceAll(RegExp(r'\d[\d,]{2,}'), '•••');
  }
}
Color sign(num v) => v < 0 ? kRed : kGreen;

/// كارت بنيان: سطح أبيض نضيف + عنوان بنقطة ملوّنة (من غير شرايط تقيلة)
class BCard extends StatelessWidget {
  final Color c; final String? title; final Widget child; final EdgeInsets pad; final Widget? trailing;
  const BCard({super.key, this.c = const Color(0xFF2563EB), this.title, required this.child, this.pad = const EdgeInsets.fromLTRB(14, 12, 14, 14), this.trailing});
  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: kBd), boxShadow: kShadow),
        child: Padding(padding: pad, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (title != null) Padding(padding: const EdgeInsets.only(bottom: 10), child: Row(children: [
            Container(width: 8, height: 8, decoration: BoxDecoration(color: c, shape: BoxShape.circle)), const SizedBox(width: 8),
            Expanded(child: Text(title!, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5, color: kInk))),
            if (trailing != null) trailing!,
          ])),
          child,
        ])),
      );
}

/// مربع رقم (stat) — أبيض نضيف، الرقم كبير بلونه، ونقطة ملوّنة جنب العنوان
class BStat extends StatelessWidget {
  final String l; final double v; final String? sub; final Color? c; final String? text;
  /// لو موجود: الكارت بيتداس عليه ويفتح «الرقم ده جه منين» (🧮 زي القديم)
  final VoidCallback? onTap;
  const BStat(this.l, this.v, {super.key, this.sub, this.c, this.text, this.onTap});
  @override
  Widget build(BuildContext context) {
    final col = c ?? (v < 0 ? kRed : kOk);
    return Surf(
      onTap: onTap, r: 16, pad: const EdgeInsets.fromLTRB(12, 11, 12, 11),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(l, maxLines: 2, style: const TextStyle(color: kMuted, fontSize: 12, fontWeight: FontWeight.w700, height: 1.3))),
          if (onTap != null) const Icon(Icons.info_outline_rounded, size: 15, color: Color(0xFFA3ADBB)),
        ]),
        const SizedBox(height: 6),
        ptxt(text ?? moneyRaw(v), style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800, height: 1.1, color: deep(col), letterSpacing: -.2)),
        if (sub != null) Padding(padding: const EdgeInsets.only(top: 3), child: Text(sub!, style: const TextStyle(color: kMuted, fontSize: 11, height: 1.35))),
      ]),
    );
  }
}


/// 🔽 قسم بيتقفل ويتفتح — عشان الصفحة ماتبقاش زحمة (بيفتكر حالته طول ما التطبيق مفتوح)
class Fold extends StatefulWidget {
  final String t; final String? sub; final Widget child; final bool open; final Widget? action;
  const Fold(this.t, {super.key, required this.child, this.sub, this.open = false, this.action});
  static final _m = <String, bool>{};
  @override
  State<Fold> createState() => _FoldState();
}

class _FoldState extends State<Fold> {
  bool get o => Fold._m[widget.t] ?? widget.open;
  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.only(top: 10), child: Surf(pad: EdgeInsets.zero, r: 16, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        InkWell(borderRadius: BorderRadius.circular(16), onTap: () => setState(() => Fold._m[widget.t] = !o), child: Padding(padding: const EdgeInsets.fromLTRB(14, 12, 10, 12), child: Row(children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(widget.t, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5, color: kInk)),
            if (widget.sub != null) Text(widget.sub!, style: const TextStyle(fontSize: 12, color: kMuted)),
          ])),
          if (widget.action != null && o) widget.action!,
          AnimatedRotation(turns: o ? .5 : 0, duration: const Duration(milliseconds: 180), child: const Icon(Icons.expand_more_rounded, color: kMuted)),
        ]))),
        if (o) Padding(padding: const EdgeInsets.fromLTRB(12, 0, 12, 12), child: widget.child),
      ])));
}

/// زرار صغير شيك (أيقونة + كلمة) بدل الزراير العريضة
class MiniBtn extends StatelessWidget {
  final String t; final IconData i; final VoidCallback onTap; final Color c; final bool solid;
  const MiniBtn(this.t, this.i, this.onTap, {super.key, this.c = kAc, this.solid = false});
  @override
  Widget build(BuildContext context) => Material(color: solid ? c : c.withOpacity(.08), borderRadius: BorderRadius.circular(12), child: InkWell(
        borderRadius: BorderRadius.circular(12), onTap: onTap,
        child: Padding(padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 4), child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(i, size: 20, color: solid ? Colors.white : c),
          const SizedBox(height: 3),
          Text(t, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: solid ? Colors.white : c)),
        ])),
      ));
}
