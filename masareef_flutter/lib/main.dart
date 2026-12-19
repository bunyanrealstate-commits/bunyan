// مصاريف البيت — نسخة Flutter
// الرصيد + الفلوس اللي بتتضاف + المصاريف بالبنود، وربط موبايلين بكود سري متشفر، وتحديث لوحده.
import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const App());
}

/* ───────── الألوان ───────── */
const cPri = Color(0xFF5B4BDB);
const cPri2 = Color(0xFF8B5CF6);
const cPink = Color(0xFFEC4899);
const cGreen = Color(0xFF12B981);
const cRed = Color(0xFFEF4462);
const cBg = Color(0xFFF4F5FB);
const cInk = Color(0xFF1D2140);
const cMuted = Color(0xFF7B809D);
const cLine = Color(0xFFE8EAF3);

class App extends StatelessWidget {
  const App({super.key});
  @override
  Widget build(BuildContext context) {
    final base = ThemeData(useMaterial3: true, colorSchemeSeed: cPri, scaffoldBackgroundColor: cBg);
    return MaterialApp(
      title: 'مصاريف البيت',
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate, GlobalCupertinoLocalizations.delegate],
      theme: base.copyWith(textTheme: GoogleFonts.cairoTextTheme(base.textTheme).apply(bodyColor: cInk, displayColor: cInk)),
      home: const Home(),
    );
  }
}

/* ───────── البيانات ───────── */
class Cat {
  final String k, n, e;
  final Color c;
  final bool hidden;
  const Cat(this.k, this.n, this.e, this.c, {this.hidden = false});
  Map<String, dynamic> toJson() => {'k': k, 'n': n, 'e': e, 'c': '#${(c.value & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}'};
}

const defaultCats = <Cat>[
  Cat('food', 'أكل', '🍽️', Color(0xFFF97316)),
  Cat('drink', 'شرب', '🥤', Color(0xFF06B6D4)),
  Cat('groc', 'بقالة', '🛒', Color(0xFF22C55E)),
  Cat('market', 'سوق', '🧺', Color(0xFF84CC16)),
  Cat('net', 'نت', '📶', Color(0xFF6366F1)),
  Cat('mobile', 'رصيد موبايل', '📱', Color(0xFF8B5CF6)),
  Cat('elec', 'كهربا', '💡', Color(0xFFEAB308)),
  Cat('water', 'مية', '🚰', Color(0xFF0EA5E9), hidden: true),
  Cat('gas', 'غاز', '🔥', Color(0xFFEF4444)),
  Cat('deliv', 'توصيل', '🛵', Color(0xFFF43F5E), hidden: true),
  Cat('trans', 'مواصلات', '🚕', Color(0xFFFACC15)),
  Cat('fuel', 'بنزين', '⛽', Color(0xFF64748B), hidden: true),
  Cat('rent', 'إيجار', '🏠', Color(0xFFA855F7), hidden: true),
  Cat('health', 'علاج ودوا', '💊', Color(0xFF10B981)),
  Cat('clothes', 'لبس', '👕', Color(0xFFEC4899)),
  Cat('home', 'بيت ومنظفات', '🧽', Color(0xFF14B8A6), hidden: true),
  Cat('kids', 'عيال ومدارس', '🎒', Color(0xFF3B82F6)),
  Cat('out', 'خروج', '🎉', Color(0xFFD946EF)),
  Cat('gift', 'هدايا', '🎁', Color(0xFFF472B6)),
  Cat('fix', 'صيانة', '🔧', Color(0xFF78716C), hidden: true),
  Cat('subs', 'اشتراكات', '📺', Color(0xFF7C3AED), hidden: true),
  Cat('other', 'حاجات تانية', '📦', Color(0xFF94A3B8)),
];
const palette = [0xFFF97316, 0xFF06B6D4, 0xFF22C55E, 0xFF6366F1, 0xFFEC4899, 0xFFEAB308, 0xFF14B8A6, 0xFFA855F7, 0xFFEF4444, 0xFF3B82F6];

class Entry {
  String id, kind, date, note, cat;
  double amount;
  int ts, u;
  bool del;
  Entry({required this.id, this.kind = 'out', this.amount = 0, this.date = '', this.note = '', this.cat = '', this.ts = 0, this.u = 0, this.del = false});
  Map<String, dynamic> toJson() => del
      ? {'id': id, 'del': true, 'u': u}
      : {'id': id, 'kind': kind, 'amount': amount, 'date': date, 'note': note, 'ts': ts, 'u': u, if (kind == 'out') 'cat': cat};
}

final _idRe = RegExp(r'^[A-Za-z0-9_]{1,40}$');
final _dateRe = RegExp(r'^\d{4}-\d{2}-\d{2}$');
final _colRe = RegExp(r'^#[0-9a-fA-F]{6}$');

String _clean(dynamic v, int n) {
  final s = (v ?? '').toString().replaceAll(RegExp(r'[\u0000-\u001f]'), '');
  return s.length > n ? s.substring(0, n) : s;
}

/// أي بيانات جاية من بره بتتفحص الأول
Entry? cleanEntry(String id, dynamic r) {
  if (!_idRe.hasMatch(id) || r is! Map) return null;
  final u = num.tryParse('${r['u'] ?? 0}');
  if (u == null) return null;
  if (r['del'] == true) return Entry(id: id, del: true, u: u.toInt());
  final kind = r['kind'];
  if (kind != 'in' && kind != 'out') return null;
  final amount = num.tryParse('${r['amount']}');
  if (amount == null || amount <= 0 || amount > 1e10) return null;
  final date = '${r['date'] ?? ''}';
  if (!_dateRe.hasMatch(date)) return null;
  final cat = '${r['cat'] ?? ''}';
  return Entry(id: id, kind: kind, amount: amount.toDouble(), date: date, note: _clean(r['note'], 80), cat: kind == 'out' ? (_idRe.hasMatch(cat) ? cat : 'other') : '', ts: (num.tryParse('${r['ts']}') ?? u).toInt(), u: u.toInt());
}

