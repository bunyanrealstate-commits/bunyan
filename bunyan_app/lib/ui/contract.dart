import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import '../core/sigimg.dart';
import 'package:printing/printing.dart';
import 'package:pdf/pdf.dart' show PdfPageFormat;
import 'i18n.dart';
import '../core/store.dart';
import '../core/engine.dart';
import '../core/contract.dart';
import '../core/ct_pdf.dart';
import '../core/js.dart';
import '../core/ai.dart';
import '../core/idocr.dart';
import '../core/ctarc.dart';
import '../core/updater.dart';
import 'package:share_plus/share_plus.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import '../core/native.dart';
import '../core/build.dart';
import 'theme.dart';
import 'dialogs.dart';
import 'shell.dart';
import 'lease_edit.dart';
import 'dups.dart';
import 'ct_pick.dart';
import '../core/ctpick.dart';
import '../core/dups.dart';

/// 📝 عقد العميل — نفس تبويب «عقد العميل» في بنيان القديم:
/// مفروش/فاضي • لغة بيانات العميل • املا من صورة الهوية والرقم • تعبئة من عقد قائم • المؤجر/المستأجر/الإيجار
/// • التوقيعات (المؤجر المحفوظة، المستأجر، الشهود) • العقد نفسه • ناقص/راجع • واتساب، PDF، طباعة، عقد جديد، النموذج الأصلي، سجّله عقد مستأجر
class ContractPage extends StatefulWidget {
  final bool inTab;
  const ContractPage({super.key, this.inTab = false});
  @override
  State<ContractPage> createState() => _CtState();
}

class _CtState extends State<ContractPage> {
  Obj get S => Store.I.S;
  Map<String, dynamic> get c => Ct.ct(S);
  Map<String, dynamic> get f => Ct.F(S);
  final Map<String, TextEditingController> tc = {};
  // لو خرجت من الصفحة وانت لسه بتكتب/بتمسح → يتحفظ برضه
  @override
  void dispose() {
    Updater.hold--; if (Updater.hold < 0) Updater.hold = 0;
    if (_deb?.isActive == true) { _deb!.cancel(); var ch = false; for (final e in tc.entries) { if (e.value.text != str(f[e.key])) { f[e.key] = e.value.text; ch = true; } } if (ch) Store.I.save(); }
    super.dispose();
  }
  int v = 0;
  bool busy = false;

  @override
  void initState() { super.initState(); Updater.hold++; CtPdf.loader ??= rootBundle.load; if (!truthy(c['d'])) c['d'] = Ct.dmy(); }

  TextEditingController _c(String k) => tc.putIfAbsent(k, () => TextEditingController(text: str(f[k])));
  String? _editing; // الخانة اللي انت بتكتب فيها دلوقتي — مانلمسهاش عشان المؤشر مايتنقلش
  void _sync() {
    for (final e in tc.entries) {
      if (e.key == _editing) continue;
      final v = str(f[e.key]);
      if (e.value.text != v) e.value.value = TextEditingValue(text: v, selection: TextSelection.collapsed(offset: v.length));
    }
  }

  bool _off(String k) => obj(c['clr'])?[k] == true;
  Timer? _deb;
  Future<void> _save([String? log]) async { CtArc.upsert(S, c); await Store.I.save(log: log); if (mounted) setState(() => v++); }

  /// ctUpd: تغيير خانة + الحسابات التلقائية (النهاية، الشيكات، الإجمالي، التأمين)
  Future<void> _set(String k, String val) async {
    if (str(f[k]) == val) return;
    final autoTot = !_off('tot') && (!truthy(f['tot']) || n0(f['tot']).round() == (n0(f['_r']) * n0(f['_m'])).round());
    f[k] = val;
    // مسحت خانة بإيدك → متتملاش لوحدها تاني (لحد ما تكتب فيها)
    final X = (c['clr'] is Map<String, dynamic>) ? c['clr'] as Map<String, dynamic> : (c['clr'] = <String, dynamic>{});
    if (val.trim().isEmpty) { X[k] = true; } else { X.remove(k); }
    if ((k == 'st' || k == 'mo') && str(f['st']).isNotEmpty && str(f['mo']).isNotEmpty && !(k == 'mo' && val.isEmpty)) {
      if (!_off('en') || k == 'st') f['en'] = Ct.endOf(str(f['st']), f['mo']);
      if (!_off('chq') && (!truthy(f['chq']) || RegExp(r'^\d+ شيكات شامل').hasMatch(str(f['chq'])))) f['chq'] = '${(double.tryParse(str(f['mo'])) ?? 0).round()} شيكات شامل شيك تأمين بقيمة شهر';
    }
    if (k == 'st' && str(f['st']).isNotEmpty && c['dueMan'] != true && !_off('due')) { final sd = pd(f['st']).day; f['due'] = '${sd == 1 ? 31 : sd - 1}'; }
    if (k == 'due') c['dueMan'] = true;
    if (k == 'rent' && !truthy(f['cx']) && !_off('cx')) f['cx'] = f['rent'];
    if ((k == 'rent' || k == 'mo') && autoTot && truthy(f['rent']) && truthy(f['mo'])) { f['tot'] = (n0(f['rent']) * n0(f['mo'])).round(); f['_r'] = f['rent']; f['_m'] = f['mo']; }
    if (k == 'rent' && Ct.tpl(S) == 'b' && !truthy(f['dep']) && !_off('dep')) f['dep'] = f['rent'];
    // نهاية العقد اتكتبت بإيدك → عدد الشهور يتحسب منها
    if (k == 'en' && str(f['st']).isNotEmpty && str(f['en']).isNotEmpty) { final sp = Ct.spanMonths(str(f['st']), str(f['en'])); if (sp > 0 && n0(f['mo']).round() != sp) f['mo'] = '$sp'; }
    // العقد الفاضي: الدفعات تتوزع لوحدها على المدة (إلا لو عدّلت دفعة بإيدك)
    if (Ct.rm(S) == 'p' && ['tot', 'pn', 'st', 'en', 'mo', 'rent'].contains(k) && c['paysMan'] != true && (n0(f['tot']) > 0 || n0(f['rent']) > 0)) Ct.autoPays(S);
    _sync(); await _save();
  }

  /// 👆 دوسة على خانة المؤجر أو موضوع الإيجار (في الورقة أو في الخانات) ⇒ اختار من المحفوظين
  Future<void> _pickF(String k) async {
    FocusManager.instance.primaryFocus?.unfocus(); _deb?.cancel(); _editing = null;
    for (final e in tc.entries) { if (e.value.text != str(f[e.key])) f[e.key] = e.value.text; }
    if (k == 'sub') { final r = await pickSubject(context, str(f['sub'])); if (r == null || !mounted) return; CtPick.setSub(S, r.$1, r.$2); }
    else { final p = await pickLandlord(context); if (p == null || !mounted) return; CtPick.setLL(S, p); }
    _sync(); await _save();
  }

