/// 🔖 حجز استديو لمستأجر بعربون (أسامة، 29 ديسمبر 2026): العربون بيدخل الرصيد يوم ما بيتاخد (adj k:'book')،
/// ولما العقد يتسجّل بيتشال لأن أول دفعة بتتسجل كاملة والعربون جزء منها — فمايتحسبش مرتين.
import 'js.dart';

class Book {
  static List<Obj> of(Obj S, Obj u) => [for (final a in objs(S['adj'])) if (a['k'] == 'book' && a['u'] == u['id']) a];
  static double sum(Obj S, Obj u) => of(S, u).fold(0.0, (s, a) => s + n0(a['a']));
  static String name(Obj S, Obj u) => of(S, u).map((a) => str(a['n'])).where((x) => x.isNotEmpty).firstOrNull ?? '';
  static List<dynamic> _l(Obj S) => S['adj'] is List ? S['adj'] as List : (S['adj'] = <dynamic>[]);
  static Obj add(Obj S, Obj u, {required String id, required String who, required double a, required String d, required String today, required int now}) {
    final x = <String, dynamic>{'id': id, 'at': d.isNotEmpty && d != today ? pd(d).millisecondsSinceEpoch + 12 * 3600000 : now, 'a': a == a.roundToDouble() ? a.toInt() : a, 'k': 'book', 'g': str(u['g']), 'u': u['id'], 'n': who, 'w': '🔖 عربون حجز ${str(u['name'])}${who.isEmpty ? '' : ' — $who'}'};
    _l(S).add(x); return x;
  }
  /// اتلغى: رجّعت العربون (بيتشال من الرصيد) أو فضل معاك
  static void cancel(Obj S, Obj u, {required bool refund}) {
    if (refund) { _rm(S, u); return; }
    for (final a in of(S, u)) { a['k'] = 'bookk'; a['w'] = '${str(a['w'])} (الحجز اتلغى والعربون فضل معاك)'; }
  }
  // objs() بترجع غلاف جديد لكل صف، فـ remove(a) مابتلاقيهوش — بنشيل بالشرط
  static void _rm(Obj S, Obj u) => _l(S).removeWhere((x) => x is Map && x['k'] == 'book' && x['u'] == u['id']);
  /// العقد اتسجّل وأول دفعة اتحسبت كاملة
  static void use(Obj S, Obj u) => _rm(S, u);
}