Cat? cleanCat(dynamic c) {
  if (c is! Map) return null;
  final k = '${c['k'] ?? ''}';
  if (!_idRe.hasMatch(k) || !k.startsWith('c_')) return null;
  final n = _clean(c['n'], 20).trim();
  if (n.isEmpty) return null;
  final col = '${c['c'] ?? ''}';
  final e = _clean(c['e'], 4);
  return Cat(k, n, e.isEmpty ? '🏷️' : e, _colRe.hasMatch(col) ? Color(int.parse('FF${col.substring(1)}', radix: 16)) : const Color(0xFF94A3B8));
}

/* ───────── مساعدات ───────── */
String pad2(int n) => n.toString().padLeft(2, '0');
String dateKey(DateTime d) => '${d.year}-${pad2(d.month)}-${pad2(d.day)}';
String monthKey(DateTime d) => '${d.year}-${pad2(d.month)}';
const months = ['يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو', 'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'];
const days = ['الاتنين', 'التلات', 'الأربع', 'الخميس', 'الجمعة', 'السبت', 'الأحد']; // DateTime.weekday 1..7
String monthLabel(String mk) { final p = mk.split('-'); return '${months[int.parse(p[1]) - 1]} ${p[0]}'; }
String dayLabel(String dk) {
  final now = DateTime.now();
  if (dk == dateKey(now)) return 'النهارده';
  if (dk == dateKey(now.subtract(const Duration(days: 1)))) return 'امبارح';
  final p = dk.split('-').map(int.parse).toList();
  final d = DateTime(p[0], p[1], p[2]);
  return '${days[d.weekday - 1]} ${p[2]} ${months[p[1] - 1]}';
}

String fmt(num n) {
  final neg = n < 0;
  final v = n.abs();
  final whole = v.truncate();
  var frac = ((v - whole) * 100).round();
  var w = whole;
  if (frac == 100) { w += 1; frac = 0; }
  final g = w.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');
  var s = g;
  if (frac > 0) { var f = pad2(frac); if (f.endsWith('0')) f = f.substring(0, 1); s = '$g.$f'; }
  return neg ? '-$s' : s;
}

String uid() { final r = Random.secure(); return DateTime.now().millisecondsSinceEpoch.toRadixString(36) + List.generate(5, (_) => r.nextInt(36).toRadixString(36)).join(); }

/// الفاصلة بتتحط لوحدها وانت بتكتب المبلغ، والكسور مسموحة
class AmountFormatter extends TextInputFormatter {
  static String format(String v) {
    const ar = '٠١٢٣٤٥٦٧٨٩';
    var s = v.split('').map((ch) { final i = ar.indexOf(ch); return i >= 0 ? '$i' : (ch == '٫' ? '.' : ch); }).join();
    s = s.replaceAll(RegExp(r'[^0-9.]'), '');
    final k = s.indexOf('.');
    var ip = k < 0 ? s : s.substring(0, k);
    String? fp = k < 0 ? null : s.substring(k + 1).replaceAll('.', '');
    if (fp != null && fp.length > 2) fp = fp.substring(0, 2);
    ip = ip.replaceFirst(RegExp(r'^0+(?=\d)'), '');
    final g = ip.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');
    return fp == null ? g : '${g.isEmpty ? '0' : g}.$fp';
  }
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final t = format(newValue.text);
    return TextEditingValue(text: t, selection: TextSelection.collapsed(offset: t.length));
  }
}

/* ───────── التشفير + التخزين أونلاين (Pantry) ───────── */
final _aes = AesGcm.with128bits();
String b64u(List<int> b) => base64Url.encode(b).replaceAll('=', '');
List<int> unb64u(String t) { var s = t; while (s.length % 4 != 0) { s += '='; } return base64Url.decode(s); }

Future<Map<String, dynamic>> seal(Map<String, dynamic> obj, String key) async {
  final nonce = _aes.newNonce();
  final box = await _aes.encrypt(utf8.encode(jsonEncode(obj)), secretKey: SecretKey(unb64u(key)), nonce: nonce);
  return {'app': 'masarefy', 'enc': 1, 'iv': b64u(nonce), 'ct': b64u([...box.cipherText, ...box.mac.bytes])};
}

Future<Map<String, dynamic>> unseal(dynamic raw, String key) async {
  if (raw is! Map || raw['app'] != 'masarefy' || raw['enc'] != 1) throw 'bad';
  final all = unb64u('${raw['ct']}');
  if (all.length < 17) throw 'bad';
  final box = SecretBox(all.sublist(0, all.length - 16), nonce: unb64u('${raw['iv']}'), mac: Mac(all.sublist(all.length - 16)));
  final pt = await _aes.decrypt(box, secretKey: SecretKey(unb64u(key)));
  final o = jsonDecode(utf8.decode(pt));
  if (o is! Map<String, dynamic>) throw 'bad';
  return o;
}

class Cloud {
  static const api = 'https://getpantry.cloud/apiv1/pantry';
  static final pidRe = RegExp(r'^[A-Za-z0-9-]{8,64}$');
  static final codeRe = RegExp(r'^[A-Za-z0-9-]{8,64}\.[A-Za-z0-9_-]{22}$');
  static Uri basket(String id) => Uri.parse('$api/${Uri.encodeComponent(id)}/basket/masareef');