  /// ✍️ اكتب في العقد نفسه: العنوان، أسامي الصفوف، القيم، البنود — كله من صفحة واحدة شكل الورقة
  Future<void> _write() async {
    FocusManager.instance.primaryFocus?.unfocus(); _deb?.cancel();
    for (final e in tc.entries) { if (e.value.text != str(f[e.key])) f[e.key] = e.value.text; }
    final ok = await Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => CtWritePage(S: S)));
    if (ok == true) { _sync(); await _save('✍️ تعديل في ورقة العقد'); if (mounted) toast(context, '✅ اتحفظ في العقد'); }
  }

  /// 📑 النماذج: احفظ نسخة من العقد باسم، رجّعها بعدين، أو ابدأ عقد فاضي تماماً
  Future<void> _tplSheet() async {
    FocusManager.instance.primaryFocus?.unfocus(); _deb?.cancel();
    for (final e in tc.entries) { if (e.value.text != str(f[e.key])) f[e.key] = e.value.text; }
    await showModalBottomSheet(context: context, isScrollControlled: true, showDragHandle: true, builder: (ctx) => Directionality(textDirection: Tr.dir, child: StatefulBuilder(builder: (ctx, ss) {
      final L = objs(Ct.tpls(S));
      Future<void> save(bool blank) async {
        final o = await formDlg(ctx, blank ? '💾 احفظ نموذج فاضي (الشكل والبنود بس)' : '💾 احفظ نسخة من العقد ده', [FieldSpec('n', 'اسم النسخة (مثلاً: عقد شهري مفروش)')]);
        if (o == null) return; Ct.saveTpl(S, o['n'] ?? '', blank: blank); await _save('📑 نموذج عقد: ${o['n'] ?? ''}'); ss(() {});
        if (ctx.mounted) toast(ctx, '✅ اتحفظ في النماذج');
      }
      return SafeArea(child: Padding(padding: EdgeInsets.fromLTRB(14, 0, 14, 14 + MediaQuery.of(ctx).viewInsets.bottom), child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Text('📑 نماذج العقود', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: kNavy)),
        const SizedBox(height: 4),
        const Text('احفظ نسخة من العقد وارجعلها في أي وقت — أو ابدأ عقد فاضي لعميل بنظام مختلف.', style: TextStyle(color: kMuted, fontSize: 12.5, height: 1.5)),
        const SizedBox(height: 12),
        FilledButton.icon(onPressed: () => save(false), icon: const Icon(Icons.save_outlined), label: const Text('احفظ نسخة من العقد ده (بكل بياناته)'), style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(46), backgroundColor: const Color(0xFF7C3AED))),
        const SizedBox(height: 8),
        OutlinedButton.icon(onPressed: () => save(true), icon: const Icon(Icons.layers_outlined), label: const Text('احفظ الشكل والبنود بس (من غير بيانات)'), style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(44))),
        const SizedBox(height: 8),
        OutlinedButton.icon(onPressed: () async {
          if (!await confirmDlg(ctx, 'تبدأ عقد فاضي تماماً؟ من غير مؤجر ولا مستأجر ولا موضوع ولا شهور ولا دفعات. (العقد الحالي محفوظ في «العقود المحفوظة»، والبنود والشكل اللي عدّلتهم بيفضلوا)', ok: '🆕 عقد فاضي')) return;
          CtArc.upsert(S, c); Ct.blankContract(S); tc.clear(); await _save('🆕 عقد فاضي تماماً');
          if (ctx.mounted) Navigator.pop(ctx);
        }, icon: const Icon(Icons.note_add_outlined), label: const Text('🆕 ابدأ عقد فاضي تماماً'), style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(44))),
        const SizedBox(height: 14),
        Text(L.isEmpty ? 'لسه مفيش نسخ محفوظة' : 'النسخ المحفوظة (${L.length})', style: const TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF3D5568))),
        const SizedBox(height: 6),
        ConstrainedBox(constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * .4), child: ListView(shrinkWrap: true, children: [
          for (final e in L) Card(child: ListTile(
            leading: Text(e['blank'] == true ? '📄' : '📝', style: const TextStyle(fontSize: 22)),
            title: Text(str(e['n']), style: const TextStyle(fontWeight: FontWeight.w800)),
            subtitle: Text('${e['blank'] == true ? 'شكل وبنود بس' : 'بكل البيانات'} • ${Ct.dm(iso(DateTime.fromMillisecondsSinceEpoch(n0(e['at']).toInt())))}'),
            onTap: () async {
              if (!await confirmDlg(ctx, 'تفتح «${str(e['n'])}»؟ العقد اللي قدامك دلوقتي محفوظ في «العقود المحفوظة».', ok: 'افتح')) return;
              CtArc.upsert(S, c); Ct.loadTpl(S, e); tc.clear(); await _save('📑 فتحت نموذج: ${str(e['n'])}');
              if (ctx.mounted) Navigator.pop(ctx);
            },
            trailing: IconButton(icon: const Icon(Icons.delete_outline, color: kRed), onPressed: () async {
              if (!await confirmDlg(ctx, 'تمسح «${str(e['n'])}»؟', ok: '🗑 امسح')) return;
              Ct.tpls(S).removeWhere((x) => x is Map && x['id'] == e['id']); await _save('🗑 نموذج عقد'); ss(() {});
            }),
          )),
        ])),
      ])));
    })));
    if (mounted) setState(() {});
  }

  /* ───────── PDF ───────── */
  Future<Uint8List> _bytes({bool sig = true}) async => Uint8List.fromList(await CtPdf.build(Ct.finalHtml(S, withSig: sig)));
  String get _fname { final nm = str(f['tn']).trim().replaceAll(RegExp(r'\s+'), '-'); return 'contract-${nm.isEmpty ? 'contract' : nm}.pdf'; }
  Future<void> _pdf() async { try { await Printing.sharePdf(bytes: await _bytes(), filename: _fname); } catch (e) { if (mounted) toast(context, '⚠️ $e'); } }
  Future<void> _print() async { try { final b = await _bytes(); await Printing.layoutPdf(onLayout: (_) async => b, name: _fname); } catch (e) { if (mounted) toast(context, '⚠️ $e'); } }

  Future<void> _send() async { _flush(); CtArc.upsert(S, c); await ctSend(context, S); }
  /// اللي لسه بيتكتب في الخانات يتحفظ قبل الإرسال أو التسجيل
  void _flush() { FocusManager.instance.primaryFocus?.unfocus(); _deb?.cancel(); for (final e in tc.entries) { if (e.value.text != str(f[e.key])) f[e.key] = e.value.text; } }

  /* ───────── تعبئة ───────── */
  Future<void> _fill() async {
    final e = Engine(S, WS: Ws.I.resolve()); final ls = Ct.leases(S, e);
    if (ls.isEmpty) { toast(context, Tr.t('مفيش عقود مستأجرين')); return; }
    final p = await pickDlg(context, Tr.t('تعبئة من عقد مستأجر'), [for (var i = 0; i < ls.length; i++) ['$i', '${str((ls[i]['u'] as Obj)['name'])} — ${str((ls[i]['L'] as Obj)['tenant']).isEmpty ? 'مستأجر' : str((ls[i]['L'] as Obj)['tenant'])}']], '0');
    if (p == null) return;
    final x = ls[int.parse(p)];
    // عقد عميل تاني مفتوح؟ يفضل محفوظ زي ما هو، ونبدأ عقد جديد (كان بيتكتب فوقه)
    if (CtArc.worth(c) && Ct.nz(str(f['tn'])) != Ct.nz(str((x['L'] as Obj)['tenant']))) { CtArc.upsert(S, c); Ct.detach(S); tc.clear(); }
    Ct.fill(S, x['u'] as Obj, x['L'] as Obj); c['subU'] = str((x['u'] as Obj)['name']);
    _sync(); await _save('📝 عقد العميل: ${str((x['L'] as Obj)['tenant'])}');
  }

  /// 📷 Gemini للصور — موديلات سريعة بس ومن غير «تفكير»، وأقصى انتظار 15 ثانية للموديل
  Future<Map?> _gem(Uint8List img, String prompt) async {
    final k = Ai.key(); if (k.isEmpty) throw 'محتاج مفتاح Gemini: افتح «المساعد الشخصي» ودوس 🔑';
    final t0 = DateTime.now();
    for (final m in await Ai.models(lite: true)) {
      if (DateTime.now().difference(t0).inSeconds > 25) break;
      try {
        final r = await http.post(Uri.parse('https://generativelanguage.googleapis.com/v1beta/models/$m:generateContent?key=$k'), headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'contents': [{'parts': [{'text': prompt}, {'inline_data': {'mime_type': 'image/jpeg', 'data': base64Encode(img)}}]}], 'generationConfig': {'temperature': 0, 'responseMimeType': 'application/json', if (m.contains('2.5')) 'thinkingConfig': {'thinkingBudget': 0}}})).timeout(const Duration(seconds: 15));
        if (r.statusCode != 200) continue;
        final j = jsonDecode(utf8.decode(r.bodyBytes)); final t = ((j['candidates'] as List?)?.firstOrNull?['content']?['parts'] as List?)?.map((p) => p['text'] ?? '').join() ?? '';
        final mm = RegExp(r'\{[\s\S]*\}').firstMatch(t); if (mm != null) return jsonDecode(mm[0]!);
      } catch (_) {}
    }
    return null;
  }

  Future<XFile?> _pick() async {
    final src = await showModalBottomSheet<ImageSource>(context: context, builder: (ctx) => Directionality(textDirection: Tr.dir, child: SafeArea(child: Wrap(children: [
      ListTile(leading: const Icon(Icons.photo_camera), title: const Text('📷 صوّر دلوقتي'), onTap: () => Navigator.pop(ctx, ImageSource.camera)),
      ListTile(leading: const Icon(Icons.photo_library), title: const Text('🖼 من الصور'), onTap: () => Navigator.pop(ctx, ImageSource.gallery)),
    ]))));
    if (src == null) return null;
    try { return await ImagePicker().pickImage(source: src, maxWidth: 1400, maxHeight: 1400, imageQuality: 78); } catch (e) { if (mounted) toast(context, '⚠️ مقدرتش أفتح الصور/الكاميرا: $e'); return null; }
  }

  static const _idPrompt = 'This is an ID card or passport (often UAE Emirates ID, which has Arabic and English). Return ONLY JSON {"ar":"full name in Arabic as printed (or transliterate the English name to Arabic if no Arabic)","en":"full name in English as printed","id":"ID or passport number exactly as printed (Emirates ID like 784-XXXX-XXXXXXX-X)","nat_ar":"nationality in Arabic","nat_en":"nationality in English"}. Use "" if not visible.';
  /// بيقرأ الهوية: الموبايل نفسه الأول (أقل من ثانية ومن غير نت)، وGemini بس لو الموبايل ماعرفش أو محتاجين الاسم بالعربي
  Future<Map?> _idFrom(XFile x, {void Function(Map)? later}) async {
    String err = ''; Map<String, String>? dev;
    if (!kIsWeb) {
      try { final o = IdOcr.parse(await IdOcr.text(x.path)); if ((o['en'] ?? '').isNotEmpty || (o['id'] ?? '').isNotEmpty) dev = {'en': o['en'] ?? '', 'ar': '', 'id': o['id'] ?? '', 'nat_en': o['nat_en'] ?? '', 'nat_ar': o['nat_ar'] ?? ''}; } catch (e) { err = '$e'; }
    }
    final hasKey = Ai.key().isNotEmpty;
    if (dev != null && (dev['en'] ?? '').isNotEmpty && (dev['id'] ?? '').isNotEmpty) {
      // الموبايل جاب الاسم والرقم: نملا على طول — والاسم العربي بييجي من Gemini في الخلفية من غير ما تستنى
      if (hasKey && later != null) { x.readAsBytes().then((b) => _gem(b, _idPrompt)).then((o) { if (o != null) later(o); }).catchError((_) {}); }
      return dev;
    }
    if (hasKey) {
      try { final o = await _gem(await x.readAsBytes(), _idPrompt); if (o != null && (str(o['en']).isNotEmpty || str(o['ar']).isNotEmpty || str(o['id']).isNotEmpty)) return {...?dev, ...o.map((k, v) => MapEntry('$k', str(v).isEmpty ? (dev?['$k'] ?? '') : str(v)))}; } catch (e) { err = '$e'; }
    }
    if (dev != null) return dev;
    if (kIsWeb && !hasKey) err = 'في نسخة المتصفح القراية محتاجة مفتاح Gemini — جرّبها من تطبيق الموبايل';
    if (err.isNotEmpty && mounted) toast(context, '⚠️ $err');
    return null;
  }

  Future<void> _readId(bool landlord) async {
    // العقد المفتوح لعميل ليه هوية خلاص → نسأل، عشان مايتكتبش فوق عقده
    if (!landlord && str(f['tn']).trim().isNotEmpty && str(f['tid']).trim().isNotEmpty) {
      final w = await pickDlg(context, 'العقد المفتوح باسم ${str(f['tn'])}. الهوية دي لمين؟', [['new', '🆕 عميل جديد (عقد جديد، والقديم محفوظ)'], ['same', 'نفس العميل']], 'new');
      if (w == null || !mounted) return;
      if (w == 'new') { CtArc.upsert(S, c); Ct.newContract(S); tc.clear(); await _save('📝 عقد جديد'); if (!mounted) return; }
    }
    final x = await _pick(); if (x == null || !mounted) return;
    // 🪪 الصورة نفسها بتتحفظ مع العقد (تقدر ترجعلها بعدين من «العقود المحفوظة»)
    try { final b = await x.readAsBytes(); final im = (c['img'] is Map<String, dynamic>) ? c['img'] as Map<String, dynamic> : (c['img'] = <String, dynamic>{}); im[landlord ? 'll' : 'tn'] = await CtArc.putImg('${CtArc.aid(c)}_${landlord ? 'll' : 'tn'}', b); } catch (_) {}
    toast(context, landlord ? '⏳ بقرأ هوية المؤجر…' : '⏳ بقرأ هوية المستأجر…'); setState(() => busy = true);
    Future<String> fill(Map o, {bool quiet = false}) async {
      final en = Ct.en(S); final alt = (c['alt'] is Map<String, dynamic>) ? c['alt'] as Map<String, dynamic> : (c['alt'] = <String, dynamic>{});
      String pick(String a, String b) => en ? (str(o[a]).isEmpty ? str(o[b]) : str(o[a])) : (str(o[b]).isEmpty ? str(o[a]) : str(o[b]));
      String keep(Map? m, String k, String v) => v.isNotEmpty ? v : str(m?[k]);
      final nm = pick('en', 'ar');
      if (landlord) { final m = obj(alt['ll']); alt['ll'] = {'ar': keep(m, 'ar', str(o['ar'])), 'en': keep(m, 'en', str(o['en']))}; if (nm.isNotEmpty) f['ll'] = nm; if (str(o['id']).isNotEmpty) f['lid'] = str(o['id']); }
      else {
        final m = obj(alt['tn']), mn = obj(alt['nat']);
        alt['tn'] = {'ar': keep(m, 'ar', str(o['ar'])), 'en': keep(m, 'en', str(o['en']))}; alt['nat'] = {'ar': keep(mn, 'ar', str(o['nat_ar'])), 'en': keep(mn, 'en', str(o['nat_en']))};
        final nat = pick('nat_en', 'nat_ar');
        if (nm.isNotEmpty) f['tn'] = nm; if (str(o['id']).isNotEmpty) f['tid'] = str(o['id']); if (nat.isNotEmpty) f['nat'] = nat;
      }
      _sync(); await _save(quiet ? null : '🪪 ${landlord ? 'هوية المؤجر' : 'هوية المستأجر'} من صورة');
      return nm;
    }
    try {
      final o = await _idFrom(x, later: (g) async { if (!mounted) return; await fill(g, quiet: true); if (mounted && !Ct.en(S) && str(g['ar']).isNotEmpty) toast(context, '✅ الاسم بالعربي: ${g['ar']}'); });
      if (o == null) { if (mounted) toast(context, '⚠️ مقدرتش أقرأ الهوية — صوّرها أوضح وفي نور كويس، والكارت مالي الصورة'); return; }
      final nm = await fill(o);
      if (mounted) toast(context, '✅ ${nm.isEmpty ? '' : nm}${str(o['id']).isNotEmpty ? ' • ${o['id']}' : ''}');
    } catch (e) { if (mounted) toast(context, '⚠️ $e'); } finally { if (mounted) setState(() => busy = false); }
  }
  Future<void> _readPhone() async {
    final x = await _pick(); if (x == null || !mounted) return;
    toast(context, '⏳ بدوّر على رقم الموبايل…'); setState(() => busy = true);
    try {
      var p = '';
      if (!kIsWeb) { try { p = IdOcr.phone(await IdOcr.text(x.path)); } catch (_) {} }
      if (p.isEmpty && Ai.key().isNotEmpty) { try { final o = await _gem(await x.readAsBytes(), 'Find the main mobile phone number in this image (contact card, WhatsApp profile, screenshot, business card, or handwriting). Return ONLY JSON {"phone":"number with country code if visible, digits and + only"}.'); p = str(o?['phone']); } catch (_) {} }
      if (p.isEmpty) { if (mounted) toast(context, '⚠️ ملقيتش رقم في الصورة'); return; }
      f['ph'] = p; _sync(); await _save(); if (mounted) toast(context, '✅ الرقم: $p');
    } catch (e) { if (mounted) toast(context, '⚠️ $e'); } finally { if (mounted) setState(() => busy = false); }
  }

  /// لغة العقد: عربي / English / الاتنين — البيانات بتتكتب بالعربي في العقد العربي وبالإنجليزي في الباقي
  Future<void> _lang(String l) async {
    c['cl'] = l; final dl = l == 'ar' ? 'ar' : 'en'; c['lang'] = dl; final alt = obj(c['alt']) ?? {};
    { final a = obj(alt['sub']); final x = str(a?[dl]); if (x.isNotEmpty && [str(a?['ar']), str(a?['en'])].contains(str(f['sub']))) f['sub'] = x; }
    for (final k in ['tn', 'll', 'nat']) { final a = obj(alt[k]); final x = str(a?[dl]); if (x.isNotEmpty) f[k] = x; }
    _sync(); await _save();
    if (mounted) toast(context, l == 'ar' ? 'العقد بالعربي' : l == 'en' ? 'Contract in English' : 'العقد عربي + English');
  }

  /* ───────── ✏️ تعديل العقد: العنوان، الصفوف، البنود ───────── */
  Future<void> _edSave([String? log]) async { Ct.edTouch(S); await _save(log); }

  /// 🌐 ترجمة بـ Gemini المجاني (موديلات سريعة) — للعقود: صياغة قانونية بسيطة
  Future<String?> _tr(String text, {required bool toEn}) async {
    final k = Ai.key(); if (k.isEmpty || text.trim().isEmpty) return null;
    final prompt = toEn
        ? 'Translate this Arabic tenancy-contract text to clear, formal English (UAE rental contract style). Return ONLY the translation, no quotes, no notes.\n\n$text'
        : 'ترجم النص ده من عقد إيجار للعربي الفصحى الرسمي البسيط (أسلوب عقود الإيجار في الإمارات). رجّع الترجمة بس من غير علامات تنصيص ولا ملاحظات.\n\n$text';
    for (final m in await Ai.models(lite: true)) {
      try {
        final r = await http.post(Uri.parse('https://generativelanguage.googleapis.com/v1beta/models/$m:generateContent?key=$k'), headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'contents': [{'parts': [{'text': prompt}]}], 'generationConfig': {'temperature': 0.1, if (m.contains('2.5')) 'thinkingConfig': {'thinkingBudget': 0}}})).timeout(const Duration(seconds: 12));
        if (r.statusCode != 200) continue;
        final j = jsonDecode(utf8.decode(r.bodyBytes)); final t = ((j['candidates'] as List?)?.firstOrNull?['content']?['parts'] as List?)?.map((p) => p['text'] ?? '').join().trim() ?? '';
        if (t.isNotEmpty) return t.replaceAll(RegExp(r'^["«“]+|["»”]+$'), '').trim();
      } catch (_) {}
    }
    return null;
  }

  /// نافذة بخانتين (English + عربي) وأحياناً قيمة
  Future<Map<String, String>?> _edDlg(String title, {String en = '', String ar = '', String? v, bool multi = false}) async {
    final a = TextEditingController(text: en), b = TextEditingController(text: ar), c0 = v == null ? null : TextEditingController(text: v);
    var auto = true, busyT = false; String? note;
    final r = await showDialog<Map<String, String>>(context: context, builder: (ctx) => Directionality(textDirection: Tr.dir, child: StatefulBuilder(builder: (ctx, ss) {
      Future<void> go(bool toEn) async {
        final src = toEn ? b.text : a.text; if (src.trim().isEmpty) return;
        ss(() { busyT = true; note = null; });
        final t = await _tr(src, toEn: toEn);
        if (!ctx.mounted) return;
        ss(() { busyT = false; if (t != null) { (toEn ? a : b).text = t; } else { note = Ai.key().isEmpty ? 'الترجمة محتاجة مفتاح Gemini' : 'مقدرتش أترجم دلوقتي (النت؟) — اكتبها بإيدك'; } });
      }
      return AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          TextField(controller: b, maxLines: multi ? 5 : 1, minLines: 1, decoration: const InputDecoration(labelText: 'بالعربي', border: OutlineInputBorder())),
          Row(children: [
            Expanded(child: InkWell(onTap: () => ss(() => auto = !auto), child: Row(children: [Checkbox(value: auto, visualDensity: VisualDensity.compact, onChanged: (x) => ss(() => auto = x ?? true)), const Flexible(child: Text('ترجم للإنجليزي لوحده', style: TextStyle(fontSize: 12.5)))]))),
            if (busyT) const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
            else ...[
              TextButton(onPressed: () => go(true), child: const Text('عربي ← EN')),
              TextButton(onPressed: () => go(false), child: const Text('EN ← عربي')),
            ],
          ]),
          TextField(controller: a, maxLines: multi ? 5 : 1, minLines: 1, textDirection: TextDirection.ltr, decoration: const InputDecoration(labelText: 'English', border: OutlineInputBorder())),
          if (note != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text('⚠️ $note', style: const TextStyle(color: kRed, fontSize: 12))),
          if (c0 != null) ...[const SizedBox(height: 10), TextField(controller: c0, decoration: const InputDecoration(labelText: 'القيمة اللي هتتكتب في العقد', border: OutlineInputBorder()))],
        ])),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          FilledButton(onPressed: busyT ? null : () async {
            // عدّلت العربي ولسه الإنجليزي زي ما هو → يترجم لوحده (والعكس)
            final arCh = b.text.trim() != ar.trim(), enCh = a.text.trim() != en.trim();
            if (auto && arCh && !enCh && b.text.trim().isNotEmpty) await go(true);
            else if (auto && enCh && !arCh && a.text.trim().isNotEmpty) await go(false);
            if (note != null && (arCh != enCh)) { ss(() => note = '$note — دوس حفظ تاني لو عايز تحفظ من غير ترجمة'); auto = false; return; } // الترجمة ماشتغلتش: مانقفلش من غير ما تعرف
            if (ctx.mounted) Navigator.pop(ctx, {'en': a.text.trim(), 'ar': b.text.trim(), if (c0 != null) 'v': c0.text.trim()});
          }, child: const Text('حفظ')),
        ],
      );
    })));
    return r;
  }

  Widget _edBtn(IconData ic, VoidCallback on, {Color c0 = kMuted}) => InkWell(borderRadius: BorderRadius.circular(99), onTap: on, child: Padding(padding: const EdgeInsets.all(5), child: Icon(ic, size: 19, color: c0)));

  Widget _editCard() {
    final E = Ct.ed(S); final hide = {for (final h in lst(E['hide'])) str(h)}; final cr = lst(E['rows']); final T = Ct.terms(S);
    final custom = E['terms'] is List || cr.isNotEmpty || hide.isNotEmpty || truthy(E['tEn']) || truthy(E['tAr']) || (obj(E['ov'])?.isNotEmpty ?? false) || (obj(E['lb'])?.isNotEmpty ?? false);
    List<Map<String, dynamic>> tl() { if (E['terms'] is! List) E['terms'] = Ct.defTerms(S); return (E['terms'] as List).cast<Map<String, dynamic>>(); }
    Widget head(String t) => Padding(padding: const EdgeInsets.only(top: 10, bottom: 4), child: Text(t, style: const TextStyle(fontWeight: FontWeight.w900, color: kNavy, fontSize: 14)));
    return _fold('ed', '✏️ تعديل العقد', _j([custom ? 'فيه تعديلات' : 'زي الأصل', '${T.length} بند', hide.isEmpty ? '' : '${hide.length} صف مخفي', cr.isEmpty ? '' : '${cr.length} صف مضاف']), [
      head('🏷 عنوان العقد'),
      InkWell(onTap: () async { final r = await _edDlg('عنوان العقد', en: str(E['tEn']).isEmpty ? (Ct.tpl(S) == 'b' ? 'Tenant Contract' : 'Tenancy Contract') : str(E['tEn']), ar: str(E['tAr']).isEmpty ? 'عقد إيجار' : str(E['tAr'])); if (r == null) return; E['tEn'] = r['en']; E['tAr'] = r['ar']; await _edSave('✏️ عنوان العقد'); },
        child: InputDecorator(decoration: const InputDecoration(border: OutlineInputBorder(), isDense: true, suffixIcon: Icon(Icons.edit, size: 18)), child: Text('${str(E['tAr']).isEmpty ? 'عقد إيجار' : E['tAr']} • ${str(E['tEn']).isEmpty ? (Ct.tpl(S) == 'b' ? 'Tenant Contract' : 'Tenancy Contract') : E['tEn']}', maxLines: 1, overflow: TextOverflow.ellipsis))),
      head('📋 صفوف الجدول'),
      const Text('دوس على الصف يخفيه أو يظهره', style: TextStyle(color: kMuted, fontSize: 11.5)),
      const SizedBox(height: 4),
      Wrap(spacing: 6, runSpacing: 6, children: [
        for (final r in Ct.baseRows(S)) InkWell(borderRadius: BorderRadius.circular(99), onTap: () async { final H = [...hide]; hide.contains(r[1]) ? H.remove(r[1]) : H.add(r[1]); E['hide'] = H; await _edSave(); },
          child: Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5), decoration: BoxDecoration(color: hide.contains(r[1]) ? const Color(0xFFF1F5F9) : const Color(0xFFE6F4F1), borderRadius: BorderRadius.circular(99), border: Border.all(color: hide.contains(r[1]) ? kBd : kAc.withOpacity(.4))),
            child: Text(hide.contains(r[1]) ? '⊘ ${r[2]}' : r[2], style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: hide.contains(r[1]) ? kMuted : kAcD, decoration: hide.contains(r[1]) ? TextDecoration.lineThrough : null)))),
      ]),
      const SizedBox(height: 6),
      for (var i = 0; i < cr.length; i++) Row(children: [
        Expanded(child: Text('➕ ${str(obj(cr[i])?['ar']).isEmpty ? str(obj(cr[i])?['en']) : str(obj(cr[i])?['ar'])}: ${str(obj(cr[i])?['v'])}', style: const TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF7C3AED)))),
        _edBtn(Icons.edit_outlined, () async { final x = obj(cr[i])!; final r = await _edDlg('تعديل الصف', en: str(x['en']), ar: str(x['ar']), v: str(x['v'])); if (r == null) return; cr[i] = r; await _edSave('✏️ صف في العقد'); }),
        _edBtn(Icons.delete_outline, () async { cr.removeAt(i); await _edSave('🗑 صف من العقد'); }, c0: kRed),
      ]),
      Align(alignment: AlignmentDirectional.centerStart, child: TextButton.icon(onPressed: () async { final r = await _edDlg('➕ صف جديد في الجدول', v: ''); if (r == null || (r['en']!.isEmpty && r['ar']!.isEmpty)) return; if (E['rows'] is! List) E['rows'] = []; (E['rows'] as List).add(r); await _edSave('➕ صف في العقد'); }, icon: const Icon(Icons.add), label: const Text('ضيف صف'))),
      head('📜 بنود العقد'),
      for (var i = 0; i < T.length; i++) InkWell(
        onTap: () async { final r = await _edDlg('تعديل البند ${i + 1}', en: str(T[i]['en']), ar: str(T[i]['ar']), multi: true); if (r == null) return; tl()[i] = r; await _edSave('✏️ بند في العقد'); },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 6), decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: kBd))),
          child: Row(children: [
            Text('${i + 1}. ', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12.5)),
            Expanded(child: Text(str(T[i]['ar']).isEmpty ? str(T[i]['en']) : str(T[i]['ar']), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5))),
            PopupMenuButton<String>(
              padding: EdgeInsets.zero, iconSize: 20, icon: const Icon(Icons.more_vert, size: 20, color: kMuted),
              onSelected: (v) async {
                final L = tl();
                if (v == 'up' && i > 0) { final x = L.removeAt(i); L.insert(i - 1, x); }
                if (v == 'dn' && i < L.length - 1) { final x = L.removeAt(i); L.insert(i + 1, x); }
                if (v == 'del') { if (!await confirmDlg(context, 'تمسح البند ${i + 1}؟', ok: '🗑 امسح')) return; L.removeAt(i); }
                await _edSave();
              },
              itemBuilder: (_) => [
                if (i > 0) const PopupMenuItem(value: 'up', child: Text('⬆️ لفوق')),
                if (i < T.length - 1) const PopupMenuItem(value: 'dn', child: Text('⬇️ لتحت')),
                const PopupMenuItem(value: 'del', child: Text('🗑 امسح', style: TextStyle(color: kRed))),
              ],
            ),
          ]),
        ),
      ),
      const Text('دوس على البند تعدّله', style: TextStyle(color: kMuted, fontSize: 11.5)),
      Align(alignment: AlignmentDirectional.centerStart, child: TextButton.icon(onPressed: () async { final r = await _edDlg('➕ بند جديد', multi: true); if (r == null || (r['en']!.isEmpty && r['ar']!.isEmpty)) return; tl().add(r); await _edSave('➕ بند في العقد'); }, icon: const Icon(Icons.add), label: const Text('ضيف بند'))),
      if (custom) OutlinedButton(onPressed: () async { if (!await confirmDlg(context, 'ترجّع العقد زي الأصل؟ (العنوان والصفوف والبنود)', ok: '↩️ رجّع')) return; Ct.ct(S).remove('ed_${Ct.tpl(S)}'); Ct.edTouch(S); await _save('↩️ العقد رجع للأصل'); }, child: const Text('↩️ رجّع العقد زي الأصل')),
    ]);
  }

  /* ───────── التوقيعات ───────── */
  /// توقيع: يا ترسمه بصباعك، يا ترفع صورته (من الكاميرا أو الصور) وأنا آخد التوقيع منها وأشيل الورقة
  Future<String?> _pad(String title, {String? hint, String? nameInit, ValueChanged<String>? onName}) async {
    final how = await showModalBottomSheet<String>(context: context, builder: (ctx) => Directionality(textDirection: Tr.dir, child: SafeArea(child: Wrap(children: [
      Padding(padding: const EdgeInsets.fromLTRB(16, 14, 16, 4), child: Text(title, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16))),
      if (onName == null && Ct.sigs(S).isNotEmpty) ListTile(leading: const Text('📂', style: TextStyle(fontSize: 20)), title: const Text('من التوقيعات المحفوظة'), subtitle: Text('${Ct.sigs(S).length} توقيع محفوظ'), onTap: () => Navigator.pop(ctx, 'saved')),
      ListTile(leading: const Text('✍️', style: TextStyle(fontSize: 20)), title: const Text('أرسم التوقيع بصباعي'), onTap: () => Navigator.pop(ctx, 'draw')),
      ListTile(leading: const Text('📷', style: TextStyle(fontSize: 20)), title: const Text('صوّر التوقيع على ورقة'), subtitle: const Text('وقّع على ورقة بيضا بقلم غامق وصوّرها'), onTap: () => Navigator.pop(ctx, 'cam')),
      ListTile(leading: const Text('🖼', style: TextStyle(fontSize: 20)), title: const Text('صورة التوقيع من الصور'), onTap: () => Navigator.pop(ctx, 'gal')),
      const SizedBox(height: 8),
    ]))));
    if (how == null || !mounted) return null;
    if (how == 'saved') return _pickSaved(title);
    if (how == 'draw') return showDialog<String>(context: context, builder: (_) => _SigPad(title: title, hint: hint, nameInit: nameInit, onName: onName));
    XFile? x;
    try { x = await ImagePicker().pickImage(source: how == 'cam' ? ImageSource.camera : ImageSource.gallery, maxWidth: 1600, maxHeight: 1600, imageQuality: 88); } catch (e) { if (mounted) toast(context, '⚠️ مقدرتش أفتح الصور/الكاميرا: $e'); return null; }
    if (x == null || !mounted) return null;
    setState(() => busy = true);
    String? img;
    try { img = await SigImg.extract(await x.readAsBytes()); } catch (_) {} finally { if (mounted) setState(() => busy = false); }
    if (!mounted) return null;
    if (img == null) { toast(context, '⚠️ ملقيتش توقيع واضح في الصورة — وقّع بقلم غامق على ورقة بيضا وصوّرها قريب'); return null; }
    final nm = TextEditingController(text: nameInit ?? '');
    final ok = await showDialog<bool>(context: context, builder: (ctx) => Directionality(textDirection: Tr.dir, child: AlertDialog(
      title: const Text('✅ ده التوقيع اللي أخدته من الصورة'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(height: 150, width: double.infinity, padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: kBd)), child: Image.memory(base64Decode(img!.split(',').last), fit: BoxFit.contain)),
        if (onName != null) Padding(padding: const EdgeInsets.only(top: 10), child: TextField(controller: nm, decoration: const InputDecoration(labelText: 'اسم التوقيع', border: OutlineInputBorder()))),
      ]),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حطه على العقد'))],
    )));
    if (ok != true) return null;
    onName?.call(nm.text);
    return img;
  }

  Future<void> _newSig() async {
    var nm = str(f['ll']).split(' ').take(2).join(' '); if (nm.isEmpty) nm = 'المؤجر';
    final img = await _pad('✍️ اكتب توقيعك', nameInit: nm, onName: (x) => nm = x); if (img == null) return;
    final s = {'id': DateTime.now().microsecondsSinceEpoch.toRadixString(36), 'n': nm.trim().isEmpty ? 'توقيع' : nm.trim(), 'img': img};
    Ct.sigs(S); (S['sigs'] as List).add(s); c['sig'] = s['id']; await _save('✍️ توقيع جديد');
    if (mounted) toast(context, '✅ اتحفظ التوقيع واتحط على العقد');
  }
  Future<void> _delSig(Obj s) async {
    if (!await confirmDlg(context, 'تحذف توقيع «${str(s['n'])}»؟', ok: '🗑 احذف')) return;
    (S['sigs'] as List).removeWhere((x) => x is Map && x['id'] == s['id']); if (c['sig'] == s['id']) c['sig'] = ''; await _save('🗑 حذف توقيع');
  }
  /// 📂 اختار توقيع من المحفوظين
  Future<String?> _pickSaved(String title) => showModalBottomSheet<String>(context: context, isScrollControlled: true, builder: (ctx) => Directionality(textDirection: Tr.dir, child: SafeArea(child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('📂 $title — اختار توقيع', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
          const SizedBox(height: 10),
          Flexible(child: GridView.count(crossAxisCount: 2, shrinkWrap: true, mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: 1.75, children: [
            for (final g in Ct.sigs(S)) InkWell(borderRadius: BorderRadius.circular(14), onTap: () => Navigator.pop(ctx, str(g['img'])), child: Container(
              padding: const EdgeInsets.all(6), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: kBd, width: 1.5)),
              child: Column(mainAxisSize: MainAxisSize.min, children: [Flexible(child: _b64(str(g['img']))), Text(str(g['n']), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800))]))),
          ])),
        ]),
      ))));

  /// 💾 تحفظ التوقيع ده في توقيعاتك؟ (عشان تستخدمه في عقود تانية)
  Future<void> _askSave(String img, String nm0) async {
    if (Ct.sigs(S).any((g) => g['img'] == img)) return; // محفوظ أصلاً
    final t = TextEditingController(text: nm0);
    final ok = await showDialog<bool>(context: context, builder: (ctx) => Directionality(textDirection: Tr.dir, child: AlertDialog(
      title: const Text('💾 تحفظ التوقيع ده؟'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        const Text('عشان تستخدمه في العقود الجاية من غير ما يوقّع تاني.', style: TextStyle(color: kMuted, fontSize: 13)),
        const SizedBox(height: 10),
        SizedBox(height: 70, child: _b64(img, h: 70)),
        const SizedBox(height: 10),
        TextField(controller: t, decoration: const InputDecoration(labelText: 'اسم صاحب التوقيع', border: OutlineInputBorder())),
      ]),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('لأ')), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('💾 احفظه'))],
    )));
    if (ok != true) return;
    Ct.sigs(S); (S['sigs'] as List).add({'id': DateTime.now().microsecondsSinceEpoch.toRadixString(36), 'n': t.text.trim().isEmpty ? nm0 : t.text.trim(), 'img': img});
    await _save('💾 حفظ توقيع'); if (mounted) toast(context, '✅ اتحفظ في التوقيعات');
  }

  Future<void> _tSign() async {
    final img = await _pad('✍️ توقيع المستأجر', hint: 'خلي المستأجر يوقّع بصباعه في المربع.'); if (img == null) return;
    c['tsig'] = img; await _save();
    if (mounted) await _askSave(img, str(f['tn']).isEmpty ? 'المستأجر' : str(f['tn']).split(' ').take(2).join(' '));
  }
  Future<void> _wSign() async {
    final w = await pickDlg(context, '✍️ توقيع الشهود', [['1', 'الشاهد الأول'], ['2', 'الشاهد التاني']], '1'); if (w == null) return;
    final img = await _pad('✍️ توقيع ${w == '1' ? 'الشاهد الأول' : 'الشاهد التاني'}'); if (img == null) return;
    final W = (c['wsig'] is Map<String, dynamic>) ? c['wsig'] as Map<String, dynamic> : (c['wsig'] = <String, dynamic>{}); W[w] = img; await _save();
    if (mounted) toast(context, '✅ توقيع الشاهد ${w == '1' ? 'الأول' : 'التاني'} اتحط على العقد');
    if (mounted) await _askSave(img, w == '1' ? 'الشاهد الأول' : 'الشاهد التاني');
  }

  /* ───────── سجّله عقد مستأجر ───────── */
  Future<void> _toLease() async {
    _flush(); await _save(); if (!mounted) return;
    final cc = c; if (await ctRegister(context, S, cc)) { if (c['aid'] == cc['aid']) c['reg'] = cc['reg']; await _save(); }
    if (mounted) setState(() {});
  }
  /// 💾 حفظ بإيدك (هو بيتحفظ لوحده كمان)
  Future<void> _keep() async {
    _flush();
    if (!CtArc.worth(c)) { toast(context, 'اكتب اسم المستأجر الأول عشان العقد يتحفظ باسمه'); return; }
    await _save(); if (mounted) toast(context, '✅ عقد ${str(f['tn'])} محفوظ في «العقود المحفوظة»');
  }

  /* ───────── الشكل ───────── */
  Widget _seg(List<List<String>> o, String cur, ValueChanged<String> on) => Row(children: [
        for (var i = 0; i < o.length; i++) ...[if (i > 0) const SizedBox(width: 8), Expanded(child: _opt(o[i][1], cur == o[i][0], () => on(o[i][0])))],
      ]);

  /// زرار اختيار واضح (الكلام دايماً باين — أبيض على أزرق أو غامق على أبيض)
  Widget _opt(String t, bool on, VoidCallback tap) => InkWell(
        borderRadius: BorderRadius.circular(14), onTap: tap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 40), padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7), alignment: Alignment.center,
          decoration: BoxDecoration(color: on ? const Color(0xFF2563EB) : Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: on ? const Color(0xFF2563EB) : const Color(0xFFC9D2DE), width: 1.2)),
          child: FittedBox(fit: BoxFit.scaleDown, child: Text(t, textAlign: TextAlign.center, maxLines: 1, style: TextStyle(color: on ? Colors.white : kInk, fontWeight: FontWeight.w800, fontSize: 13.5))),
        ),
      );
  Widget _mini(String t, bool on, VoidCallback tap) => InkWell(
        borderRadius: BorderRadius.circular(99), onTap: tap,
        child: Container(padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5), decoration: BoxDecoration(color: on ? const Color(0xFF2563EB) : const Color(0xFFF1F4F9), borderRadius: BorderRadius.circular(99), border: Border.all(color: on ? const Color(0xFF2563EB) : const Color(0xFFD5DCE6))),
          child: Text(t, style: TextStyle(color: on ? Colors.white : kInk, fontWeight: FontWeight.w800, fontSize: 12.5))),
      );
  /// قسم بيتطوي: سطر واحد فيه ملخصه، ويتفتح لما تدوس عليه
  final Set<String> _open = {};
  /// لون وحالة كل قسم
  static const _fc = {'ll': Color(0xFF2563EB), 'tn': Color(0xFF0EA5E9), 'rent': Color(0xFF0F766E), 'pay': Color(0xFFD97706), 'chq': Color(0xFF9333EA), 'dep': Color(0xFFDB2777), 'ed': Color(0xFF7C3AED), 'sig': Color(0xFF16A34A)};
  bool? _ok(String id) {
    bool has(List<String> ks) => ks.every((k) => str(f[k]).trim().isNotEmpty);
    switch (id) {
      case 'll': return has(['ll']);
      case 'tn': return has(['tn', 'tid', 'ph']);
      case 'rent': return has(['sub', 'st', 'en', 'mo']);
      case 'pay': return Ct.rm(S) == 'm' ? has(['rent']) : lst(f['pays']).isNotEmpty;
      case 'chq': return n0(f['cq']) > 0 || str(f['chq']).trim().isNotEmpty;
    }
    return null;
  }
  Widget _fold(String id, String title, String sum, List<Widget> kids) {
    final on = _open.contains(id); final col = _fc[id] ?? kAc; final ok = _ok(id);
    final m = RegExp(r'^(\S+)\s+(.*)$').firstMatch(title); final ic = m?.group(1) ?? '•', tt = m?.group(2) ?? title;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: on ? col.withOpacity(.55) : const Color(0xFFE6EAF0), width: on ? 1.6 : 1),
          boxShadow: [BoxShadow(color: (on ? col : kNavy).withOpacity(on ? .12 : .05), blurRadius: on ? 16 : 10, offset: const Offset(0, 4), spreadRadius: -4)]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        InkWell(borderRadius: BorderRadius.circular(18), onTap: () => setState(() => on ? _open.remove(id) : _open.add(id)), child: Padding(padding: const EdgeInsets.fromLTRB(12, 11, 10, 11), child: Row(children: [
          Container(width: 40, height: 40, alignment: Alignment.center, decoration: BoxDecoration(color: col.withOpacity(.12), borderRadius: BorderRadius.circular(12)), child: Text(ic, style: const TextStyle(fontSize: 19))),
          const SizedBox(width: 11),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Row(children: [
              Flexible(child: Text(tt, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15, color: kNavy))),
              if (ok != null) ...[const SizedBox(width: 6), Icon(ok ? Icons.check_circle : Icons.error_outline, size: 16, color: ok ? const Color(0xFF16A34A) : const Color(0xFFF59E0B))],
            ]),
            if (!on && sum.trim().isNotEmpty) Padding(padding: const EdgeInsets.only(top: 2), child: Text(sum, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Color(0xFF5B6B7F), fontSize: 12.5, fontWeight: FontWeight.w600, height: 1.4))),
            if (!on && sum.trim().isEmpty && ok == false) const Padding(padding: EdgeInsets.only(top: 2), child: Text('دوس واملا البيانات', style: TextStyle(color: Color(0xFFB45309), fontSize: 12, fontWeight: FontWeight.w700))),
          ])),
          AnimatedRotation(turns: on ? .5 : 0, duration: const Duration(milliseconds: 180), child: Container(padding: const EdgeInsets.all(3), decoration: BoxDecoration(color: on ? col.withOpacity(.12) : const Color(0xFFF1F4F8), shape: BoxShape.circle), child: Icon(Icons.expand_more, size: 20, color: on ? col : kMuted))),
        ]))),
        if (on) ...[
          Container(height: 1, margin: const EdgeInsets.symmetric(horizontal: 12), color: const Color(0xFFEEF1F5)),
          Padding(padding: const EdgeInsets.fromLTRB(12, 12, 12, 6), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: kids)),
        ],
      ]),
    );
  }

  /// عنوان خطوة مرقّم
  Widget _step(int n, String t, Color col, [String? sub]) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 14, 4, 8),
        child: Row(children: [
          Container(width: 26, height: 26, alignment: Alignment.center, decoration: BoxDecoration(gradient: LinearGradient(colors: [col, Color.lerp(col, Colors.white, .25)!]), shape: BoxShape.circle, boxShadow: [BoxShadow(color: col.withOpacity(.35), blurRadius: 8, offset: const Offset(0, 3))]),
              child: Text('$n', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 13))),
          const SizedBox(width: 9),
          Text(t, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: kNavy)),
          if (sub != null) ...[const SizedBox(width: 8), Flexible(child: Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: kMuted, fontSize: 12, fontWeight: FontWeight.w600)))],
        ]),
      );

  /// كارت أبيض بسيط لمجموعة خيارات
  Widget _panel(List<Widget> kids) => Container(
        margin: const EdgeInsets.only(bottom: 10), padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFFE6EAF0)), boxShadow: [BoxShadow(color: kNavy.withOpacity(.05), blurRadius: 10, offset: const Offset(0, 4), spreadRadius: -4)]),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: kids),
      );
  Widget _quick(IconData ic, String t, String sub, Color col, VoidCallback on) => Material(
        color: Colors.white, borderRadius: BorderRadius.circular(16),
        child: InkWell(borderRadius: BorderRadius.circular(16), onTap: on, child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), border: Border.all(color: col.withOpacity(.25))),
          child: Row(children: [
            Container(width: 34, height: 34, decoration: BoxDecoration(color: col.withOpacity(.12), borderRadius: BorderRadius.circular(10)), child: Icon(ic, color: col, size: 19)),
            const SizedBox(width: 8),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13, color: kNavy)),
              Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: kMuted, fontSize: 11.5, fontWeight: FontWeight.w600)),
            ])),
          ]),
        )),
      );
  Widget _lbl(String t) => Padding(padding: const EdgeInsets.only(bottom: 7), child: Text(t, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: Color(0xFF3D5568))));

  Widget _pair(Widget a, Widget b) => Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: a), const SizedBox(width: 8), Expanded(child: b)]);
  String _j(List<String> l) => l.where((x) => x.trim().isNotEmpty).join(' • ');

  Widget _sec(String t) => Padding(padding: const EdgeInsets.only(top: 8, bottom: 6), child: Text(t, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14.5, color: kNavy)));

  Widget _fld(String k, {String? label, bool num = false, String? hint}) {
    final lb = label ?? Ct.lb[k] ?? k;
    if (k == 'st' || k == 'en') {
      return Padding(padding: const EdgeInsets.only(bottom: 8), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        InkWell(onTap: () async { final d = await showDatePicker(context: context, initialDate: DateTime.tryParse(str(f[k])) ?? DateTime.now(), firstDate: DateTime(2020), lastDate: DateTime(2040)); if (d != null) _set(k, iso(d)); },
          child: InputDecorator(decoration: InputDecoration(labelText: lb, border: const OutlineInputBorder(), isDense: true, contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10), suffixIcon: const Icon(Icons.calendar_month, size: 20), suffixIconConstraints: const BoxConstraints(minWidth: 36, minHeight: 20)), child: Text(str(f[k]).isEmpty ? '—' : Ct.dm(str(f[k]))))),
        if (k == 'st') Align(alignment: AlignmentDirectional.centerStart, child: TextButton(style: TextButton.styleFrom(visualDensity: VisualDensity.compact, padding: const EdgeInsets.symmetric(horizontal: 6), tapTargetSize: MaterialTapTargetSize.shrinkWrap), onPressed: () { c['d'] = Ct.dmy(); _set('st', iso(DateTime.now())); toast(context, '📅 تاريخ العقد: ${c['d']}'); }, child: const Text('📅 العقد بتاريخ النهارده'))),
      ]));
    }
    final t = _c(k); final ltr = num || k == 'ph' || k == 'tid' || k == 'lid' || k == 'cq'; final pk = k == 'll' || k == 'lid' || k == 'sub';
    final w = Padding(padding: const EdgeInsets.only(bottom: 8), child: Focus(
      skipTraversal: true,
      onFocusChange: (on) {
        if (on) { _editing = k; if (t.selection.baseOffset <= 0) t.selection = TextSelection.collapsed(offset: t.text.length); } // المؤشر في آخر الكلام
        else if (_editing == k) { _editing = null; }
      },
      child: TextField(
      controller: t, textInputAction: TextInputAction.next, textDirection: ltr ? TextDirection.ltr : null, textAlign: ltr ? TextAlign.right : TextAlign.start,
      readOnly: pk && t.text.isEmpty && _editing != k, // فاضية: الدوسة بتفتح الاختيارات
      onTap: () { if (pk && t.text.isEmpty) { _pickF(k); return; } if (t.selection.isCollapsed && t.selection.baseOffset == 0 && t.text.isNotEmpty) t.selection = TextSelection.collapsed(offset: t.text.length); }, keyboardType: num ? const TextInputType.numberWithOptions(decimal: true) : (k == 'ph' ? TextInputType.phone : TextInputType.text),
      style: const TextStyle(fontSize: 14),
      decoration: InputDecoration(labelText: lb, hintText: hint, border: const OutlineInputBorder(), isDense: true, contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          suffixIcon: pk ? ExcludeFocus(child: IconButton(tooltip: 'اختار', visualDensity: VisualDensity.compact, icon: const Icon(Icons.arrow_drop_down_circle_outlined, size: 21, color: kAc), onPressed: () => _pickF(k))) : t.text.isEmpty ? null : ExcludeFocus(child: IconButton(tooltip: 'امسح', visualDensity: VisualDensity.compact, icon: const Icon(Icons.close, size: 18, color: kMuted), onPressed: () { _deb?.cancel(); t.clear(); _set(k, ''); })),
          suffixIconConstraints: const BoxConstraints(minWidth: 36, minHeight: 20)),
      // بيتحفظ وانت بتكتب/بتمسح (من غير ما تحتاج تدوس برّه)
      onChanged: (x) { final had = x.isNotEmpty; _deb?.cancel(); _deb = Timer(const Duration(milliseconds: 700), () => _set(k, t.text)); if (had != (str(f[k]).isNotEmpty)) setState(() {}); },
      onSubmitted: (x) { _deb?.cancel(); _set(k, x); }, onTapOutside: (_) { FocusManager.instance.primaryFocus?.unfocus(); _deb?.cancel(); _set(k, t.text); }, onEditingComplete: () { _deb?.cancel(); _set(k, t.text); _nextField(); },
    )));
    // ✍️ ينبهك وانت بتكتب لو الموبايل أو الهوية متسجلين عند حد تاني
    if (k != 'ph' && k != 'tid') return w;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [w, DupHint(Listenable.merge([t, _c('tn'), _c('tid')]), () => Dup.live(S, k, t.text, name: _c('tn').text, tid: _c('tid').text))]);
  }

  /// ✓ في الكيبورد: يثبّت اللي اتكتب وينقل على الخانة اللي بعدها (يعدّي الزراير) — لو مفيش، يقفل الكيبورد
  void _nextField() {
    final cur = FocusManager.instance.primaryFocus; final sc = cur?.nearestScope;
    if (cur == null || sc == null) return;
    // خانات الكتابة بترتيبها في الصفحة (من فوق لتحت)
    final L = [for (final n in sc.traversalDescendants) if (n.context?.findAncestorWidgetOfExactType<EditableText>() != null) n];
    final i = L.indexOf(cur);
    if (i >= 0 && i + 1 < L.length) { L[i + 1].requestFocus(); final cx = L[i + 1].context; if (cx != null) Scrollable.ensureVisible(cx, alignment: .3, duration: const Duration(milliseconds: 250)); return; }
    cur.unfocus();
  }

  Widget _chip(String t, Color c0, VoidCallback on) => Expanded(child: InkWell(borderRadius: BorderRadius.circular(99), onTap: busy ? null : on, child: Container(
        padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 6), alignment: Alignment.center,
        decoration: BoxDecoration(color: c0.withOpacity(.08), borderRadius: BorderRadius.circular(99), border: Border.all(color: c0.withOpacity(.45), width: 1.4)),
        child: FittedBox(fit: BoxFit.scaleDown, child: Text(t, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5))),
      )));

  Widget _sigTile({Widget? child, required VoidCallback onTap, bool on = false, VoidCallback? onDel}) => Stack(clipBehavior: Clip.none, children: [
        InkWell(borderRadius: BorderRadius.circular(16), onTap: onTap, child: Container(
          height: 76, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: on ? const Color(0xFF2563EB) : const Color(0xFFD6DAE2), width: on ? 3 : 1.5), boxShadow: on ? const [BoxShadow(color: Color(0x332563EB), blurRadius: 10)] : null),
          alignment: Alignment.center, padding: const EdgeInsets.all(6), child: child,
        )),
        if (onDel != null) Positioned(top: -8, left: -8, child: InkWell(onTap: onDel, child: Container(width: 30, height: 30, decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, border: Border.all(color: const Color(0xFFE5A0A0))), child: const Icon(Icons.close, color: kRed, size: 18)))),
      ]);

  /* ───── 🪪 صور الهويات + 📁 العقود المحفوظة ───── */
  static List<List<String>> idsOf(Map c) => [
        for (final k in ['tn', 'll']) if (truthy(obj(c['img'])?[k])) [k == 'tn' ? 'هوية المستأجر' : 'هوية المؤجر', 'f:${obj(c['img'])![k]}'],
        if (!truthy(obj(c['img'])?['tn']) && truthy(obj(obj(c['ids'])?['tn'])?['img'])) ['هوية المستأجر', 'b:${obj(obj(c['ids'])!['tn'])!['img']}'],
      ];
  static Future<Uint8List?> idBytes(String r) async {
    if (r.startsWith('b:')) { final d = r.substring(2); try { return base64Decode(d.substring(d.indexOf(',') + 1)); } catch (_) { return null; } }
    return CtArc.img(r.substring(2));
  }
  Widget _idThumbs() {
    final L = idsOf(c); if (L.isEmpty) return const SizedBox();
    return Padding(padding: const EdgeInsets.only(top: 10), child: Row(children: [
      const Text('🪪 المحفوظ: ', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5, color: Color(0xFF3D5568))),
      for (final x in L) Padding(padding: const EdgeInsetsDirectional.only(end: 8), child: IdThumb(x[1], x[0], key: ValueKey(x[1]))),
    ]));
  }

  Future<void> _arcPage() async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CtArcPage()));
    tc.clear(); if (mounted) setState(() => v++);
  }

  Widget _b64(String d, {double h = 52}) { try { return Image.memory(base64Decode(d.substring(d.indexOf(',') + 1)), height: h, fit: BoxFit.contain); } catch (_) { return const SizedBox(); } }

  @override
  Widget build(BuildContext context) {
    final t = Ct.tpl(S);
    final miss = Ct.missing(S), iss = Ct.issues(S); final sigs = Ct.sigs(S); final cur = str(c['sig']); final W = obj(c['wsig']) ?? {};
    final body = ListView(padding: const EdgeInsets.fromLTRB(12, 12, 12, 40), children: [
      // ───── الهيدر: حالة العقد ─────
      Builder(builder: (_) {
        const need = 9; final done = (need - miss.length).clamp(0, need); final pc = done / need;
        final nm = str(f['tn']).trim();
        return Container(
          margin: const EdgeInsets.only(bottom: 4), padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
          decoration: BoxDecoration(gradient: const LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft, colors: [Color(0xFF14213D), Color(0xFF1E3A5F), Color(0xFF0F766E)]), borderRadius: BorderRadius.circular(22),
              boxShadow: [BoxShadow(color: const Color(0xFF14213D).withOpacity(.25), blurRadius: 20, offset: const Offset(0, 8), spreadRadius: -6)]),
          child: Row(children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('📝 عقد إيجار للعميل', style: TextStyle(color: Color(0xFF99F6E4), fontWeight: FontWeight.w800, fontSize: 12.5)),
              const SizedBox(height: 4),
              Text(nm.isEmpty ? 'عقد جديد' : nm, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 19)),
              if (str(f['sub']).trim().isNotEmpty) Padding(padding: const EdgeInsets.only(top: 2), child: Text(str(f['sub']), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Color(0xFFCBD5E1), fontSize: 12.5, fontWeight: FontWeight.w600))),
              const SizedBox(height: 10),
              Wrap(spacing: 6, runSpacing: 6, children: [
                for (final x in [t == 'b' ? '🏠 فاضي' : '🛋️ مفروش', const {'ar': '🌐 عربي', 'en': '🌐 English', 'bi': '🌐 عربي + English'}[Ct.cl(S)]!, if (truthy(f['rent'])) '💰 ${f['rent']} درهم', if (truthy(f['mo'])) '📅 ${f['mo']} شهر'])
                  Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4), decoration: BoxDecoration(color: Colors.white.withOpacity(.12), borderRadius: BorderRadius.circular(99), border: Border.all(color: Colors.white.withOpacity(.18))), child: Text(x, style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w700))),
              ]),
            ])),
            const SizedBox(width: 12),
            SizedBox(width: 74, height: 74, child: Stack(alignment: Alignment.center, children: [
              SizedBox(width: 74, height: 74, child: CircularProgressIndicator(value: pc, strokeWidth: 7, backgroundColor: Colors.white.withOpacity(.15), valueColor: AlwaysStoppedAnimation(pc >= 1 ? const Color(0xFF4ADE80) : const Color(0xFFFBBF24)), strokeCap: StrokeCap.round)),
              Column(mainAxisSize: MainAxisSize.min, children: [
                Text('${(pc * 100).round()}%', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 17)),
                Text(pc >= 1 ? 'جاهز' : 'مكتمل', style: const TextStyle(color: Color(0xFFCBD5E1), fontSize: 10.5, fontWeight: FontWeight.w700)),
              ]),
            ])),
          ]),
        );
      }),
      const SizedBox(height: 8),
      Row(children: [
        Expanded(child: _quick(Icons.folder_open_rounded, 'العقود المحفوظة', '${CtArc.all(S).length}', const Color(0xFF0F766E), _arcPage)),
        const SizedBox(width: 8),
        Expanded(child: _quick(Icons.person_search_rounded, 'من عقد مستأجر', 'تعبئة سريعة', const Color(0xFF2563EB), _fill)),
        const SizedBox(width: 8),
        Expanded(child: _quick(Icons.library_books_rounded, 'النماذج', '${Ct.tpls(S).length} نسخة', const Color(0xFF7C3AED), _tplSheet)),
      ]),
      // ───── 0) إعدادات العقد ─────
      _step(1, 'نوع العقد ولغته', const Color(0xFF14213D)),
      _panel([
        _seg([['a', '🛋️ مفروش'], ['b', '🏠 فاضي']], t, (x) async { Ct.switchTpl(S, x); tc.clear(); await _save(); if (mounted) toast(context, x == 'b' ? '🏠 عقد فاضي' : '🛋️ عقد مفروش'); }),
        const SizedBox(height: 12),
        _lbl('🌐 لغة العقد'),
        _seg([['ar', 'عربي'], ['en', 'English'], ['bi', 'عربي + EN']], Ct.cl(S), _lang),
      ]),
      // ───── 1) الأطراف ─────
      _step(2, 'الأطراف', const Color(0xFF2563EB), 'املاها بالكاميرا أو بإيدك'),
      _panel([
        _lbl('📷 صوّر وأنا أملا البيانات لوحدي'),
        Row(children: [_chip('🪪 هوية المؤجر', const Color(0xFF2563EB), () => _readId(true)), const SizedBox(width: 6), _chip('🪪 هوية المستأجر', kGreen, () => _readId(false)), const SizedBox(width: 6), _chip('📱 الموبايل', kTerra, _readPhone)]),
        if (busy) const Padding(padding: EdgeInsets.only(top: 8), child: LinearProgressIndicator()),
        _idThumbs(),
      ]),
        _fold('ll', '👤 المؤجر', _j([str(f['ll']), str(f['lid'])]), [_fld('ll'), _fld('lid')]),
        _fold('tn', '🧑 المستأجر', _j([str(f['tn']), str(f['nat']), str(f['ph'])]), [_fld('tn'), _fld('tid'), _fld('nat'), _fld('ph', hint: 'مثال: 0501234567')]),
        _step(3, 'الإيجار والدفع', const Color(0xFFD97706)),
        _fold('rent', '🏠 الإيجار', _j([str(f['sub']), '${Ct.dm(str(f['st']))} ← ${Ct.dm(str(f['en']))}', str(f['mo']).isEmpty ? '' : '${f['mo']} شهر']), [_fld('sub'), _pair(_fld('st'), _fld('en')), _fld('mo', num: true)]),
        // ───── طريقة الإيجار: شهري ولا دفعات ─────
        _fold('pay', '💰 طريقة الإيجار', Ct.rm(S) == 'm' ? _j(['شهري', str(f['rent']).isEmpty ? '' : '${f['rent']} درهم', str(f['due']).isEmpty ? '' : 'يوم ${f['due']}']) : _j(['دفعات', '${lst(f['pays']).length} دفعة', str(f['tot']).isEmpty ? '' : 'إجمالي ${f['tot']}']), [
        _seg([['m', '📅 إيجار شهري'], ['p', '💵 دفعات']], Ct.rm(S), (x) async { f['rm'] = x; if (x == 'p' && lst(f['pays']).isEmpty && (n0(f['tot']) > 0 || n0(f['rent']) > 0)) Ct.autoPays(S); if (x == 'm') f['pn'] = ''; tc.clear(); await _save(); }),
        const SizedBox(height: 12),
        if (Ct.rm(S) == 'm') ...[
          _pair(_fld('rent', num: true), _fld('due', num: true)),
          _fld('tot', label: 'إجمالي الإيجار (الإيجار × الشهور)', num: true),
        ] else ...[
          _fld('tot', label: 'إجمالي الإيجار', num: true),
          Row(children: [Expanded(child: _fld('pn', label: 'عدد الدفعات', num: true)), const SizedBox(width: 8), Expanded(child: Padding(padding: const EdgeInsets.only(bottom: 8), child: OutlinedButton(style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(40)), onPressed: () async { FocusManager.instance.primaryFocus?.unfocus(); for (final k in ['tot', 'pn']) { f[k] = _c(k).text; } c['paysMan'] = false; Ct.autoPays(S); await _save(); if (mounted) toast(context, '✅ اتوزّع ${money(n0(f['tot']))} على ${lst(f['pays']).length} دفعات من ${Ct.dm(str(f['st']))} لـ ${Ct.dm(str(f['en']))}'); }, child: const Text('🧮 وزّع الإجمالي', style: TextStyle(color: kInk, fontWeight: FontWeight.w800)))))]),
          for (var i = 0; i < lst(f['pays']).length; i++) Builder(builder: (_) {
            final P = obj(lst(f['pays'])[i])!;
            return Padding(padding: const EdgeInsets.only(bottom: 8), child: Row(children: [
              SizedBox(width: 22, child: Text('${i + 1}', style: const TextStyle(fontWeight: FontWeight.w900))),
              Expanded(flex: 3, child: TextFormField(key: ValueKey('pa$i${P['a']}$v'), initialValue: str(P['a']), keyboardType: TextInputType.number, textDirection: TextDirection.ltr, textAlign: TextAlign.right, decoration: const InputDecoration(labelText: 'المبلغ', isDense: true, border: OutlineInputBorder()), onChanged: (x) { P['a'] = double.tryParse(x)?.round() ?? ''; c['paysMan'] = true; }, onTapOutside: (_) { FocusManager.instance.primaryFocus?.unfocus(); _save(); })),
              const SizedBox(width: 6),
              Expanded(flex: 3, child: InkWell(onTap: () async { final d = await showDatePicker(context: context, initialDate: DateTime.tryParse(str(P['d'])) ?? DateTime.now(), firstDate: DateTime(2020), lastDate: DateTime(2040)); if (d != null) { P['d'] = iso(d); c['paysMan'] = true; await _save(); } }, child: InputDecorator(decoration: const InputDecoration(labelText: 'التاريخ', isDense: true, border: OutlineInputBorder()), child: FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart, child: Text(str(P['d']).isEmpty ? '—' : Ct.dm(str(P['d'])), maxLines: 1, style: const TextStyle(fontSize: 14)))))),
              const SizedBox(width: 6),
              DropdownButton<String>(value: ['تحويل', 'شيك', 'كاش'].contains(P['m']) ? P['m'] : 'شيك', items: [for (final m in ['تحويل', 'شيك', 'كاش']) DropdownMenuItem(value: m, child: Text(m))], onChanged: (m) async { P['m'] = m; await _save(); }),
              IconButton(onPressed: () async { (f['pays'] as List).removeAt(i); f['pn'] = lst(f['pays']).length; c['paysMan'] = true; tc.remove('pn'); await _save(); }, icon: const Icon(Icons.close, color: kRed)),
            ]));
          }),
          Align(alignment: AlignmentDirectional.centerStart, child: OutlinedButton(onPressed: () async { if (f['pays'] is! List) f['pays'] = []; (f['pays'] as List).add({'a': '', 'd': '', 'm': 'شيك'}); f['pn'] = lst(f['pays']).length; c['paysMan'] = true; tc.remove('pn'); await _save(); }, child: const Text('➕ دفعة', style: TextStyle(color: kInk, fontWeight: FontWeight.w800)))),
        ],
        ]),
        // ───── الشيكات: انت بتحدد عددها ─────
        _fold('chq', '🧾 الشيكات', n0(f['cq']) > 0 ? Ct.chqTxt(f, false) : str(f['chq']), [
        Row(children: [
          Expanded(child: _fld('cq', label: 'عدد الشيكات', num: true, hint: 'مثال: 1')),
          const SizedBox(width: 8),
          Expanded(child: Padding(padding: const EdgeInsets.only(bottom: 8), child: _opt(truthy(f['cqd']) ? '✅ + شيك تأمين' : '+ شيك تأمين', truthy(f['cqd']), () async { f['cqd'] = !truthy(f['cqd']); await _save(); }))),
        ]),
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (final q in [1, 2, 3, 4, 6, 12]) _mini(q == 1 ? 'شيك واحد' : '$q', n0(f['cq']).round() == q, () async { f['cq'] = '$q'; tc.remove('cq'); await _save(); }),
          if (Ct.rm(S) == 'p' && lst(f['pays']).isNotEmpty) _mini('بعدد الدفعات (${lst(f['pays']).length})', n0(f['cq']).round() == lst(f['pays']).length, () async { f['cq'] = '${lst(f['pays']).length}'; tc.remove('cq'); await _save(); }),
          if (Ct.rm(S) == 'm' && n0(f['mo']) > 0) _mini('شيك كل شهر (${n0(f['mo']).round()})', n0(f['cq']).round() == n0(f['mo']).round(), () async { f['cq'] = '${n0(f['mo']).round()}'; tc.remove('cq'); await _save(); }),
        ]),
        const SizedBox(height: 8),
        if (n0(f['cq']) > 0) Text('في العقد: ${Ct.chqTxt(f, Ct.en(S))}', style: const TextStyle(color: kMuted, fontWeight: FontWeight.w700))
        else _fld('chq', label: 'أو اكتب الشيكات بنفسك (زي ما هتتكتب في العقد)'),
        ]),
        if (t == 'b') _fold('dep', '🔐 التأمين', str(f['dep']).isEmpty ? 'مفيش' : '${f['dep']} • ${f['depT'] == 'cash' ? 'كاش' : 'شيك'}', [
          Row(children: [Expanded(child: _fld('dep', label: 'التأمين (مبلغ)', num: true)), const SizedBox(width: 8), Expanded(child: Padding(padding: const EdgeInsets.only(bottom: 8), child: _seg([['chq', 'شيك'], ['cash', 'كاش']], f['depT'] == 'cash' ? 'cash' : 'chq', (x) async { f['depT'] = x; await _save(); })))]),
        ]),

      // ───── 4) شكل العقد والتوقيعات ─────
      _step(4, 'شكل العقد والتوقيعات', const Color(0xFF7C3AED)),
      _editCard(),
      _fold('sig', '✍️ التوقيعات', _j(['المؤجر ${Ct.landlordSig(S) != null ? '✓' : '✗'}', 'المستأجر ${truthy(c['tsig']) ? '✓' : '✗'}', 'الشهود ${[for (final w in ['1', '2']) if (truthy(obj(c['wsig'])?[w])) w].length}/2']), [
        const Text('📂 التوقيعات المحفوظة — دوس على توقيع يتحط كتوقيع المؤجر. توقيع المستأجر والشهود: يوقّعوا أو اختار من المحفوظين، وبعدها تقدر تحفظه.', style: TextStyle(color: kMuted, fontSize: 12.5)),
        const SizedBox(height: 10),
        GridView.count(crossAxisCount: 3, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), mainAxisSpacing: 8, crossAxisSpacing: 8, childAspectRatio: 1.5, children: [
          for (final s in sigs) _sigTile(on: s['id'] == cur, onTap: () async { c['sig'] = s['id']; await _save(); }, onDel: () => _delSig(s), child: Column(mainAxisSize: MainAxisSize.min, children: [Flexible(child: _b64(str(s['img']))), Text(str(s['n']), style: const TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF555B66)))])),
          _sigTile(onTap: _newSig, child: const Text('➕ توقيع جديد', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14, color: Color(0xFF1473E6)))),
          if (cur.isNotEmpty) _sigTile(onTap: () async { c['sig'] = ''; await _save(); }, child: const Text('بدون توقيع', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: Color(0xFF667080)))),
        ]),
        const SizedBox(height: 12),
        if (truthy(c['tsig'])) Padding(padding: const EdgeInsets.only(bottom: 8), child: Row(children: [const Text('توقيع المستأجر: ', style: TextStyle(fontWeight: FontWeight.w800)), _b64(str(c['tsig']), h: 40)])),
        Wrap(spacing: 8, runSpacing: 8, children: [
          OutlinedButton(onPressed: _tSign, child: Text(truthy(c['tsig']) ? '✍️ المستأجر يوقّع تاني' : '✍️ توقيع المستأجر')),
          if (truthy(c['tsig'])) OutlinedButton(onPressed: () async { c['tsig'] = ''; await _save(); }, child: const Text('🗑 شيل توقيع المستأجر')),
          if (truthy(c['tsig']) && !sigs.any((g) => g['img'] == c['tsig'])) OutlinedButton(onPressed: () => _askSave(str(c['tsig']), str(f['tn']).isEmpty ? 'المستأجر' : str(f['tn']).split(' ').take(2).join(' ')), child: const Text('💾 احفظ توقيع المستأجر')),
          for (final w in ['1', '2']) if (truthy(W[w]) && !sigs.any((g) => g['img'] == W[w])) OutlinedButton(onPressed: () => _askSave(str(W[w]), w == '1' ? 'الشاهد الأول' : 'الشاهد التاني'), child: Text('💾 احفظ توقيع الشاهد $w')),
          OutlinedButton(onPressed: _wSign, child: const Text('✍️ توقيع الشهود')),
          if (cur.isNotEmpty) OutlinedButton(onPressed: () async { c['sig'] = ''; await _save(); }, child: const Text('🗑 شيل توقيع المؤجر')),
          for (final w in ['1', '2']) if (truthy(W[w])) OutlinedButton(onPressed: () async { (c['wsig'] as Map).remove(w); await _save(); }, child: Text('🗑 شيل توقيع الشاهد $w')),
        ]),
      ]),
      const SizedBox(height: 12),
      // ───── 3) العقد نفسه ─────
      _step(5, 'العقد والإرسال', const Color(0xFF16A34A)),
      FilledButton.icon(onPressed: _write, icon: const Icon(Icons.edit_note), label: const Text('اكتب وعدّل في العقد', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15)), style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50), backgroundColor: const Color(0xFF7C3AED), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)))),
      const SizedBox(height: 10),
      CtPaper(key: ValueKey('paper$v'), build: () => _bytes(), onEdit: _write, onPick: _pickF),
      const SizedBox(height: 12),
      // ───── 4) ناقص / راجع ─────
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: miss.isEmpty ? const Color(0xFFE8F6EF) : const Color(0xFFFFF6E5), borderRadius: BorderRadius.circular(16), border: Border.all(color: miss.isEmpty ? const Color(0xFFBFE3CF) : const Color(0xFFF2D49B))),
        child: Text(miss.isEmpty ? '✅ بيانات العقد كاملة' : '⚠️ ناقص في العقد: ${miss.join('، ')}', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15, color: miss.isEmpty ? const Color(0xFF17643F) : const Color(0xFF8A5A00))),
      ),
      if (iss.isNotEmpty) Container(
        margin: const EdgeInsets.only(top: 8), padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: const Color(0xFFFDECEC), borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFF5C2C2))),
        child: Text('🔎 راجع في العقد:\n• ${iss.join('\n• ')}', style: const TextStyle(color: Color(0xFF9B1C1C), fontWeight: FontWeight.w700, height: 1.6)),
      ),
      const SizedBox(height: 12),
      // ───── 5) الأزرار ─────
      FilledButton.icon(onPressed: _send, icon: const Icon(Icons.send_rounded), style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52), backgroundColor: const Color(0xFF16A34A), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))), label: const Text('ابعت العقد للعميل على واتساب', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w900))),
      const SizedBox(height: 10),
      Row(children: [
        Expanded(child: OutlinedButton.icon(onPressed: _pdf, icon: const Icon(Icons.picture_as_pdf_outlined, color: Color(0xFFDC2626)), style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(46)), label: const Text('تنزيل PDF'))),
        const SizedBox(width: 10),
        Expanded(child: OutlinedButton.icon(onPressed: _print, icon: const Icon(Icons.print_outlined, color: Color(0xFF2563EB)), style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(46)), label: const Text('طباعة'))),
      ]),
      const SizedBox(height: 10),
      Row(children: [
        Expanded(child: OutlinedButton(onPressed: () async { if (!await confirmDlg(context, 'تبدأ عقد جديد؟ كل الخانات هتبقى فاضية، والمؤجر والاستديو بتختارهم من المحفوظين. العقد ده محفوظ.', ok: '➕ عقد جديد')) return; CtArc.upsert(S, c); Ct.newContract(S); tc.clear(); await _save('📝 عقد جديد'); if (mounted) toast(context, '📁 العقد اللي فات اتحفظ في «العقود المحفوظة»'); }, style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(42)), child: const Text('➕ عقد جديد'))),
        const SizedBox(width: 10),
        Expanded(child: OutlinedButton(onPressed: () async { if (!await confirmDlg(context, 'ترجّع نص العقد الأصلي؟ أي تعديل كتبته بإيدك على ورقة العقد هيتمسح (البيانات اللي في الفورم مش هتتمسح).', ok: '↺ رجّعه')) return; c['html'] = ''; await _save(); }, style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(42)), child: const Text('↺ النموذج الأصلي'))),
      ]),
      const SizedBox(height: 10),
      Builder(builder: (_) {
        final rg = Ct.regOf(S, c);
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          OutlinedButton.icon(onPressed: _keep, icon: const Icon(Icons.save_outlined, color: Color(0xFF0F766E)), style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(46)), label: const Text('احفظ العقد')),
          if (!kHakim) ...[
            const SizedBox(height: 10),
            if (rg == null) FilledButton.icon(onPressed: _toLease, icon: const Icon(Icons.how_to_reg_rounded), style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50), backgroundColor: const Color(0xFF2563EB), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))), label: const Text('سجّله مستأجر في الاستديوهات', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w900)))
            else ctRegBadge(rg),
          ],
        ]);
      }),
    ]);
    if (widget.inTab) return body;
    return Directionality(textDirection: Tr.dir, child: Scaffold(backgroundColor: const Color(0xFFF1F4F9), appBar: AppBar(title: Text(Tr.t('📝 عقد العميل'))), body: body));
  }
}

