/// 📢 الأبديت — نفس ملف upd.json / upd_f.json اللي بنيان القديم بيعمله باك أب في الريبو (الأحدث at يكسب)
import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:image/image.dart' as im;
import 'package:shared_preferences/shared_preferences.dart';
import 'js.dart';
import 'store.dart';

class Upd {
  static const FL = [['G', 'أرضي', 'G FLOOR'], ['1', 'أول', '1ST FLOOR'], ['2', 'تاني', '2ND FLOOR'], ['3', 'تالت', '3RD FLOOR'], ['R', 'روف', 'ROOF']];
  static const TY = [['st', 'استديو', 'STUDIO'], ['1bk', 'غرفة وصالة', '1 BHK'], ['2bk', 'غرفتين وصالة', '2 BHK'], ['1bk2b', 'غرفة وصالة وحمامين', '1 BHK + 2 BATH'], ['2bk2b', 'غرفتين وصالة وحمامين', '2 BHK + 2 BATH'], ['x', 'نوع تاني (اكتبه)', '']];
  static String lab(List<List<String>> L, dynamic k, int i) => L.where((x) => x[0] == '$k').map((x) => x[i]).firstOrNull ?? '';
  static String file(String mode) => mode == 'f' ? 'upd_f-n.json' : 'upd-n.json'; // بنيان الجديد: ملفات لوحدها بعيد عن القديم
  static Map<String, dynamic> blank() => {'title': 'AL SHAMKHA SOUTH', 'phone': '0528091984', 'fee': 500, 'dep': '1 Month (Cheque)', 'group': '', 'notes': '', 'hideBooked': false, 'at': 0, 'villas': <dynamic>[]};

  static Map<String, String> _h() => {'Authorization': 'Bearer ${Store.I.cfg['token']}', 'Accept': 'application/vnd.github+json', 'X-GitHub-Api-Version': '2022-11-28'};
  static Uri _u(String mode, {bool t = false}) => Uri.parse('https://api.github.com/repos/${Store.I.cfg['repo']}/contents/${file(mode)}${t ? '?t=${DateTime.now().millisecondsSinceEpoch}' : ''}');

  static Future<Map<String, dynamic>> local(String mode) async { final p = await SharedPreferences.getInstance(); final s = p.getString('bny_upd_$mode'); if (s != null) { try { return jsonDecode(s) as Map<String, dynamic>; } catch (_) {} } return blank(); }
  static Future<void> _keep(String mode, Map d) async { final p = await SharedPreferences.getInstance(); await p.setString('bny_upd_$mode', jsonOut(d)); }

  /// محتوى الملف — جيت هاب بيرجّع content فاضي لو الملف عدّى 1 ميجا (صور فلل كتير) فبنجيبه خام
  static Future<Map<String, dynamic>> _body(String mode, Map j) async {
    final c = str(j['content']).replaceAll('\n', '');
    if (c.isNotEmpty) return jsonDecode(utf8.decode(base64.decode(c))) as Map<String, dynamic>;
    final r = await http.get(_u(mode, t: true), headers: {..._h(), 'Accept': 'application/vnd.github.raw+json'}).timeout(const Duration(seconds: 30));
    return jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
  }

  /// بيجيب من الريبو لو أحدث
  static Future<Map<String, dynamic>> pull(String mode) async {
    var d = await local(mode);
    if (!Store.I.linked) return d;
    try {
      final r = await http.get(_u(mode, t: true), headers: _h()).timeout(const Duration(seconds: 20));
      if (r.statusCode == 200) {
        final j = jsonDecode(r.body); final x = await _body(mode, j);
        if (n0(x['at']) > n0(d['at'])) { d = x; await _keep(mode, d); }
      } else if (r.statusCode == 404 && n0(d['at']) > 0) { await save(mode, d); }
    } catch (_) {}
    return d;
  }

  static Future<bool> save(String mode, Map<String, dynamic> d) async {
    final prev = n0(d['at']); d['at'] = DateTime.now().millisecondsSinceEpoch; await _keep(mode, d);
    if (!Store.I.linked) return false;
    try {
      String? sha; final g = await http.get(_u(mode, t: true), headers: _h()).timeout(const Duration(seconds: 20));
      if (g.statusCode == 200) {
        final j = jsonDecode(g.body); sha = str(j['sha']);
        // حماية: لو النسخة اللي في الريبو اتعدلت بعد ما فتحنا (من القديم) منكتبش فوقها
        final x = await _body(mode, j);
        if (n0(x['at']) > prev) return false;
      } else if (g.statusCode != 404) { return false; }
      final r = await http.put(_u(mode), headers: _h(), body: jsonEncode({'message': '📢 update list (Flutter)', 'content': base64.encode(utf8.encode(jsonOut(d))), if (sha != null && sha.isNotEmpty) 'sha': sha})).timeout(const Duration(seconds: 25));
      return r.statusCode == 200 || r.statusCode == 201;
    } catch (_) { return false; }
  }