  static Future<dynamic> get(String id) async {
    final r = await http.get(basket(id), headers: {'Accept': 'application/json', 'Cache-Control': 'no-cache'}).timeout(const Duration(seconds: 20));
    if (r.statusCode == 400 || r.statusCode == 404) {
      final t = r.body.toLowerCase();
      if (t.contains('pantry') && !t.contains('basket')) throw 'gone';
      return null;
    }
    if (r.statusCode != 200) throw 'رد السيرفر ${r.statusCode}';
    return jsonDecode(utf8.decode(r.bodyBytes));
  }

  static Future<void> put(String id, Map<String, dynamic> body) async {
    final r = await http.post(basket(id), headers: {'Content-Type': 'application/json'}, body: jsonEncode(body)).timeout(const Duration(seconds: 20));
    if (r.statusCode != 200 && r.statusCode != 201) throw 'رد السيرفر ${r.statusCode}';
  }

  static Future<String> create(Map<String, dynamic> data) async {
    final key = b64u(List.generate(16, (_) => Random.secure().nextInt(256)));
    final r = await http.post(Uri.parse('$api/create'), headers: {'Content-Type': 'application/json'}, body: jsonEncode({'name': 'masareef-elbeit', 'description': 'household expenses (encrypted)', 'contactEmail': 'owner@example.com'})).timeout(const Duration(seconds: 20));
    var t = r.body.trim();
    if (r.statusCode != 200 && r.statusCode != 201) throw 'السيرفر رفض (${r.statusCode})${t.isNotEmpty ? ' — ${t.length > 80 ? t.substring(0, 80) : t}' : ''}';
    try { final j = jsonDecode(t); if (j is Map) { t = '${j['id'] ?? j['pantryId'] ?? j['pantryID'] ?? ''}'; } else if (j is String) { t = j; } } catch (_) {}
    t = t.replaceAll('"', '').trim();
    final m = RegExp(r'[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}').firstMatch(t);
    if (m != null) t = m.group(0)!;
    if (!pidRe.hasMatch(t)) throw 'السيرفر مرجعش رقم المكان — ${t.length > 80 ? t.substring(0, 80) : t}';
    try { await put(t, await seal(data, key)); } catch (e) { throw 'اتعمل المكان بس الحفظ فيه فشل: $e'; }
    return '$t.$key';
  }
}

/* ───────── التحديث ───────── */
/// البرنامج بيشوف بس لو فيه نسخة جديدة ويقولك. مابينزّلش ولا بيثبّت حاجة لوحده
/// (ده كان اللي مخلي أندرويد يعتبره ضار) — التنزيل بيتم من المتصفح وانت اللي بتثبت.
class Updater {
  static const _ch = MethodChannel('mas/upd');
  static const _base = 'https://raw.githubusercontent.com/bunyanrealstate-commits/bunyan/apk-masareef/';
  static bool _busy = false;
  static final state = ValueNotifier<String?>(null);

  static Future<void> check() async {
    if (_busy) return;
    _busy = true;
    try {
      final r = await http.get(Uri.parse('${_base}version.json?t=${DateTime.now().millisecondsSinceEpoch}')).timeout(const Duration(seconds: 20));
      if (r.statusCode != 200) return;
      final latest = ((jsonDecode(r.body) as Map)['code'] as num).toInt();
      final mine = (await _ch.invokeMethod<int>('version')) ?? 0;
      state.value = latest > mine ? 'new' : null;
    } catch (_) {
    } finally {
      _busy = false;
    }
  }

  static Future<void> download() async { try { await _ch.invokeMethod('openUrl', {'u': '${_base}Masareef.apk'}); } catch (_) {} }
}