/// لوحة التوقيع بالصباع — بتقصّ التوقيع وترجّعه صورة PNG (data URL) زي القديم
class _SigPad extends StatefulWidget {
  final String title; final String? hint, nameInit; final ValueChanged<String>? onName;
  const _SigPad({required this.title, this.hint, this.nameInit, this.onName});
  @override
  State<_SigPad> createState() => _SigPadState();
}

class _SigPadState extends State<_SigPad> {
  final strokes = <List<Offset>>[];
  late final nm = TextEditingController(text: widget.nameInit ?? '');
  final _k = GlobalKey();

  Future<String?> _export() async {
    final pts = strokes.expand((s) => s).toList(); if (pts.isEmpty) return null;
    var x0 = pts.first.dx, y0 = pts.first.dy, x1 = x0, y1 = y0;
    for (final p in pts) { if (p.dx < x0) x0 = p.dx; if (p.dx > x1) x1 = p.dx; if (p.dy < y0) y0 = p.dy; if (p.dy > y1) y1 = p.dy; }
    const pad = 8.0, sc = 3.0; final w = (x1 - x0 + pad * 2), h = (y1 - y0 + pad * 2);
    final rec = ui.PictureRecorder(); final cv = Canvas(rec); cv.scale(sc); cv.translate(-x0 + pad, -y0 + pad);
    final pt = Paint()..color = const Color(0xFF0D2A6B)..strokeWidth = 2.6..strokeCap = StrokeCap.round..strokeJoin = StrokeJoin.round..style = PaintingStyle.stroke;
    for (final s in strokes) { if (s.length == 1) { cv.drawCircle(s.first, 1.3, Paint()..color = const Color(0xFF0D2A6B)); continue; } final p = Path()..moveTo(s.first.dx, s.first.dy); for (final q in s.skip(1)) { p.lineTo(q.dx, q.dy); } cv.drawPath(p, pt); }
    final img = await rec.endRecording().toImage((w * sc).round(), (h * sc).round());
    final bd = await img.toByteData(format: ui.ImageByteFormat.png); if (bd == null) return null;
    return 'data:image/png;base64,${base64Encode(bd.buffer.asUint8List())}';
  }