  static String typeEn(Map a) => '${truthy(a['furn']) ? 'FURNISHED ' : ''}${a['type'] == 'x' ? str(a['tx']).toUpperCase() : lab(TY, a['type'], 2)}';
  static String typeAr(Map a) => a['type'] == 'x' ? str(a['tx']) : lab(TY, a['type'], 1);
  static String nf(dynamic v) { final x = double.tryParse(str(v).replaceAll(RegExp(r'[^\d.]'), '')) ?? 0; if (x == 0) return ''; return x.round().toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ','); }
  static Map<String, dynamic> PM(Map d) => {'m': truthy(d['pm']) ? str(d['pm']) : 'range', 'n': n0(d['pn']) != 0 ? n0(d['pn']).toInt() : 3, 'mo': d['showMo'] != false};
  /// أعمدة الأسعار (cols)
  static List<Map<String, dynamic>> cols(Map d) {
    final c = PM(d); final o = <Map<String, dynamic>>[]; final nn = c['n'] as int;
    if (c['m'] == 'sep') { for (var i = 1; i <= nn; i++) { final k = i; o.add({'h': i == 1 ? '1 PAYMENT' : '$i PAYMENTS', 'v': (Map a) => truthy(a['p$k']) ? a['p$k'] : (k == 1 ? a['price'] : 0)}); } }
    else { o.add({'h': c['m'] == 'single' ? (nn == 1 ? '1 PAYMENT' : '$nn PAYMENTS') : '1 – $nn PAYMENTS', 'v': (Map a) => truthy(a['price']) ? a['price'] : a['p1']}); }
    if (c['mo'] == true) o.add({'h': 'MONTHLY', 'v': (Map a) => a['mo'], 'mo': 1});
    return o;
  }
  /// الجدول البسيط هو الشكل الافتراضي
  static String tpl(Map d) => 'tb'; // الشكل الكبير اتشال
  /// الوصف في الجدول البسيط: اللي اتكتب، أو النوع + الدور (مثال: Furnished Studio – Ground F)
  static String tbDesc(Map a) {
    final t = str(a['desc']).trim(); if (t.isNotEmpty) return t;
    const fl = {'G': 'Ground Floor', '1': '1st Floor', '2': '2nd Floor', '3': '3rd Floor', 'R': 'Roof'};
    final ty = (a['type'] == 'x' ? str(a['tx']).toUpperCase() : lab(TY, a['type'], 2)).toLowerCase().split(' ').map((w) => w.isEmpty ? w : (w == 'bhk' ? 'BHK' : w[0].toUpperCase() + w.substring(1))).join(' ');
    final f = fl['${a['floor']}'] ?? '';
    return f.isEmpty ? ty : '$ty – $f';
  }
  /// 🗄 الأرشيف (arc) جوه نفس ملف الأبديت — فبيتزامن معاه. {at, v} فيلا كاملة أو {at, a, v} شقة + بيانات فيلتها
  static List _arc(Map d) => (d['arc'] is List) ? d['arc'] as List : (d['arc'] = <dynamic>[]);
  static void arcVilla(Map d, Map v) { (d['villas'] as List).remove(v); _arc(d).insert(0, <String, dynamic>{'at': DateTime.now().millisecondsSinceEpoch, 'v': v}); }
  static void arcUnit(Map d, Map v, Map a) {
    (v['units'] as List).remove(a);
    _arc(d).insert(0, <String, dynamic>{'at': DateTime.now().millisecondsSinceEpoch, 'a': a, 'v': <String, dynamic>{for (final k in ['id', 'name', 'zone', 'vno', 'area', 'loc', 'note']) if (v[k] != null) k: v[k]}});
  }
  /// بيرجّع: الفيلا لأول القايمة، والشقة لفيلتها (ولو فيلتها في الأرشيف أو اتمسحت بتتعمل من بياناتها)
  static void arcBack(Map d, Map e) {
    _arc(d).remove(e);
    final V = (d['villas'] is List) ? d['villas'] as List : (d['villas'] = <dynamic>[]);
    final v = e['v'] as Map, a = e['a'];
    final have = V.cast<Map>().where((x) => x['id'] == v['id']).firstOrNull;
    final us = a == null ? lst(v['units']) : [a];
    if (have == null) { V.insert(0, a == null ? v : <String, dynamic>{...v, 'units': <dynamic>[a]}); return; }
    final L = (have['units'] is List) ? have['units'] as List : (have['units'] = <dynamic>[]);
    for (final u in us) { if (!L.any((x) => (x as Map)['id'] == (u as Map)['id'])) L.add(u); }
    if (have['img'] == null && v['img'] != null) have['img'] = v['img'];
    L.sort((x, y) { final p = int.tryParse('${(x as Map)['no']}') ?? 999, q = int.tryParse('${(y as Map)['no']}') ?? 999; return p.compareTo(q); });
  }
  /// 🏢 جدول الشقق الفاضية: النوع لوحده (الدور ليه خانة لوحده) — لو الوصف مكتوب بنشيل منه الدور
  static String floorEn(dynamic f) => const {'G': 'Ground', '1': '1st', '2': '2nd', '3': '3rd', 'R': 'Roof'}['$f'] ?? '—';
  static String tbType(Map a) {
    final t = str(a['desc']).trim();
    if (t.isNotEmpty) return t.replaceFirst(RegExp(r'\s*[–·-]\s*(ground|1st|2nd|3rd|roof)(\s*(floor|f))?\s*$', caseSensitive: false), '');
    if (a['type'] == 'x') return str(a['tx']).trim();
    return const {'st': 'Studio', '1bk': '1 BHK', '2bk': '2 BHK', '1bk2b': '1 BHK · 2 Bathrooms', '2bk2b': '2 BHK · 2 Bathrooms'}['${a['type']}'] ?? '';
  }
  static bool shown(Map d, Map a) => !truthy(a['hide']) && !(truthy(d['hideBooked']) && truthy(a['booked']));
  static List<Map<String, String>> phl(Map d) { final N = lst(d['phnm']); return [d['phone'], ...lst(d['phones'])].indexed.map((e) => {'p': str(e.$2).replaceAll('​', '').trim(), 'n': e.$1 < N.length ? str(N[e.$1]).trim() : ''}).where((x) => x['p']!.isNotEmpty).toList(); }

  /// رقم الفيلا (العمود الشمال): المكتوب، أو آخر رقم في الاسم
  static String vNo(Map v) { final t = str(v['vno']).trim(); if (t.isNotEmpty) return t; return RegExp(r'\d+').allMatches(str(v['name'])).map((m) => m.group(0)!).lastOrNull ?? ''; }
  /// اسم الفيلا في الشريط الأخضر — من غير الرقم اللي في الآخر (الرقم ليه عمود لوحده)
  static String vName(Map v) { final n = str(v['name']).trim(); final x = n.replaceFirst(RegExp(r'[\s\-–#]*(?:no\.?\s*)?\d+\s*$', caseSensitive: false), '').trim(); return x.isEmpty ? n : x; }
  /// 🖼 صورة الفيلا (JPEG صغيرة base64 جوه نفس الملف) — متخزنة مؤقتاً علشان ماتتفكّش مع كل رسمة
  static final _phc = <String, Uint8List>{};
  static Uint8List? photo(Map v) { final s = str(v['img']); if (s.isEmpty) return null; try { return _phc[s] ??= base64Decode(s); } catch (_) { return null; } }

  /// بيعدل الصورة ويقصّها على مقاس مكانها ويصغّرها (JPEG) — null = مش صورة مدعومة
  static String? shrink(Uint8List b) {
    try {
      final x = im.decodeImage(b); if (x == null) return null;
      final o = im.bakeOrientation(x); const r = 236 / 148;
      final w = o.width / o.height > r ? (o.height * r).round() : o.width, h = o.width / o.height > r ? o.height : (o.width / r).round();
      final c = im.copyCrop(o, x: (o.width - w) ~/ 2, y: (o.height - h) ~/ 2, width: w, height: h);
      return base64Encode(im.encodeJpg(c.width > 900 ? im.copyResize(c, width: 900, interpolation: im.Interpolation.average) : c, quality: 78));
    } catch (_) { return null; }
  }

  /// نص الواتساب (txt) — نفس القديم
  static String txt(Map d) {
    final now = DateTime.now(); final o = <String>['🏠 *${str(d['title'])}* — AVAILABLE NOW', '🗓 ${now.day.toString().padLeft(2, '0')}/${now.month.toString().padLeft(2, '0')}/${now.year}', ''];
    for (final v in objs(d['villas'])) {
      final L = objs(v['units']).where((a) => shown(d, a)).toList(); if (L.isEmpty) continue;
      o.add('🏡 *${str(v['name'])}*${truthy(v['area']) ? ' — ${v['area']}' : ''}'); if (truthy(v['note'])) o.add('📝 ${v['note']}'); if (truthy(v['loc'])) o.add('📍 ${v['loc']}');
      for (final a in L) {
        final parts = [lab(FL, a['floor'], 2), if (truthy(a['no'])) 'Flat ${a['no']}', typeEn(a)].where((x) => x.isNotEmpty).join(' | ');
        final pr = truthy(a['booked']) ? '❌ BOOKED' : cols(d).where((x) => truthy((x['v'] as Function)(a))).map((x) => '${x['mo'] == 1 ? 'Monthly' : x['h']} ${nf((x['v'] as Function)(a))}').join(' / ');
        o.add('• $parts — $pr'); if (truthy(a['note'])) o.add('   📝 ${a['note']}');
      }
      o.add('');
    }
    o.add('📝 Contract fee: ${nf(d['fee'])} AED'); o.add('🔐 Security deposit: ${str(d['dep'])}'); if (truthy(d['notes'])) o.add(str(d['notes']));
    o.add('📞 ${phl(d).map((x) => '${x['n']!.isNotEmpty ? '${x['n']}: ' : ''}${x['p']}').join(' / ')}');
    return o.join('\n');
  }
  static String uid() { final r = DateTime.now().microsecondsSinceEpoch.toRadixString(36); return r.substring(r.length - 7); }
}