/* ───────── الشاشة الرئيسية ───────── */
class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> with WidgetsBindingObserver {
  SharedPreferences? _p;
  final Map<String, Entry> entries = {};
  List<Cat> customCats = [];
  String code = '';
  String syncState = '';
  bool _syncBusy = false, _syncAgain = false;
  Timer? _syncTimer, _soon;
  String viewMonth = monthKey(DateTime.now());
  int tab = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
    _syncTimer = Timer.periodic(const Duration(seconds: 30), (_) => cloudSync());
    Future.delayed(const Duration(seconds: 2), Updater.check);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _syncTimer?.cancel();
    _soon?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) { cloudSync(); Updater.check(); }
  }

  List<Cat> get allCats => [...defaultCats, ...customCats];
  Cat cat(String k) => allCats.firstWhere((c) => c.k == k, orElse: () => const Cat('other', 'حاجات تانية', '📦', Color(0xFF94A3B8)));

  Future<void> _load() async {
    _p = await SharedPreferences.getInstance();
    try {
      final raw = _p!.getString('mas_v1');
      if (raw != null) {
        final o = jsonDecode(raw) as Map;
        (o['entries'] as Map? ?? {}).forEach((id, v) { final e = cleanEntry('$id', v); if (e != null) entries['$id'] = e; });
        for (final c in (o['cats'] as List? ?? [])) { final x = cleanCat(c); if (x != null) customCats.add(x); }
      }
      code = _p!.getString('mas_code') ?? '';
    } catch (_) {}
    if (mounted) setState(() {});
    cloudSync();
  }

  Future<void> _save() async {
    await _p?.setString('mas_v1', jsonEncode({'entries': entries.map((k, v) => MapEntry(k, v.toJson())), 'cats': customCats.map((c) => c.toJson()).toList()}));
  }

  Map<String, dynamic> _pack() => {'app': 'masarefy', 'v': 1, 'entries': entries.map((k, v) => MapEntry(k, v.toJson())), 'customCats': customCats.map((c) => c.toJson()).toList()};

  void putEntry(Entry e) { e.u = DateTime.now().millisecondsSinceEpoch; entries[e.id] = e; _save(); setState(() {}); _syncSoon(); }
  void removeEntry(String id) { entries[id] = Entry(id: id, del: true, u: DateTime.now().millisecondsSinceEpoch); _save(); setState(() {}); _syncSoon(); }
  Cat addCustomCat(String name) {
    final hit = allCats.where((c) => c.n == name);
    if (hit.isNotEmpty) return hit.first;
    final c = Cat('c_${uid()}', name, '🏷️', Color(palette[customCats.length % palette.length]));
    customCats.add(c); _save(); _syncSoon();
    return c;
  }

  /* ── المزامنة ── */
  bool _mergeIn(Map rem) {
    var changed = false;
    final re = rem['entries'];
    if (re is Map) {
      re.forEach((id, v) {
        final r = cleanEntry('$id', v);
        if (r == null) return;
        final l = entries['$id'];
        if (l == null || r.u > l.u) { entries['$id'] = r; changed = true; }
      });
    }
    final have = customCats.map((c) => c.k).toSet();
    final rc = rem['customCats'];
    if (rc is List) {
      for (final c0 in rc) { final c = cleanCat(c0); if (c != null && !have.contains(c.k)) { customCats.add(c); have.add(c.k); changed = true; } }
    }
    return changed;
  }

  bool _same(Map rem) {
    final re = rem['entries'] is Map ? rem['entries'] as Map : {};
    if (re.length != entries.length) return false;
    for (final e in entries.values) {
      final r = re[e.id];
      if (r is! Map || (num.tryParse('${r['u']}') ?? -1).toInt() != e.u) return false;
    }
    return (rem['customCats'] is List ? (rem['customCats'] as List).length : 0) == customCats.length;
  }

  void _syncSoon() { if (code.isEmpty) return; _soon?.cancel(); _soon = Timer(const Duration(milliseconds: 800), cloudSync); }

  Future<void> cloudSync() async {
    if (code.isEmpty) return;
    if (_syncBusy) { _syncAgain = true; return; }
    _syncBusy = true;
    if (mounted) setState(() => syncState = 'busy');
    final i = code.indexOf('.');
    final id = code.substring(0, i), key = code.substring(i + 1);
    try {
      final raw = await Cloud.get(id);
      Map rem;
      try { rem = raw == null ? {} : await unseal(raw, key); } catch (_) { rem = {}; } // لو حد بوّظ البيانات أونلاين، نرجّع نسختنا
      if (_mergeIn(rem)) await _save();
      if (!_same(rem)) await Cloud.put(id, await seal(_pack(), key));
      syncState = 'ok';
    } catch (e) {
      syncState = 'err';
      if (e == 'gone' && mounted) _toast('الكود ده مش موجود أونلاين');
    }
    _syncBusy = false;
    if (mounted) setState(() {});
    if (_syncAgain) { _syncAgain = false; cloudSync(); }
  }

  Future<void> setCode(String c) async { code = c; if (c.isEmpty) { await _p?.remove('mas_code'); } else { await _p?.setString('mas_code', c); } setState(() {}); }

  void _toast(String m, {int secs = 2}) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m, textAlign: TextAlign.center), duration: Duration(seconds: secs), behavior: SnackBarBehavior.floating, shape: const StadiumBorder()));
  }

  String get syncLabel {
    if (code.isEmpty) return '📱 على الموبايل ده بس';
    switch (syncState) {
      case 'ok': return '🔗 مربوط ومتزامن';
      case 'busy': return '🔄 بيتزامن…';
      case 'err': return '⚠️ مفيش نت، هيتزامن بعدين';
      default: return '🔗 مربوط';
    }
  }

  /* ── البناء ── */
  @override
  Widget build(BuildContext context) {
    final list = entries.values.where((e) => !e.del).toList();
    final today = dateKey(DateTime.now());
    double tin = 0, tout = 0, tday = 0;
    for (final e in list) { if (e.kind == 'in') { tin += e.amount; } else { tout += e.amount; if (e.date == today) tday += e.amount; } }
    final bal = tin - tout;
    final mlist = list.where((e) => e.date.startsWith(viewMonth)).toList();
    double mi = 0, mo = 0;
    for (final e in mlist) { if (e.kind == 'in') { mi += e.amount; } else { mo += e.amount; } }
    final now = DateTime.now();
    final vp = viewMonth.split('-').map(int.parse).toList();
    final dcount = (vp[0] == now.year && vp[1] == now.month) ? now.day : DateTime(vp[0], vp[1] + 1, 0).day;
    final isCurrent = viewMonth == monthKey(now);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: SafeArea(
          child: Column(children: [
            ValueListenableBuilder<String?>(valueListenable: Updater.state, builder: (_, s, __) => s == null ? const SizedBox.shrink() : _updBar(s)),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () async { await cloudSync(); await Updater.check(); },
                child: ListView(padding: const EdgeInsets.fromLTRB(14, 10, 14, 30), children: [
                  Row(children: [
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('مصاريف البيت 🏠', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
                      Text('${days[now.weekday - 1]} ${now.day} ${months[now.month - 1]} ${now.year}', style: const TextStyle(fontSize: 12, color: cMuted)),
                    ])),
                    InkWell(onTap: _openLink, borderRadius: BorderRadius.circular(99), child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(99), border: Border.all(color: cLine)),
                      child: Text(syncLabel, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: cMuted)),
                    )),
                  ]),
                  const SizedBox(height: 10),
                  _hero(bal, tin, tout, tday),
                  const SizedBox(height: 10),
                  Row(children: [
                    Expanded(child: _bigBtn('＋  ضيف فلوس', cGreen, () => _entrySheet('in'))),
                    const SizedBox(width: 10),
                    Expanded(child: _bigBtn('－  مصروف', cRed, () => _entrySheet('out'))),
                  ]),
                  const SizedBox(height: 10),
                  _card(Column(children: [
                    Row(children: [
                      _navBtn('›', isCurrent ? null : () => setState(() { viewMonth = monthKey(DateTime(vp[0], vp[1] + 1, 1)); })),
                      Expanded(child: Text(monthLabel(viewMonth), textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14))),
                      _navBtn('‹', () => setState(() { viewMonth = monthKey(DateTime(vp[0], vp[1] - 1, 1)); })),
                    ]),
                    const SizedBox(height: 8),
                    Row(children: [
                      _stat('اتضاف خلال الشهر', fmt(mi), cGreen),
                      const SizedBox(width: 6),
                      _stat('المصاريف خلال الشهر', fmt(mo), cRed),
                      const SizedBox(width: 6),
                      _stat('متوسط مصروف اليوم', fmt(mo / max(1, dcount)), cInk),
                    ]),
                  ])),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: cLine)),
                    child: Row(children: [_tabBtn('الحركات', 0), _tabBtn('المصاريف على إيه', 1)]),
                  ),
                  const SizedBox(height: 10),
                  tab == 0 ? _listView(mlist, list.isEmpty) : _catsView(mlist),
                ]),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _updBar(String s) {
    return Material(color: cPri, child: InkWell(onTap: Updater.download, child: const Padding(padding: EdgeInsets.all(8), child: Center(child: Text('⬆️ فيه نسخة جديدة — دوس هنا تنزّلها وتثبّتها', style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700))))));
  }

  Widget _hero(double bal, double tin, double tout, double tday) => Container(
        padding: const EdgeInsets.fromLTRB(15, 13, 15, 13),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: const LinearGradient(colors: [cPri, cPri2, cPink], begin: Alignment.topRight, end: Alignment.bottomLeft, stops: [0, .6, 1]),
          boxShadow: [BoxShadow(color: cPri.withOpacity(.35), blurRadius: 30, offset: const Offset(0, 12))],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('معايا دلوقتي', style: TextStyle(color: Colors.white70, fontSize: 12)),
          Row(children: [
            Text(fmt(bal), textDirection: TextDirection.ltr, style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w800)),
            const SizedBox(width: 6),
            const Text('ج.م', style: TextStyle(color: Colors.white70, fontSize: 15, fontWeight: FontWeight.w600)),
          ]),
          const SizedBox(height: 6),
          Row(children: [_pill('اتضاف من الأول', tin), const SizedBox(width: 8), _pill('المصاريف من الأول', tout), const SizedBox(width: 8), _pill('مصاريف النهارده', tday)]),
        ]),
      );

  Widget _pill(String l, double v) => Expanded(child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(color: Colors.white.withOpacity(.16), borderRadius: BorderRadius.circular(12)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(l, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white70, fontSize: 10.5)),
          Text(fmt(v), style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w800)),
        ]),
      ));

  Widget _bigBtn(String t, Color c, VoidCallback f) => SizedBox(height: 46, child: FilledButton(
        style: FilledButton.styleFrom(backgroundColor: c, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), elevation: 3),
        onPressed: f,
        child: Text(t, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
      ));

  Widget _card(Widget child) => Container(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: cLine), boxShadow: const [BoxShadow(color: Color(0x14282850), blurRadius: 22, offset: Offset(0, 6))]),
        child: child,
      );

  Widget _navBtn(String t, VoidCallback? f) => SizedBox(width: 30, height: 30, child: OutlinedButton(
        style: OutlinedButton.styleFrom(padding: EdgeInsets.zero, side: const BorderSide(color: cLine), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9))),
        onPressed: f,
        child: Text(t, style: TextStyle(fontSize: 16, color: f == null ? cLine : cInk)),
      ));

  Widget _stat(String l, String v, Color c) => Expanded(child: Container(
        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
        decoration: BoxDecoration(color: cBg, borderRadius: BorderRadius.circular(10)),
        child: Column(children: [
          Text(l, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 10.5, color: cMuted)),
          Text(v, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: c)),
        ]),
      ));

  Widget _tabBtn(String t, int i) => Expanded(child: GestureDetector(
        onTap: () => setState(() => tab = i),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(vertical: 6),
          decoration: BoxDecoration(color: tab == i ? cPri : Colors.transparent, borderRadius: BorderRadius.circular(10)),
          child: Text(t, textAlign: TextAlign.center, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: tab == i ? Colors.white : cMuted)),
        ),
      ));

  Widget _empty(String big, String t) => _card(Padding(padding: const EdgeInsets.symmetric(vertical: 20), child: Column(children: [
        Text(big, style: const TextStyle(fontSize: 36)),
        const SizedBox(height: 6),
        Text(t, textAlign: TextAlign.center, style: const TextStyle(color: cMuted)),
      ])));

  Widget _listView(List<Entry> mlist, bool nothingAtAll) {
    if (mlist.isEmpty) return _empty('🪙', nothingAtAll ? 'ابدأ بـ «ضيف فلوس» وحط المبلغ اللي معاك،\nوبعدين سجل كل مصروف وهيتخصم لوحده' : 'مفيش حركات في الشهر ده');
    mlist.sort((a, b) => '${b.date}${b.ts}'.compareTo('${a.date}${a.ts}'));
    final groups = <String, List<Entry>>{};
    for (final e in mlist) { groups.putIfAbsent(e.date, () => []).add(e); }
    final keys = groups.keys.toList()..sort((a, b) => b.compareTo(a));
    final rows = <Widget>[];
    for (final dk in keys) {
      final dayOut = groups[dk]!.where((e) => e.kind == 'out').fold<double>(0, (s, e) => s + e.amount);
      rows.add(Padding(padding: const EdgeInsets.fromLTRB(2, 8, 2, 2), child: Row(children: [
        Expanded(child: Text(dayLabel(dk), style: const TextStyle(fontSize: 11, color: cMuted, fontWeight: FontWeight.w700))),
        if (dayOut > 0) Text('صرفت ${fmt(dayOut)}', style: const TextStyle(fontSize: 11, color: cMuted, fontWeight: FontWeight.w700)),
      ])));
      final g = groups[dk]!;
      for (var i = 0; i < g.length; i++) {
        final e = g[i];
        final isIn = e.kind == 'in';
        final c = isIn ? const Cat('in', 'فلوس اتضافت', '💰', cGreen) : cat(e.cat);
        rows.add(InkWell(
          onTap: () => _entrySheet(e.kind, edit: e),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
            decoration: BoxDecoration(border: i == g.length - 1 ? null : const Border(bottom: BorderSide(color: cLine))),
            child: Row(children: [
              Container(width: 34, height: 34, alignment: Alignment.center, decoration: BoxDecoration(color: c.c.withOpacity(.14), borderRadius: BorderRadius.circular(10)), child: Text(c.e, style: const TextStyle(fontSize: 17))),
              const SizedBox(width: 10),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(c.n, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                if ((isIn ? (e.note.isEmpty ? 'إيداع' : e.note) : e.note).isNotEmpty) Text(isIn ? (e.note.isEmpty ? 'إيداع' : e.note) : e.note, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: cMuted)),
              ])),
              Text('${isIn ? '+' : '-'}${fmt(e.amount)}', textDirection: TextDirection.ltr, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: isIn ? cGreen : cRed)),
            ]),
          ),
        ));
      }
    }
    return _card(Column(children: rows));
  }

  Widget _catsView(List<Entry> mlist) {
    final outs = mlist.where((e) => e.kind == 'out').toList();
    if (outs.isEmpty) return _empty('📊', 'مفيش مصاريف في الشهر ده');
    final by = <String, double>{};
    for (final e in outs) { by[e.cat] = (by[e.cat] ?? 0) + e.amount; }
    final total = outs.fold<double>(0, (s, e) => s + e.amount);
    final rows = by.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    return _card(Column(children: [
      for (final r in rows) Builder(builder: (_) {
        final c = cat(r.key);
        final p = r.value / total;
        return Padding(padding: const EdgeInsets.symmetric(vertical: 7), child: Row(children: [
          Container(width: 30, height: 30, alignment: Alignment.center, decoration: BoxDecoration(color: c.c.withOpacity(.14), borderRadius: BorderRadius.circular(9)), child: Text(c.e, style: const TextStyle(fontSize: 15))),
          const SizedBox(width: 8),
          Expanded(child: Column(children: [
            Row(children: [
              Expanded(child: Text(c.n, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700))),
              Text(fmt(r.value), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
              Text('  ${(p * 100).round()}%', style: const TextStyle(fontSize: 11, color: cMuted)),
            ]),
            const SizedBox(height: 5),
            ClipRRect(borderRadius: BorderRadius.circular(99), child: LinearProgressIndicator(value: p, minHeight: 8, backgroundColor: cBg, color: c.c)),
          ])),
        ]));
      }),
      Text('الإجمالي ${fmt(total)} ج.م في ${monthLabel(viewMonth)}', style: const TextStyle(fontSize: 12, color: cMuted)),
    ]));
  }

  /* ── شاشة الإضافة / التعديل ── */
  Future<void> _entrySheet(String kind, {Entry? edit}) async {
    final isOut = kind == 'out';
    final amtC = TextEditingController(text: edit == null ? '' : AmountFormatter.format(fmt(edit.amount).replaceAll(',', '')));
    final noteC = TextEditingController(text: edit?.note ?? '');
    final typeC = TextEditingController();
    String? selCat = edit?.cat.isEmpty ?? true ? null : edit!.cat;
    String date = edit?.date ?? dateKey(DateTime.now());

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: StatefulBuilder(builder: (ctx, setS) {
          void save() {
            final amount = double.tryParse(amtC.text.replaceAll(',', '')) ?? 0;
            if (amount <= 0) { _toast('اكتب المبلغ'); return; }
            final typed = typeC.text.trim();
            if (isOut && typed.isNotEmpty) selCat = addCustomCat(typed.length > 20 ? typed.substring(0, 20) : typed).k;
            if (isOut && selCat == null) { _toast('اكتب المصروف أو اختاره'); return; }
            final e = Entry(id: edit?.id ?? uid(), kind: kind, amount: amount, date: date, note: noteC.text.trim().length > 80 ? noteC.text.trim().substring(0, 80) : noteC.text.trim(), cat: isOut ? selCat! : '', ts: edit?.ts ?? DateTime.now().millisecondsSinceEpoch);
            putEntry(e);
            viewMonth = date.substring(0, 7);
            Navigator.pop(ctx);
            _toast(isOut ? 'اتخصم ${fmt(amount)} ج.م' : 'اتضاف ${fmt(amount)} ج.م');
          }

          final cats = allCats.where((c) => !c.hidden).toList();
          return GestureDetector(
            // اسحب يمين أو شمال عشان ترجع
            onHorizontalDragEnd: (d) { if ((d.primaryVelocity ?? 0).abs() > 300) Navigator.pop(ctx); },
            child: Padding(
              padding: EdgeInsets.fromLTRB(14, 10, 14, 14 + MediaQuery.of(ctx).viewInsets.bottom),
              child: SingleChildScrollView(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
                Row(children: [
                  Expanded(child: Text('${edit != null ? 'تعديل ' : ''}${isOut ? 'مصروف 🧾' : 'ضيف فلوس 💰'}', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800))),
                  TextButton(onPressed: () => Navigator.pop(ctx), style: TextButton.styleFrom(backgroundColor: cBg, foregroundColor: cInk, shape: const StadiumBorder()), child: const Text('رجوع ←', style: TextStyle(fontWeight: FontWeight.w700))),
                ]),
                TextField(
                  controller: amtC,
                  autofocus: edit == null,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [AmountFormatter()],
                  textAlign: TextAlign.center,
                  textDirection: TextDirection.ltr,
                  style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
                  decoration: const InputDecoration(hintText: '0', helperText: 'المبلغ بالجنيه', helperStyle: TextStyle(color: cMuted), focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: cPri, width: 2))),
                ),
                if (isOut) ...[
                  const SizedBox(height: 8),
                  _field(typeC, 'اكتب المصروف لو مش موجود تحت…', onChanged: (v) { if (v.trim().isNotEmpty && selCat != null) setS(() => selCat = null); }),
                  const SizedBox(height: 8),
                  GridView.count(
                    crossAxisCount: 4, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), mainAxisSpacing: 6, crossAxisSpacing: 6, childAspectRatio: 1.5,
                    children: [
                      _catTile('➕', 'بند جديد', false, () async {
                        final n = await _ask(ctx, 'اسم البند الجديد؟');
                        if (n == null || n.trim().isEmpty) return;
                        final c = addCustomCat(n.trim().length > 20 ? n.trim().substring(0, 20) : n.trim());
                        setS(() { selCat = c.k; typeC.clear(); });
                        setState(() {});
                      }, accent: true),
                      for (final c in cats) _catTile(c.e, c.n, selCat == c.k, () => setS(() { selCat = c.k; typeC.clear(); })),
                    ],
                  ),
                ],
                const SizedBox(height: 8),
                Row(children: [
                  Expanded(flex: 3, child: _field(noteC, isOut ? 'ملاحظة (اختياري)' : 'مصدر الفلوس، مثلاً: مرتب')),
                  const SizedBox(width: 8),
                  Expanded(flex: 2, child: InkWell(
                    onTap: () async {
                      final p = date.split('-').map(int.parse).toList();
                      final d = await showDatePicker(context: ctx, initialDate: DateTime(p[0], p[1], p[2]), firstDate: DateTime(2020), lastDate: DateTime.now().add(const Duration(days: 365)));
                      if (d != null) setS(() => date = dateKey(d));
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
                      decoration: BoxDecoration(color: cBg, borderRadius: BorderRadius.circular(10), border: Border.all(color: cLine)),
                      child: Text('📅 ${dayLabel(date)}', textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                    ),
                  )),
                ]),
                const SizedBox(height: 10),
                Row(children: [
                  if (edit != null) ...[
                    Expanded(child: OutlinedButton(
                      style: OutlinedButton.styleFrom(foregroundColor: cRed, side: const BorderSide(color: cRed), minimumSize: const Size.fromHeight(46), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                      onPressed: () async {
                        final ok = await showDialog<bool>(context: ctx, builder: (d) => Directionality(textDirection: TextDirection.rtl, child: AlertDialog(content: const Text('تحذف الحركة دي؟'), actions: [TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('لأ')), TextButton(onPressed: () => Navigator.pop(d, true), child: const Text('احذف', style: TextStyle(color: cRed)))])));
                        if (ok == true) { removeEntry(edit!.id); if (ctx.mounted) Navigator.pop(ctx); _toast('اتحذفت'); }
                      },
                      child: const Text('حذف', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                    )),
                    const SizedBox(width: 10),
                  ],
                  Expanded(child: _bigBtn(edit != null ? 'حفظ' : (isOut ? 'اخصم المصروف' : 'ضيف للرصيد'), isOut ? cRed : cGreen, save)),
                ]),
              ])),
            ),
          );
        }),
      ),
    );
  }

  Widget _field(TextEditingController c, String hint, {ValueChanged<String>? onChanged, bool ltr = false}) => TextField(
        controller: c,
        onChanged: onChanged,
        maxLength: 80,
        textDirection: ltr ? TextDirection.ltr : null,
        textAlign: ltr ? TextAlign.center : TextAlign.start,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        decoration: InputDecoration(
          hintText: hint, counterText: '', isDense: true, filled: true, fillColor: cBg,
          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: cLine)),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: cLine)),
        ),
      );

  Widget _catTile(String e, String n, bool on, VoidCallback f, {bool accent = false}) => InkWell(
        onTap: f,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          decoration: BoxDecoration(color: on ? cPri.withOpacity(.1) : cBg, borderRadius: BorderRadius.circular(12), border: Border.all(color: on ? cPri : Colors.transparent, width: 2)),
          alignment: Alignment.center,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(e, style: const TextStyle(fontSize: 18)),
            Text(n, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: accent ? cPri : cInk)),
          ]),
        ),
      );

  Future<String?> _ask(BuildContext ctx, String q) {
    final c = TextEditingController();
    return showDialog<String>(context: ctx, builder: (d) => Directionality(textDirection: TextDirection.rtl, child: AlertDialog(
          title: Text(q, style: const TextStyle(fontSize: 16)),
          content: TextField(controller: c, autofocus: true, maxLength: 20),
          actions: [TextButton(onPressed: () => Navigator.pop(d), child: const Text('إلغاء')), FilledButton(onPressed: () => Navigator.pop(d, c.text), child: const Text('ضيف'))],
        )));
  }

  /* ── ربط الموبايلين ── */
  Future<void> _openLink() async {
    final inC = TextEditingController();
    bool busy = false;
    String? err;
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (ctx) => Directionality(textDirection: TextDirection.rtl, child: StatefulBuilder(builder: (ctx, setS) {
        Widget body;
        if (code.isNotEmpty) {
          body = Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
            const Text('الموبايل ده مربوط. اكتب الكود ده في «مصاريف البيت» على الموبايل التاني، وأي حاجة تتسجل على أي واحد فيهم هتظهر عند التاني.', style: TextStyle(fontSize: 13, color: cMuted)),
            const SizedBox(height: 10),
            Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: cBg, borderRadius: BorderRadius.circular(10), border: Border.all(color: cLine)), child: SelectableText(code, textAlign: TextAlign.center, textDirection: TextDirection.ltr, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13))),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(child: OutlinedButton(onPressed: () { Clipboard.setData(ClipboardData(text: code)); _toast('اتنسخ'); }, style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(44)), child: const Text('انسخ الكود'))),
              const SizedBox(width: 10),
              Expanded(child: _bigBtn('زامن دلوقتي', cGreen, () { cloudSync(); Navigator.pop(ctx); })),
            ]),
            const SizedBox(height: 6),
            const Text('متديش الكود ده لحد غير اللي عايزه يشوف الحسابات.', textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: cMuted)),
            TextButton(onPressed: () async {
              final ok = await showDialog<bool>(context: ctx, builder: (d) => Directionality(textDirection: TextDirection.rtl, child: AlertDialog(content: const Text('تفك الربط؟ الحسابات هتفضل على الموبايل ده.'), actions: [TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('لأ')), TextButton(onPressed: () => Navigator.pop(d, true), child: const Text('فك الربط', style: TextStyle(color: cRed)))])));
              if (ok == true) { await setCode(''); if (ctx.mounted) Navigator.pop(ctx); }
            }, child: const Text('فك الربط من الموبايل ده', style: TextStyle(color: cRed))),
          ]);
        } else {
          body = Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
            const Text('عشان الموبايلين يشوفوا نفس الحسابات: على موبايل واحد دوس «اعمل كود جديد»، وعلى التاني اكتب نفس الكود.', style: TextStyle(fontSize: 13, color: cMuted)),
            const SizedBox(height: 10),
            _bigBtn(busy ? 'ثانية… بيعمل الكود' : 'اعمل كود جديد', cGreen, () async {
              if (busy) return;
              setS(() { busy = true; err = null; });
              try {
                final c = await Cloud.create(_pack());
                await setCode(c);
                syncState = 'ok';
                if (ctx.mounted) Navigator.pop(ctx);
                _openLink();
              } catch (e) {
                setS(() { busy = false; err = 'معرفتش أعمل كود: ${e is TimeoutException ? 'النت بطيء أو السيرفر مردش، جرب تاني' : e}'; });
              }
            }),
            if (err != null) Padding(padding: const EdgeInsets.only(top: 8), child: SelectableText(err!, textAlign: TextAlign.center, style: const TextStyle(color: cRed, fontSize: 13, fontWeight: FontWeight.w700))),
            const SizedBox(height: 12),
            const Text('أو عندك كود من الموبايل التاني؟', style: TextStyle(fontSize: 12, color: cMuted, fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            _field(inC, 'اكتب الكود هنا', ltr: true),
            const SizedBox(height: 8),
            OutlinedButton(
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(44)),
              onPressed: () async {
                final c = inC.text.replaceAll(RegExp(r'\s+'), '');
                if (!Cloud.codeRe.hasMatch(c)) { setS(() => err = 'الكود مش مظبوط — انسخه كامل من الموبايل التاني'); return; }
                setS(() { busy = true; err = null; });
                try {
                  final i = c.indexOf('.');
                  final raw = await Cloud.get(c.substring(0, i));
                  if (raw == null) throw 'bad';
                  final rem = await unseal(raw, c.substring(i + 1));
                  await setCode(c);
                  if (_mergeIn(rem)) await _save();
                  if (ctx.mounted) Navigator.pop(ctx);
                  setState(() {});
                  _toast('اتربط ✓');
                  cloudSync();
                } catch (e) {
                  setS(() { busy = false; err = e == 'gone' || e == 'bad' || e is SecretBoxAuthenticationError ? 'الكود ده مش صح' : 'مش قادر يوصل: $e'; });
                }
              },
              child: Text(busy ? 'ثانية…' : 'اربط بالكود ده'),
            ),
          ]);
        }
        return Padding(
          padding: EdgeInsets.fromLTRB(14, 12, 14, 14 + MediaQuery.of(ctx).viewInsets.bottom),
          child: SingleChildScrollView(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
            Row(children: [
              const Expanded(child: Text('ربط الموبايلين 🔗', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800))),
              TextButton(onPressed: () => Navigator.pop(ctx), style: TextButton.styleFrom(backgroundColor: cBg, foregroundColor: cInk, shape: const StadiumBorder()), child: const Text('رجوع ←', style: TextStyle(fontWeight: FontWeight.w700))),
            ]),
            const SizedBox(height: 6),
            body,
          ])),
        );
      })),
    );
  }
}