  @override
  Widget build(BuildContext context) => Directionality(textDirection: Tr.dir, child: AlertDialog(
        title: Text(widget.title),
        content: SizedBox(width: 520, child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (widget.hint != null) Padding(padding: const EdgeInsets.only(bottom: 6), child: Text(widget.hint!, style: const TextStyle(color: kMuted))),
          Container(
            key: _k, height: 190, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFB8C8D4), width: 2)),
            child: ClipRRect(borderRadius: BorderRadius.circular(10), child: GestureDetector(
              onPanStart: (d) => setState(() => strokes.add([d.localPosition])),
              onPanUpdate: (d) => setState(() => strokes.last.add(d.localPosition)),
              child: CustomPaint(painter: _Ink(strokes), size: Size.infinite),
            )),
          ),
          if (widget.onName != null) Padding(padding: const EdgeInsets.only(top: 10), child: TextField(controller: nm, decoration: const InputDecoration(labelText: 'اسم التوقيع', isDense: true, border: OutlineInputBorder()))),
        ])),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
          TextButton(onPressed: () => setState(strokes.clear), child: const Text('🧽 امسح')),
          FilledButton(onPressed: () async { final d = await _export(); if (d == null) { toast(context, 'اكتب التوقيع الأول'); return; } widget.onName?.call(nm.text); if (context.mounted) Navigator.pop(context, d); }, child: Text(widget.onName != null ? '💾 احفظ' : '✅ حط التوقيع')),
        ],
      ));
}

class _Ink extends CustomPainter {
  final List<List<Offset>> s;
  _Ink(this.s);
  @override
  void paint(Canvas c, Size z) {
    final p = Paint()..color = const Color(0xFF0D2A6B)..strokeWidth = 2.6..strokeCap = StrokeCap.round..strokeJoin = StrokeJoin.round..style = PaintingStyle.stroke;
    for (final st in s) { if (st.length == 1) { c.drawCircle(st.first, 1.3, Paint()..color = const Color(0xFF0D2A6B)); continue; } final path = Path()..moveTo(st.first.dx, st.first.dy); for (final q in st.skip(1)) { path.lineTo(q.dx, q.dy); } c.drawPath(path, p); }
  }
  @override
  bool shouldRepaint(covariant _Ink o) => true;
}


/// 📄 العقد نفسه — زي القديم: بيظهر كامل بعرض الشاشة والصفحة بتسكرول عادي؛
/// كبّر بصباعين أو دوسة مرتين → تقدر تحرّكه بصباع واحد في كل الاتجاهات؛ − ملء العرض + ؛ ⛶ ملء الشاشة
class CtPaper extends StatefulWidget {
  final Future<Uint8List> Function() build;
  final bool full;
  final VoidCallback? onEdit; final void Function(String k)? onPick;
  const CtPaper({super.key, required this.build, this.full = false, this.onEdit, this.onPick});
  @override
  State<CtPaper> createState() => _CtPaperState();
}

class _CtPaperState extends State<CtPaper> {
  final tc = TransformationController();
  List<Uint8List>? pages; List<CtHit> hits = const []; String? err; double z = 1; Uint8List? pdf;
  TapDownDetails? _dt;
  final Map<int, Offset> _ptr = {};

  @override
  void initState() { super.initState(); _load(); if (widget.full) z = 1.0001; }
  Future<void> _load() async {
    try {
      pdf = await widget.build(); final hs = CtPdf.hits; final out = <Uint8List>[];
      await for (final p in Printing.raster(pdf!, dpi: 200)) { out.add(await p.toPng()); }
      if (mounted) setState(() { pages = out; hits = hs; });
    } catch (e) { if (mounted) setState(() => err = '$e'); }
  }

  bool get zoomed => z > 1.01 || widget.full;
  void _zoom(double nz, [Offset? at]) {
    nz = nz.clamp(1.0, 4.0);
    if (nz <= 1.01 && !widget.full) { tc.value = Matrix4.identity(); setState(() => z = 1); return; }
    final w = MediaQuery.of(context).size.width; final c = at ?? Offset(w / 2, 0);
    tc.value = Matrix4.identity()..translate(c.dx * (1 - nz), at == null ? 0.0 : c.dy * (1 - nz))..scale(nz);
    setState(() => z = nz);
  }

  /// المؤجر وموضوع الإيجار: دوس على الخانة نفسها تختار. الفاضي مكتوب عليه «دوس واختار» (على الشاشة بس، مش في الـPDF)
  Widget _tapPage(int page, double w, Widget img) {
    if (widget.onPick == null) return img;
    final h = w * PdfPageFormat.a4.height / PdfPageFormat.a4.width;
    return Stack(children: [img, for (final x in hits) if (x.page == page && const ['ll', 'lid', 'sub'].contains(x.k)) Positioned(left: x.l * w, top: x.t * h, width: (x.r - x.l) * w, height: (x.b - x.t) * h, child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: () => widget.onPick!(x.k),
      child: !x.empty ? null : Container(alignment: Alignment.center, color: const Color(0x260F766E), child: FittedBox(child: Text(x.k == 'sub' ? 'دوس واختار الاستديو' : 'دوس واختار المؤجر', style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: Color(0xFF0F766E)))))))]);
  }

  Widget _pagesCol(double w) => SizedBox(width: w, child: Column(children: [
        for (final (pi, p) in pages!.indexed) Container(margin: const EdgeInsets.only(bottom: 6), decoration: const BoxDecoration(color: Colors.white, boxShadow: [BoxShadow(color: Color(0x22000000), blurRadius: 6)]), child: _tapPage(pi, w, Image.memory(p, width: w, fit: BoxFit.fitWidth, filterQuality: FilterQuality.high, gaplessPlayback: true))),
      ]));

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context); final w = mq.size.width - (widget.full ? 0 : 28);
    Widget body;
    if (err != null) { body = Padding(padding: const EdgeInsets.all(20), child: Text('⚠️ مقدرتش أعرض العقد: $err', textAlign: TextAlign.center)); }
    else if (pages == null) { body = SizedBox(height: widget.full ? mq.size.height - 160 : w * 1.414, child: const Center(child: CircularProgressIndicator())); }
    else if (!zoomed) {
      // ملء العرض: العقد كله جوه الصفحة — السكرول عادي، ودوسة مرتين أو صباعين = تكبير
      body = Listener(
        onPointerDown: (e) { _ptr[e.pointer] = e.localPosition; if (_ptr.length >= 2) { final a = _ptr.values.first, b = _ptr.values.last; _ptr.clear(); _zoom(1.8, Offset((a.dx + b.dx) / 2, (a.dy + b.dy) / 2)); } },
        onPointerUp: (e) => _ptr.remove(e.pointer), onPointerCancel: (e) => _ptr.remove(e.pointer),
        child: GestureDetector(onDoubleTapDown: (d) => _dt = d, onDoubleTap: () => _zoom(2.2, _dt?.localPosition), onLongPress: widget.onEdit, child: _pagesCol(w)),
      );
    } else {
      // متكبّر: بتحرّكه بصباع واحد في كل الاتجاهات وتكبّر/تصغّر بصباعين — لو صغّرته لآخره يرجع ملء العرض
      body = SizedBox(height: widget.full ? mq.size.height - 160 : mq.size.height * .72, child: GestureDetector(
        onDoubleTapDown: (d) => _dt = d, onDoubleTap: () => _zoom(widget.full && z < 1.5 ? 2.2 : 1, _dt?.localPosition),
        child: InteractiveViewer(
          transformationController: tc, minScale: widget.full ? 1 : .98, maxScale: 4, constrained: false, boundaryMargin: const EdgeInsets.all(40),
          onInteractionEnd: (_) { final s = tc.value.getMaxScaleOnAxis(); if (s < 1.03 && !widget.full) { _zoom(1); } else { setState(() => z = s); } },
          child: _pagesCol(w),
        ),
      ));
    }
    final bar = Padding(padding: const EdgeInsets.only(bottom: 8), child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
      _rb('−', () => _zoom(z - .5)),
      const SizedBox(width: 8),
      _rb(z > 1.01 ? '${(z * 100).round()}%' : 'ملء العرض', () => _zoom(1), wide: true),
      const SizedBox(width: 8),
      _rb('+', () => _zoom((z < 1.01 ? 1 : z) + .5)),
      if (!widget.full) ...[const SizedBox(width: 8), _rb('⛶', () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => Directionality(textDirection: Tr.dir, child: Scaffold(appBar: AppBar(title: const Text('📄 العقد')), body: Padding(padding: const EdgeInsets.only(top: 8), child: CtPaper(build: () async => pdf ?? await widget.build(), full: true)))))))],
    ]));
    return Column(children: [
      bar,
      ClipRRect(borderRadius: BorderRadius.circular(widget.full ? 0 : 14), child: Container(color: const Color(0xFFE9ECF1), padding: EdgeInsets.all(widget.full ? 0 : 0), child: body)),
      if (!widget.full) Padding(padding: const EdgeInsets.only(top: 6), child: Text(zoomed ? 'حرّك العقد بصباع واحد • صغّره بصباعين يرجع ملء العرض' : 'كبّر بصباعين أو دوس مرتين • دوسة طويلة = اكتب في العقد', style: const TextStyle(color: kMuted, fontSize: 12))),
    ]);
  }

  Widget _rb(String t, VoidCallback on, {bool wide = false}) => InkWell(
        borderRadius: BorderRadius.circular(99), onTap: on,
        child: Container(height: 36, constraints: BoxConstraints(minWidth: wide ? 100 : 40), padding: const EdgeInsets.symmetric(horizontal: 12), alignment: Alignment.center,
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(99), border: Border.all(color: kBd), boxShadow: const [BoxShadow(color: Color(0x1214213D), blurRadius: 8, offset: Offset(0, 3))]),
          child: Text(t, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14, color: kInk))),
      );
}


/// صورة هوية صغيرة — دوسة تفتحها كبيرة (وتقدر تبعتها)
class IdThumb extends StatelessWidget {
  final String r, label; final double h;
  const IdThumb(this.r, this.label, {super.key, this.h = 54});
  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List?>(future: _CtState.idBytes(r), builder: (ctx, s) {
        final b = s.data;
        return InkWell(borderRadius: BorderRadius.circular(10), onTap: b == null ? null : () => showIdImg(context, b, label), child: Container(
          height: h, width: h * 1.5, clipBehavior: Clip.antiAlias, decoration: BoxDecoration(borderRadius: BorderRadius.circular(10), border: Border.all(color: kBd), color: const Color(0xFFF1F5F9)),
          child: b == null ? Center(child: s.connectionState == ConnectionState.done ? const Text('—') : const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))) : Image.memory(b, fit: BoxFit.cover),
        ));
      });
}

Future<void> showIdImg(BuildContext context, Uint8List b, String label) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => Directionality(textDirection: Tr.dir, child: Scaffold(
      backgroundColor: Colors.black, appBar: AppBar(backgroundColor: Colors.black, foregroundColor: Colors.white, title: Text('🪪 $label'), actions: [
        IconButton(tooltip: 'ابعت / احفظ', icon: const Icon(Icons.share), onPressed: () => Share.shareXFiles([XFile.fromData(b, mimeType: 'image/jpeg', name: 'id.jpg')])),
      ]),
      body: InteractiveViewer(maxScale: 6, child: Center(child: Image.memory(b))),
    ))));

/* ═════════ إرسال وتسجيل أي عقد (المفتوح أو المحفوظ) ═════════ */
/// 📤 ابعت العقد للعميل على واتساب: PDF بالتوقيع أو من غيره. [S] فيها ct و sigs بس
Future<void> ctSend(BuildContext context, Obj S) async {
  CtPdf.loader ??= rootBundle.load;
  final c = Ct.ct(S), f = Ct.F(S); final ph = Ct.phone(f);
  final hasSig = Ct.landlordSig(S) != null || truthy(c['tsig']) || (obj(c['wsig'])?.values.any((x) => truthy(x)) ?? false);
  final s = await showDialog<String>(context: context, builder: (ctx) => Directionality(textDirection: Tr.dir, child: AlertDialog(
    title: const Text('📤 ابعت العقد للعميل'),
    content: Text(ph.isNotEmpty ? 'هيتبعت PDF على واتساب +$ph' : '⚠️ مفيش رقم موبايل في العقد — هتختار العميل من واتساب'),
    actions: [
      TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
      OutlinedButton(onPressed: () => Navigator.pop(ctx, '0'), child: const Text('📄 PDF من غير توقيع')),
      FilledButton(onPressed: hasSig ? () => Navigator.pop(ctx, '1') : null, child: Text(hasSig ? '✍️ PDF بالتوقيع' : '✍️ (مفيش توقيع)')),
    ],
  )));
  if (s == null) return;
  final msg = 'مرحبا ${str(f['tn'])} 👋\nعقد إيجار ${str(f['sub'])}\nمن ${str(f['st'])} إلى ${str(f['en'])}\nالإيجار الشهري: ${str(f['rent'])} درهم${truthy(f['mo']) ? ' • ${f['mo']} شهر' : ''}\nهبعتلك نسخة العقد PDF هنا.';
  final nm = str(f['tn']).trim().replaceAll(RegExp(r'\s+'), '-');
  try {
    final b = Uint8List.fromList(await CtPdf.build(Ct.finalHtml(S, withSig: s == '1')));
    if (ph.isNotEmpty) await Native.openUrl('https://wa.me/$ph?text=${Uri.encodeComponent(msg)}');
    await Printing.sharePdf(bytes: b, filename: 'contract-${nm.isEmpty ? 'contract' : nm}.pdf', subject: msg);
    if (context.mounted) toast(context, '📄 ابعتله ملف العقد في شات الواتساب');
  } catch (e) { if (context.mounted) toast(context, '⚠️ $e'); }
}

/// 🏠 سجّل العقد مستأجر: تختار الاستديو، تراجع البيانات، وتحفظ. بيرجّع true لو اتسجّل (والربط بيتكتب في c['reg'])
Future<bool> ctRegister(BuildContext context, Obj S, Map c) async {
  final f = obj(c['f']) ?? {};
  if (!truthy(f['tn']) && !truthy(f['rent'])) { toast(context, 'املا بيانات العقد الأول'); return false; }
  final us = objs(S['units']); if (us.isEmpty) { toast(context, 'مفيش استديوهات'); return false; }
  final g = Ct.unitOf(S, c);
  final gs = objs(S['groups']);
  // لو مش عارف الاستديو مايختارش واحد من عنده — انت اللي تختار
  final id = await pickDlg(context, '🏠 عقد ${str(f['tn'])} لأنهي استديو؟', [for (final u in us) [str(u['id']), '${str(u['name'])}${gs.where((x) => x['id'] == u['g']).firstOrNull == null ? '' : ' — ${str(gs.firstWhere((x) => x['id'] == u['g'])['name'])}'}']], g == null ? '' : str(g['id']));
  if (id == null || !context.mounted) return false;
  final u = us.where((x) => str(x['id']) == id).firstOrNull; if (u == null) { toast(context, 'اختار الاستديو الأول'); return false; }
  final lid = await Navigator.of(context).push<dynamic>(MaterialPageRoute<dynamic>(builder: (_) => LeaseEdit(u, null, pre: Ct.leasePre(c))));
  if (lid is! String || lid.isEmpty) return false;
  c['reg'] = {'u': id, 'l': lid}; return true;
}

/// ✅ متسجّل مستأجر في استديو كذا
Widget ctRegBadge(Map<String, Obj> rg) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9), decoration: BoxDecoration(color: const Color(0xFFE8F6EF), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFBFE3CF))),
      child: Text('✅ متسجّل مستأجر في ${str(rg['u']!['name'])}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: Color(0xFF17643F))),
    );

/// 📁 العقود المحفوظة — كل عقد عملته (بياناته وصورة الهوية) تقدر تفتحه تاني
class CtArcPage extends StatefulWidget {
  const CtArcPage({super.key});
  @override
  State<CtArcPage> createState() => _CtArcState();
}

class _CtArcState extends State<CtArcPage> {
  String q = '';
  Obj get S => Store.I.S;
  /// 🏠 سجّل العقد المحفوظ ده مستأجر من غير ما تفتحه
  Future<void> _reg(Map e, bool isCur) async {
    final id = str(e['id']); final src = isCur ? Ct.ct(S) : (obj(e['ct']) ?? <String, dynamic>{});
    if (!await ctRegister(context, S, src)) return;
    // المزامنة ممكن تكون بدّلت البيانات وانت في شاشة التسجيل → نجيب العقد من جديد
    for (final x in CtArc.all(S)) { if (x is Map && x['id'] == id) { (x['ct'] as Map)['reg'] = src['reg']; x['at'] = DateTime.now().millisecondsSinceEpoch; } }
    if (str(Ct.ct(S)['aid']) == id) Ct.ct(S)['reg'] = src['reg'];
    await Store.I.save(); if (mounted) setState(() {});
  }
  @override
  Widget build(BuildContext context) {
    final curId = str(obj(S['ct'])?['aid']);
    final all = CtArc.all(S).whereType<Map>().toList()..sort((a, b) => n0(b['at']).compareTo(n0(a['at'])));
    final L = q.isEmpty ? all : all.where((e) => '${e['tn']} ${e['sub']} ${e['subU']} ${e['ph']} ${e['tid']}'.toLowerCase().contains(q.toLowerCase())).toList();
    String dt(dynamic ms) { final d = DateTime.fromMillisecondsSinceEpoch(n0(ms).toInt()); return '${d.day}/${d.month}/${d.year}'; }
    return Directionality(textDirection: Tr.dir, child: Scaffold(
      appBar: AppBar(title: Text('📁 العقود المحفوظة (${all.length})')),
      body: ListView(padding: const EdgeInsets.fromLTRB(10, 10, 10, 40), children: [
        TextField(decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'دوّر باسم المستأجر، الاستديو، الرقم…', border: OutlineInputBorder(), isDense: true), onChanged: (x) => setState(() => q = x.trim())),
        const SizedBox(height: 10),
        if (all.isEmpty) const Padding(padding: EdgeInsets.all(24), child: Text('لسه مفيش عقود محفوظة.\nأي عقد بتعمله من دلوقتي بيتحفظ هنا لوحده مع صورة الهوية.', textAlign: TextAlign.center, style: TextStyle(color: kMuted, height: 1.7))),
        for (final e in L) Builder(builder: (_) {
          final ct = obj(e['ct']) ?? {}; final ids = _CtState.idsOf(ct); final isCur = e['id'] == curId; final rg = Ct.regOf(S, ct); final cxl = rg == null && truthy(ct['cxl']); final tk = rg == null && !cxl && !kHakim ? Ct.takenBy(S, ct) : null;
          return Card(child: Padding(padding: const EdgeInsets.all(10), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(str(e['tn']).isEmpty ? '(من غير اسم)' : str(e['tn']), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
                if (str(e['subU']).isNotEmpty) Text('🏠 ${e['subU']}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                if (str(e['sub']).isNotEmpty) Text(str(e['sub']), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5, color: kMuted)),
                Text([if (str(e['st']).isNotEmpty) '📅 ${Ct.dm(str(e['st']))} ← ${Ct.dm(str(e['en']))}', if (str(e['ph']).isNotEmpty) '📱 ${e['ph']}', '💾 ${dt(e['at'])}'].join('  •  '), style: const TextStyle(fontSize: 11.5, color: kMuted)),
              ])),
              if (isCur) Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3), decoration: BoxDecoration(color: const Color(0xFFDCFCE7), borderRadius: BorderRadius.circular(99)), child: const Text('مفتوح دلوقتي', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFF15803D)))),
            ]),
            if (ids.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Row(children: [for (final x in ids) Padding(padding: const EdgeInsetsDirectional.only(end: 8), child: IdThumb(x[1], x[0], h: 60))])),
            const SizedBox(height: 8),
            if (!kHakim && rg != null) Padding(padding: const EdgeInsets.only(bottom: 8), child: ctRegBadge(rg)),
            if (cxl || tk != null) Container(margin: const EdgeInsets.only(bottom: 8), padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9), decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(12)),
              child: Text(cxl ? '🚫 عقد ملغي' : 'ماتسجّلش مستأجر، والاستديو اتأجر لـ \u2068${str(tk!['tenant'])}\u2069 من ${Ct.dm(str(tk['start']))}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5, color: Color(0xFF475569)))),
            Row(children: [
              Expanded(child: FilledButton.icon(onPressed: () => ctSend(context, {'ct': jsonDecode(jsonEncode(ct)), 'sigs': S['sigs']}), icon: const Icon(Icons.send_rounded, size: 18), style: FilledButton.styleFrom(backgroundColor: const Color(0xFF16A34A), minimumSize: const Size.fromHeight(42)), label: const Text('ابعته'))),
              if (!kHakim && rg == null && !cxl) ...[const SizedBox(width: 8), Expanded(child: FilledButton.icon(onPressed: () => _reg(e, isCur), icon: const Icon(Icons.how_to_reg_rounded, size: 18), style: FilledButton.styleFrom(backgroundColor: const Color(0xFF2563EB), minimumSize: const Size.fromHeight(42)), label: const FittedBox(fit: BoxFit.scaleDown, child: Text('سجّله مستأجر'))))],
            ]),
            const SizedBox(height: 6),
            Row(children: [
              Expanded(child: OutlinedButton(onPressed: isCur ? () => Navigator.pop(context) : () async {
                CtArc.upsert(S, Ct.ct(S)); CtArc.open(S, e); await Store.I.save(log: '📁 فتح عقد ${e['tn']}');
                if (context.mounted) { Navigator.pop(context); toast(context, '📄 فتحت عقد ${e['tn']} — عدّل وابعته زي ما انت عايز'); }
              }, child: Text(isCur ? '↩ ارجع له' : '📄 افتح العقد'))),
              if (!kHakim && rg == null) ...[const SizedBox(width: 8), OutlinedButton(onPressed: () async { ct['cxl'] = !cxl; e['at'] = DateTime.now().millisecondsSinceEpoch; if (isCur) Ct.ct(S)['cxl'] = !cxl; await Store.I.save(log: '${cxl ? '↩ رجّعت' : '🚫 لغيت'} عقد ${e['tn']}'); if (mounted) setState(() {}); }, child: Text(cxl ? 'رجّعه' : 'ملغي'))],
              const SizedBox(width: 8),
              IconButton(tooltip: 'امسح', icon: const Icon(Icons.delete_outline, color: kRed), onPressed: () async {
                if (!await confirmDlg(context, 'تمسح عقد «${e['tn']}» من المحفوظ؟', ok: '🗑 امسح')) return;
                CtArc.del(S, str(e['id'])); await Store.I.save(); if (mounted) setState(() {});
              }),
            ]),
          ])));
        }),
      ]),
    ));
  }
}

/// ✍️ اكتب في العقد — نفس شكل الورقة بس كل حاجة فيها تتكتب وتتعدّل:
/// العنوان • اسم كل صف وقيمته • البنود (تعديل/مسح/إضافة). البيانات الأساسية (الأسامي والهوية والموبايل والموضوع) بتتحفظ في الفورم نفسه،
/// والقيم المحسوبة (المدة، التواريخ، الإيجار، الشيكات…) لو غيّرتها بتتكتب في العقد زي ما كتبتها.
class CtWritePage extends StatefulWidget {
  final Obj S;
  const CtWritePage({super.key, required this.S});
  @override
  State<CtWritePage> createState() => _CtWriteState();
}

class _CtWriteState extends State<CtWritePage> {
  static const _plain = {'ll', 'lid', 'tn', 'tid', 'nat', 'ph', 'sub'};
  Obj get S => widget.S;
  late final Map<String, dynamic> E = Ct.ed(S);
  late final Map f = Ct.F(S);
  late final String L = Ct.cl(S);
  bool get ar => L != 'en';
  bool get en => L != 'ar';
  late final TextEditingController tAr, tEn;
  final rows = <_WRow>[];
  final terms = <List<TextEditingController>>[];
  late final List<Map<String, dynamic>> T0 = Ct.terms(S);
  bool dirty = false;

  TextEditingController _t(String v) => TextEditingController(text: v)..addListener(() => dirty = true);

  @override
  void initState() {
    super.initState();
    Updater.hold++;
    final b = Ct.tpl(S) == 'b';
    tAr = _t(str(E['tAr']).isEmpty ? 'عقد إيجار' : str(E['tAr']));
    tEn = _t(str(E['tEn']).isEmpty ? (b ? 'Tenant Contract' : 'Tenancy Contract') : str(E['tEn']));
    final hide = {for (final h in lst(E['hide'])) str(h)}; final lbo = obj(E['lb']) ?? {}; final ov = obj(E['ov']) ?? {};
    String v0(String k) => str(ov[k]).isNotEmpty ? str(ov[k]).trim() : Ct.disp(S, k, f);
    for (final r in Ct.baseRows(S)) {
      if (hide.contains(r[1])) continue;
      final o = obj(lbo[r[1]]);
      final ks = r[1] == '@dates' ? ['st', 'en'] : [r[1]];
      rows.add(_WRow(r[1], r[0], r[2], _t(str(o?['ar']).isEmpty ? r[2] : str(o!['ar'])), _t(str(o?['en']).isEmpty ? r[0] : str(o!['en'])), {for (final k in ks) k: _t(v0(k))}));
    }
    final cr = lst(E['rows']);
    for (var i = 0; i < cr.length; i++) { final x = obj(cr[i]) ?? {}; rows.add(_WRow('@c$i', '', '', _t(str(x['ar'])), _t(str(x['en'])), {'v': _t(str(x['v']))})); }
    for (final t in T0) { terms.add([_t(str(t['ar'])), _t(str(t['en']))]); }
  }

  @override
  void dispose() { Updater.hold--; if (Updater.hold < 0) Updater.hold = 0; super.dispose(); }

  void _save() {
    E['tAr'] = tAr.text.trim(); E['tEn'] = tEn.text.trim();
    final lbo = Map<String, dynamic>.from(obj(E['lb']) ?? {}), ov = Map<String, dynamic>.from(obj(E['ov']) ?? {});
    final cr = lst(E['rows']);
    for (final r in rows) {
      if (r.k.startsWith('@c')) { final i = int.parse(r.k.substring(2)); if (i < cr.length) cr[i] = {'ar': r.ar.text.trim(), 'en': r.en.text.trim(), 'v': r.v['v']!.text.trim()}; continue; }
      final la = r.ar.text.trim(), le = r.en.text.trim();
      if ((la.isEmpty || la == r.ar0) && (le.isEmpty || le == r.en0)) { lbo.remove(r.k); } else { lbo[r.k] = {'ar': la == r.ar0 ? '' : la, 'en': le == r.en0 ? '' : le}; }
      for (final e in r.v.entries) {
        final k = e.key, t = e.value.text.trim();
        if (_plain.contains(k)) { f[k] = t; ov.remove(k); continue; }
        final d = Ct.disp(S, k, f).trim();
        if (t == d) { ov.remove(k); } else { ov[k] = t.isEmpty ? ' ' : t; } // فاضي = يتشال من العقد
      }
    }
    E['lb'] = lbo; E['ov'] = ov;
    final nt = [for (final t in terms) if (t[0].text.trim().isNotEmpty || t[1].text.trim().isNotEmpty) {'ar': t[0].text.trim(), 'en': t[1].text.trim()}];
    final same = nt.length == T0.length && [for (var i = 0; i < nt.length; i++) nt[i]['ar'] == str(T0[i]['ar']).trim() && nt[i]['en'] == str(T0[i]['en']).trim()].every((x) => x);
    if (!same) E['terms'] = nt;
    Ct.edTouch(S);
    Navigator.pop(context, true);
  }

  Future<void> _resetHand() async {
    if (!await confirmDlg(context, 'تمسح كل اللي كتبته بإيدك في أسامي الصفوف والقيم؟ (البنود والعنوان مش هيتأثروا)', ok: '↺ امسح')) return;
    E.remove('ov'); E.remove('lb'); Ct.edTouch(S);
    if (mounted) Navigator.pop(context, true);
  }

  InputDecoration _dec([String? h]) => InputDecoration(isDense: true, hintText: h, contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8), border: const OutlineInputBorder(borderSide: BorderSide(color: kBd)), enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: kBd.withOpacity(.7))), filled: true, fillColor: const Color(0xFFFFFDF5));
  Widget _tf(TextEditingController c, {bool ltr = false, bool bold = false, int max = 4, String? h, double fs = 13.5, VoidCallback? pick}) => TextField(
        controller: c, readOnly: pick != null && c.text.isEmpty, onTap: pick == null ? null : () { if (c.text.isEmpty) pick(); }, minLines: 1, maxLines: max, textDirection: ltr ? TextDirection.ltr : TextDirection.rtl, textAlign: TextAlign.start,
        style: TextStyle(fontSize: fs, fontWeight: bold ? FontWeight.w800 : FontWeight.w500, color: kInk), decoration: pick == null ? _dec(h) : _dec(h).copyWith(suffixIconConstraints: const BoxConstraints(minWidth: 34, minHeight: 20), suffixIcon: IconButton(visualDensity: VisualDensity.compact, icon: const Icon(Icons.arrow_drop_down_circle_outlined, size: 20, color: kAc), onPressed: pick)));
  TextEditingController? _rc(String k) { for (final r in rows) { final x = r.v[k]; if (x != null) return x; } return null; }
  Future<void> _pickW(String k) async {
    FocusManager.instance.primaryFocus?.unfocus();
    if (k == 'sub') { final r = await pickSubject(context, _rc('sub')?.text ?? ''); if (r == null || !mounted) return; CtPick.setSub(S, r.$1, r.$2); _rc('sub')?.text = str(f['sub']); }
    else { final p = await pickLandlord(context); if (p == null || !mounted) return; CtPick.setLL(S, p); _rc('ll')?.text = str(f['ll']); _rc('lid')?.text = str(f['lid']); }
    dirty = true; setState(() {});
  }

  Widget _cellLabel(_WRow r) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (ar) _tf(r.ar, bold: true, max: 2, h: 'اسم الصف'),
        if (ar && en) const SizedBox(height: 4),
        if (en) _tf(r.en, ltr: true, bold: true, max: 2, h: 'Row name'),
      ]);
  String _cv(String k) { for (final r in rows) { final x = r.v[k]; if (x != null) return x.text; } return str(f[k]); }
  Widget _cellVal(_WRow r) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (final e in r.v.entries) Padding(padding: const EdgeInsets.only(bottom: 4), child: Row(children: [
          if (r.k == '@dates') SizedBox(width: 54, child: Text(e.key == 'st' ? 'البداية' : 'النهاية', style: const TextStyle(fontSize: 11.5, color: kMuted, fontWeight: FontWeight.w700))),
          Expanded(child: _tf(e.value, ltr: ['lid', 'tid', 'ph'].contains(e.key), h: const ['ll', 'lid', 'sub'].contains(e.key) ? 'دوس واختار' : 'اكتب هنا', pick: const ['ll', 'lid', 'sub'].contains(e.key) ? () => _pickW(e.key) : null)),
        ])),
        for (final e in r.v.entries) if (e.key == 'ph' || e.key == 'tid') DupHint(e.value, () => Dup.live(S, e.key, e.value.text, name: _cv('tn'), tid: _cv('tid'))),
      ]);

  @override
  Widget build(BuildContext context) {
    return Directionality(textDirection: Tr.dir, child: PopScope(
      canPop: false,
      onPopInvokedWithResult: (did, _) async { if (did) return; if (!dirty || await confirmDlg(context, 'تخرج من غير ما تحفظ اللي كتبته؟', ok: 'اخرج')) { if (context.mounted) Navigator.pop(context, false); } },
      child: Scaffold(
        backgroundColor: const Color(0xFFE9ECF1),
        appBar: AppBar(title: const Text('✍️ اكتب في العقد'), actions: [TextButton.icon(onPressed: _save, icon: const Icon(Icons.check), label: const Text('حفظ', style: TextStyle(fontWeight: FontWeight.w900)))]),
        body: ListView(padding: const EdgeInsets.fromLTRB(10, 10, 10, 90), children: [
          const Padding(padding: EdgeInsets.only(bottom: 8), child: Text('اكتب في أي خانة زي ما هتطلع في العقد، ودوس «حفظ». الأسامي والهوية والموبايل بتتعدّل في بيانات العميل كمان.', style: TextStyle(color: kMuted, fontSize: 12.5, height: 1.5))),
          Container(
            padding: const EdgeInsets.all(12), decoration: const BoxDecoration(color: Colors.white, boxShadow: [BoxShadow(color: Color(0x22000000), blurRadius: 6)]),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (ar) _tf(tAr, bold: true, fs: 18, max: 2, h: 'عنوان العقد'),
              if (ar && en) const SizedBox(height: 4),
              if (en) _tf(tEn, ltr: true, bold: true, fs: 16, max: 2, h: 'Contract title'),
              const SizedBox(height: 10),
              for (final r in rows) Container(
                padding: const EdgeInsets.symmetric(vertical: 6), decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: kBd))),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  SizedBox(width: MediaQuery.of(context).size.width * .34, child: _cellLabel(r)),
                  const SizedBox(width: 8),
                  Expanded(child: _cellVal(r)),
                ]),
              ),
              const SizedBox(height: 14),
              Text(ar ? 'بنود العقد' : 'Contract Terms', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15, color: kNavy)),
              const SizedBox(height: 6),
              for (var i = 0; i < terms.length; i++) Padding(padding: const EdgeInsets.only(bottom: 8), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Padding(padding: const EdgeInsets.only(top: 9), child: Text('${i + 1}.', style: const TextStyle(fontWeight: FontWeight.w900))),
                const SizedBox(width: 4),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  if (ar) _tf(terms[i][0], max: 6, h: 'البند بالعربي'),
                  if (ar && en) const SizedBox(height: 4),
                  if (en) _tf(terms[i][1], ltr: true, max: 6, h: 'Term in English'),
                ])),
                IconButton(tooltip: 'امسح البند', visualDensity: VisualDensity.compact, icon: const Icon(Icons.delete_outline, color: kRed, size: 20), onPressed: () => setState(() { terms.removeAt(i); dirty = true; })),
              ])),
              Align(alignment: AlignmentDirectional.centerStart, child: TextButton.icon(onPressed: () => setState(() { terms.add([_t(''), _t('')]); dirty = true; }), icon: const Icon(Icons.add), label: const Text('ضيف بند'))),
            ]),
          ),
          const SizedBox(height: 12),
          if ((obj(E['ov'])?.isNotEmpty ?? false) || (obj(E['lb'])?.isNotEmpty ?? false)) OutlinedButton(onPressed: _resetHand, child: const Text('↺ امسح اللي كتبته بإيدك في الجدول')),
        ]),
        bottomNavigationBar: SafeArea(child: Padding(padding: const EdgeInsets.fromLTRB(12, 6, 12, 10), child: FilledButton(onPressed: _save, style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)), child: const Text('💾 حفظ في العقد', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900))))),
      ),
    ));
  }
}

class _WRow {
  final String k, en0, ar0;
  final TextEditingController ar, en;
  final Map<String, TextEditingController> v;
  _WRow(this.k, this.en0, this.ar0, this.ar, this.en, this.v);
}
