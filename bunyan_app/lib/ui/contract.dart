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
import 'package:flutter/foundation.dart' show compute;
import '../core/solid.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import '../core/native.dart';
import '../core/build.dart';
import 'theme.dart';
import 'dialogs.dart';
import 'shell.dart';
import 'lease_edit.dart';
import 'units.dart';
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
  void initState() { super.initState(); Updater.hold++; CtPdf.loader ??= rootBundle.load; if (!truthy(c['d'])) c['d'] = Ct.dmy(); _prep(); }
  /// أرقامك في العقد الجديد + الخانات الكاملة تتقفل على ملخصها
  void _prep() {
    Ct.phDef(S, mine: kHakim ? '' : str(S['wab']).replaceFirst(RegExp(r'^971'), '0'));
    Ct.depDef(S, iso(DateTime.now()));
    _open.clear(); if (_ok('tn') != true) _open.add('tn'); if (str(f['mph']).trim().isEmpty || str(f['lph']).trim().isEmpty) _open.add('nums');
  }
  /// الشاشات اللي بتطلع من تحت بتتحدّث مع كل حفظ
  final _vn = ValueNotifier<int>(0);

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
  Future<void> _save([String? log]) async { CtArc.upsert(S, c); await Store.I.save(log: log); if (mounted) { setState(() => v++); _vn.value++; } }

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
    if (k == 'cq') c['cqMan'] = true;
    if (k == 'lph' || k == 'mph') Ct.phSave(S, k, val.trim());
    if (k == 'mo') _autoChq();
    if (k == 'st' && str(f['st']).isNotEmpty && c['dueMan'] != true && !_off('due')) { final sd = pd(f['st']).day; f['due'] = '${sd == 1 ? 31 : sd - 1}'; }
    if (k == 'due') c['dueMan'] = true;
    if (k == 'rent') f['cqa'] = f['rent']; // شيك التأمين بقيمة الإيجار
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

  /// شيك لكل شهر بعد الأول + شيك تأمين — لحد ما تحددهم بنفسك
  void _autoChq() {
    final m = n0(f['mo']).round(); if (m < 1 || Ct.rm(S) != 'm' || c['cqMan'] == true || _off('chq')) return;
    if (n0(f['cq']) > 0 && c['cqAuto'] != true) return;
    c['cqAuto'] = true; f['cq'] = m > 1 ? '${m - 1}' : ''; f['cqd'] = true;
    f['chq'] = m > 1 ? '' : (Ct.en(S) ? '1 Security Deposit Cheque' : 'شيك تأمين');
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
  Future<void> _pdf() async { try { await Printing.sharePdf(bytes: await ctSolid(context, await _bytes()), filename: _fname); } catch (e) { if (mounted) toast(context, '⚠️ $e'); } }
  Future<void> _print() async { try { final b = await ctSolid(context, await _bytes()); await Printing.layoutPdf(onLayout: (_) async => b, name: _fname); } catch (e) { if (mounted) toast(context, '⚠️ $e'); } }

  Future<void> _send() async { _flush(); CtArc.upsert(S, c); await ctSend(context, S); }
  /// اللي لسه بيتكتب في الخانات يتحفظ قبل الإرسال أو التسجيل
  void _flush() { FocusManager.instance.primaryFocus?.unfocus(); _deb?.cancel(); for (final e in tc.entries) { if (e.value.text != str(f[e.key])) f[e.key] = e.value.text; } }

  /* ───────── تعبئة ───────── */
  Future<void> _fill() async {
    final e = Engine(S, WS: Ws.I.resolve()); final ls = [for (final x in Ct.leases(S, e)) if (!Ct.leaseDone(x['L'] as Obj)) x]; // الشغالين بس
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
      if (w == 'new') { CtArc.upsert(S, c); Ct.newContract(S); tc.clear(); _prep(); await _save('📝 عقد جديد'); if (!mounted) return; }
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

  List<Widget> _edKids() {
    final E = Ct.ed(S); final hide = {for (final h in lst(E['hide'])) str(h)}; final cr = lst(E['rows']); final T = Ct.terms(S);
    final custom = E['terms'] is List || cr.isNotEmpty || hide.isNotEmpty || truthy(E['tEn']) || truthy(E['tAr']) || (obj(E['ov'])?.isNotEmpty ?? false) || (obj(E['lb'])?.isNotEmpty ?? false);
    List<Map<String, dynamic>> tl() { if (E['terms'] is! List) E['terms'] = Ct.defTerms(S); return (E['terms'] as List).cast<Map<String, dynamic>>(); }
    Widget head(String t) => Padding(padding: const EdgeInsets.only(top: 10, bottom: 4), child: Text(t, style: const TextStyle(fontWeight: FontWeight.w900, color: kNavy, fontSize: 14)));
    return [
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
    ];
  }

  String _edSum() {
    final E = Ct.ed(S); final hide = {for (final h in lst(E['hide'])) str(h)}; final cr = lst(E['rows']); final T = Ct.terms(S);
    final custom = E['terms'] is List || cr.isNotEmpty || hide.isNotEmpty || truthy(E['tEn']) || truthy(E['tAr']) || (obj(E['ov'])?.isNotEmpty ?? false) || (obj(E['lb'])?.isNotEmpty ?? false);
    return _j([custom ? 'فيه تعديلات' : 'زي الأصل', '${T.length} بند', hide.isEmpty ? '' : '${hide.length} صف مخفي', cr.isEmpty ? '' : '${cr.length} صف مضاف']);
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
          decoration: BoxDecoration(color: on ? kAc : Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: on ? kAc : const Color(0xFFC9D2DE), width: 1.2)),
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
  Widget _lbl(String t) => Padding(padding: const EdgeInsets.only(bottom: 7), child: Text(t, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: Color(0xFF3D5568))));

  Widget _pair(Widget a, Widget b) => Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: a), const SizedBox(width: 8), Expanded(child: b)]);
  String _j(List<String> l) => l.where((x) => x.trim().isNotEmpty).join(' • ');

  Widget _fld(String k, {String? label, bool num = false, String? hint}) {
    final lb = label ?? Ct.lb[k] ?? k;
    if (k == 'st' || k == 'en') {
      return Padding(padding: const EdgeInsets.only(bottom: 8), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        InkWell(onTap: () async { final d = await showDatePicker(context: context, initialDate: DateTime.tryParse(str(f[k])) ?? DateTime.now(), firstDate: DateTime(2020), lastDate: DateTime(2040)); if (d != null) _set(k, iso(d)); },
          child: InputDecorator(decoration: InputDecoration(labelText: lb, border: const OutlineInputBorder(), isDense: true, contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10), suffixIcon: const Icon(Icons.calendar_month, size: 20), suffixIconConstraints: const BoxConstraints(minWidth: 36, minHeight: 20)), child: Text(str(f[k]).isEmpty ? '—' : Ct.dm(str(f[k]))))),
        if (k == 'st') Align(alignment: AlignmentDirectional.centerStart, child: TextButton(style: TextButton.styleFrom(visualDensity: VisualDensity.compact, padding: const EdgeInsets.symmetric(horizontal: 6), tapTargetSize: MaterialTapTargetSize.shrinkWrap), onPressed: () { c['d'] = Ct.dmy(); _set('st', iso(DateTime.now())); toast(context, '📅 تاريخ العقد: ${c['d']}'); }, child: const Text('📅 العقد بتاريخ النهارده'))),
      ]));
    }
    final t = _c(k); final ltr = num || k == 'ph' || k == 'tid' || k == 'lid' || k == 'cq' || k == 'lph' || k == 'mph'; final pk = k == 'll' || k == 'lid' || k == 'sub';
    final w = Padding(padding: const EdgeInsets.only(bottom: 8), child: Focus(
      skipTraversal: true,
      onFocusChange: (on) {
        if (on) { _editing = k; if (t.selection.baseOffset <= 0) t.selection = TextSelection.collapsed(offset: t.text.length); } // المؤشر في آخر الكلام
        else if (_editing == k) { _editing = null; }
      },
      child: TextField(
      controller: t, textInputAction: TextInputAction.next, textDirection: ltr ? TextDirection.ltr : null, textAlign: ltr ? TextAlign.right : TextAlign.start,
      readOnly: pk && t.text.isEmpty && _editing != k, // فاضية: الدوسة بتفتح الاختيارات
      onTap: () { if (pk && t.text.isEmpty) { _pickF(k); return; } if (t.selection.isCollapsed && t.selection.baseOffset == 0 && t.text.isNotEmpty) t.selection = TextSelection.collapsed(offset: t.text.length); }, keyboardType: num ? const TextInputType.numberWithOptions(decimal: true) : (k == 'ph' || k == 'lph' || k == 'mph' ? TextInputType.phone : TextInputType.text),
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
    tc.clear(); _prep(); if (mounted) setState(() => v++);
  }

  Widget _b64(String d, {double h = 52}) { try { return Image.memory(base64Decode(d.substring(d.indexOf(',') + 1)), height: h, fit: BoxFit.contain); } catch (_) { return const SizedBox(); } }

  /* ═════════ الشكل الجديد (أسامه اختاره 29 ديسمبر 2026): العميل ← الاستديو ← المدة والإيجار، والباقي يتحسب لوحده ═════════ */
  Widget _card(List<Widget> kids) => Container(margin: const EdgeInsets.only(bottom: 10), padding: const EdgeInsets.fromLTRB(13, 12, 13, 12),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFE6EAF0))), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: kids));
  Widget _ttl(int n, String t, bool ok, {Widget? act}) => Padding(padding: const EdgeInsets.only(bottom: 10), child: Row(children: [
        Container(width: 26, height: 26, alignment: Alignment.center, decoration: BoxDecoration(color: ok ? const Color(0xFF16A34A) : kAc, shape: BoxShape.circle), child: ok ? const Icon(Icons.check_rounded, color: Colors.white, size: 17) : Text('$n', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13.5, height: 1.2))),
        const SizedBox(width: 9), Expanded(child: Text(t, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: kNavy))), if (act != null) act]));
  Widget _link(String t, VoidCallback on) => InkWell(borderRadius: BorderRadius.circular(8), onTap: on, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5), child: Text(t, style: const TextStyle(color: kAc, fontWeight: FontWeight.w700, fontSize: 13))));
  Widget _ib(IconData ic, String t, VoidCallback on, {bool solid = false}) => Material(color: solid ? kAc : Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: kAc, width: 1.2)), child: InkWell(borderRadius: BorderRadius.circular(12), onTap: busy ? null : on, child: Padding(padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8), child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(ic, size: 18, color: solid ? Colors.white : kAc), const SizedBox(width: 6), Flexible(child: Text(t, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: solid ? Colors.white : kAc, fontWeight: FontWeight.w700, fontSize: 13.5)))]))));

  /// سطر: الاسم والقيمة، والدوسة بتفتح تعديله من تحت
  Widget _line(String t, String val, VoidCallback on, {bool miss = false, bool first = false}) => InkWell(onTap: on, child: Container(
      padding: const EdgeInsets.symmetric(vertical: 11), decoration: BoxDecoration(border: first ? null : const Border(top: BorderSide(color: Color(0xFFEEF1F5)))),
      child: Row(children: [Text(t, style: const TextStyle(color: kMuted, fontSize: 13)), const SizedBox(width: 10), Expanded(child: Text(val.trim().isEmpty ? (miss ? 'ناقص' : '—') : val, maxLines: 2, overflow: TextOverflow.ellipsis, textAlign: TextAlign.end, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, color: miss && val.trim().isEmpty ? const Color(0xFFB45309) : kInk))), const Icon(Icons.chevron_right_rounded, size: 18, color: kMuted)])));

  Future<void> _sht(String title, List<Widget> Function() kids) async {
    FocusManager.instance.primaryFocus?.unfocus();
    await showModalBottomSheet(context: context, isScrollControlled: true, showDragHandle: true, backgroundColor: Colors.white, shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))), builder: (ctx) => Directionality(textDirection: Tr.dir, child: ValueListenableBuilder<int>(valueListenable: _vn, builder: (ctx, _, __) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom), child: ConstrainedBox(constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * .8), child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), children: [
          Padding(padding: const EdgeInsets.only(bottom: 14), child: Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17, color: kNavy))), ...kids(),
          const SizedBox(height: 8), FilledButton(onPressed: () { _commit(); Navigator.pop(ctx); }, style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(46), backgroundColor: kAc, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))), child: const Text('تمام')),
        ]))))));
    if (mounted) _commit();
  }
  /// أي حاجة لسه بتتكتب تتحفظ بحساباتها
  Future<void> _commit() async {
    FocusManager.instance.primaryFocus?.unfocus(); _editing = null; if (_deb?.isActive != true) return; _deb!.cancel();
    final l = [for (final e in tc.entries) if (e.value.text != str(f[e.key])) (e.key, e.value.text)]; for (final (k, x) in l) { await _set(k, x); }
  }

  List<Widget> _payKids() => [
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
      ];
  List<Widget> _chqKids() => [
        Row(children: [
          Expanded(child: _fld('cq', label: 'عدد الشيكات', num: true, hint: 'مثال: 1')),
          const SizedBox(width: 8),
          Expanded(child: Padding(padding: const EdgeInsets.only(bottom: 8), child: _opt(truthy(f['cqd']) ? '✅ + شيك تأمين' : '+ شيك تأمين', truthy(f['cqd']), () async { c['cqMan'] = true; f['cqd'] = !truthy(f['cqd']); await _save(); }))),
        ]),
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (final q in [1, 2, 3, 4, 6, 12]) _mini(q == 1 ? 'شيك واحد' : '$q', n0(f['cq']).round() == q, () async { c['cqMan'] = true; f['cq'] = '$q'; tc.remove('cq'); await _save(); }),
          if (Ct.rm(S) == 'p' && lst(f['pays']).isNotEmpty) _mini('بعدد الدفعات (${lst(f['pays']).length})', n0(f['cq']).round() == lst(f['pays']).length, () async { c['cqMan'] = true; f['cq'] = '${lst(f['pays']).length}'; tc.remove('cq'); await _save(); }),
          if (Ct.rm(S) == 'm' && n0(f['mo']) > 0) _mini('شيك كل شهر (${n0(f['mo']).round()})', n0(f['cq']).round() == n0(f['mo']).round(), () async { c['cqMan'] = true; f['cq'] = '${n0(f['mo']).round()}'; tc.remove('cq'); await _save(); }),
        ]),
        const SizedBox(height: 8),
        if (n0(f['cq']) > 0) Text('في العقد: ${Ct.chqTxt(f, Ct.en(S))}', style: const TextStyle(color: kMuted, fontWeight: FontWeight.w700))
        else _fld('chq', label: 'أو اكتب الشيكات بنفسك (زي ما هتتكتب في العقد)'),
      ];
  List<Widget> _depKids() => [
          Row(children: [Expanded(child: _fld('dep', label: 'التأمين (مبلغ)', num: true)), const SizedBox(width: 8), Expanded(child: Padding(padding: const EdgeInsets.only(bottom: 8), child: _seg([['chq', 'شيك'], ['cash', 'كاش']], f['depT'] == 'cash' ? 'cash' : 'chq', (x) async { f['depT'] = x; await _save(); })))]),
      ];
  List<Widget> _sigKids() {
    final sigs = Ct.sigs(S); final cur = str(c['sig']); final W = obj(c['wsig']) ?? {};
    return [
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
    ];
  }

  /// 👁 العقد نفسه في صفحة لوحده: تراجعه، تعدّل فيه، PDF، طباعة
  Future<void> _preview() async {
    await _commit(); _flush(); if (!mounted) return;
    await Navigator.of(context).push(MaterialPageRoute(builder: (ctx) => Directionality(textDirection: Tr.dir, child: ValueListenableBuilder<int>(valueListenable: _vn, builder: (ctx, x, __) => Scaffold(
          appBar: AppBar(title: const Text('العقد'), actions: [IconButton(tooltip: 'طباعة', onPressed: _print, icon: const Icon(Icons.print_outlined)), IconButton(tooltip: 'تنزيل PDF', onPressed: _pdf, icon: const Icon(Icons.picture_as_pdf_outlined))]),
          body: ListView(padding: const EdgeInsets.fromLTRB(12, 12, 12, 30), children: [CtPaper(key: ValueKey('paper$x'), build: () => _bytes(), onEdit: _write, onPick: _pickF)]),
          bottomNavigationBar: SafeArea(child: Padding(padding: const EdgeInsets.fromLTRB(12, 8, 12, 10), child: Row(children: [Expanded(child: _ib(Icons.edit_note_rounded, 'عدّل في العقد', _write)), const SizedBox(width: 9), Expanded(child: _ib(Icons.send_rounded, 'ابعت واتساب', _go, solid: true))]))),
        )))));
  }

  /// الإرسال: لو فيه ناقص بيقولك عليه الأول
  Future<void> _go() async {
    await _commit(); _flush(); if (!mounted) return; final miss = Ct.missing(S);
    if (miss.isNotEmpty && !await confirmDlg(context, 'لسه ناقص في العقد: ${miss.join('، ')}.\nتبعته كده؟', ok: 'ابعته كده')) return;
    if (mounted) await _send();
  }

  Future<void> _more(String k) async {
    await _commit(); if (!mounted) return;
    switch (k) {
      case 'arc': await _arcPage();
      case 'fill': await _fill(); if (mounted) setState(_prep);
      case 'tpl': await _tplSheet(); if (mounted) setState(_prep);
      case 'new':
        if (!await confirmDlg(context, 'تبدأ عقد جديد؟ كل الخانات هتبقى فاضية (إلا رقمك ورقم الصيانة)، والمؤجر والاستديو بتختارهم من المحفوظين. العقد ده محفوظ.', ok: 'عقد جديد')) return;
        CtArc.upsert(S, c); Ct.newContract(S); tc.clear(); _prep(); await _save('📝 عقد جديد');
      case 'orig':
        if (!await confirmDlg(context, 'ترجّع نص العقد الأصلي؟ أي تعديل كتبته بإيدك على ورقة العقد هيتمسح (البيانات اللي في الفورم مش هتتمسح).', ok: '↺ رجّعه')) return; c['html'] = ''; await _save();
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Ct.tpl(S), rm = Ct.rm(S); final miss = Ct.missing(S), iss = Ct.issues(S); final W = obj(c['wsig']) ?? {}; final nm = str(f['tn']).trim(); final mo = n0(f['mo']).round();
    final okL = str(f['ll']).trim().isNotEmpty && str(f['lid']).trim().isNotEmpty, okT = _ok('tn') == true, okS = str(f['sub']).trim().isNotEmpty, okR = _ok('rent') == true && _ok('pay') == true, okN = str(f['lph']).trim().isNotEmpty && str(f['mph']).trim().isNotEmpty; final rg = Ct.regOf(S, c);
    final list = ListView(padding: const EdgeInsets.fromLTRB(12, 10, 12, 20), children: [
      Row(children: [
        Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(nm.isEmpty ? 'عقد جديد' : 'عقد $nm', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17, color: kNavy)),
          Text(miss.isEmpty ? 'البيانات كاملة' : 'ناقص ${miss.length} ${miss.length > 10 ? 'خانة' : miss.length == 1 ? 'خانة واحدة' : miss.length == 2 ? '(خانتين)' : 'خانات'}', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: miss.isEmpty ? const Color(0xFF16A34A) : const Color(0xFFB45309))),
        ]))),
        _link('المحفوظة (${objs(CtArc.all(S)).where((e) => !Ct.done(S, e, hakim: kHakim)).length})', () => _more('arc')),
        PopupMenuButton<String>(onSelected: _more, itemBuilder: (_) => const [PopupMenuItem(value: 'new', child: Text('عقد جديد')), PopupMenuItem(value: 'fill', child: Text('املا من عقد مستأجر')), PopupMenuItem(value: 'tpl', child: Text('النماذج')), PopupMenuItem(value: 'orig', child: Text('رجّع نص العقد الأصلي'))]),
      ]),
      const SizedBox(height: 8),
      // الترتيب زي ما أسامه طلبه: المؤجر، العميل، الاستديو، المدة والإيجار، أرقامك، التوقيعات
      _card([
        _ttl(1, 'المؤجر', okL, act: _link(okL ? 'غيّره' : 'اختار من المحفوظين', () => _pickF('ll'))),
        if (!okL || _open.contains('ll')) ...[_ib(Icons.badge_outlined, 'صوّر هوية المؤجر', () => _readId(true)), const SizedBox(height: 12), _fld('ll', label: 'الاسم'), _fld('lid', label: 'رقم الهوية')]
        else InkWell(onTap: () => setState(() => _open.add('ll')), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [Text(str(f['ll']), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)), Text(str(f['lid']), textDirection: TextDirection.ltr, textAlign: TextAlign.right, style: const TextStyle(color: kMuted, fontSize: 13))])),
      ]),
      _card([
        _ttl(2, 'العميل', okT, act: okT ? _link(_open.contains('tn') ? 'تمام' : 'تعديل', () { _commit(); setState(() => _open.contains('tn') ? _open.remove('tn') : _open.add('tn')); }) : null),
        Row(children: [Expanded(child: _ib(Icons.badge_outlined, okT ? 'صوّر هوية تانية' : 'صوّر الهوية', () => _readId(false), solid: !okT)), const SizedBox(width: 8), Expanded(child: _ib(Icons.phone_iphone_rounded, 'صورة الرقم', _readPhone))]),
        if (busy) const Padding(padding: EdgeInsets.only(top: 8), child: LinearProgressIndicator()),
        _idThumbs(),
        const SizedBox(height: 12),
        if (!okT || _open.contains('tn')) ...[_fld('tn'), _fld('tid'), _pair(_fld('nat', label: 'الجنسية'), _fld('ph', label: 'الموبايل', hint: '0501234567'))]
        else InkWell(onTap: () => setState(() => _open.add('tn')), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(nm, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)), Text(_j([str(f['nat']), str(f['ph'])]), style: const TextStyle(color: kMuted, fontSize: 13)), Text(str(f['tid']), textDirection: TextDirection.ltr, style: const TextStyle(color: kMuted, fontSize: 13))])),
      ]),
      _card([
        _ttl(3, 'الاستديو', okS, act: _link('اختار من استديوهاتك', () => _pickF('sub'))),
        _fld('sub', label: 'اسم الاستديو والعنوان'),
        _seg([['a', 'مفروش'], ['b', 'فاضي']], t, (x) async { Ct.switchTpl(S, x); tc.clear(); Ct.phDef(S); await _save(); }),
      ]),
      _card([
        _ttl(4, 'المدة والإيجار', okR),
        Row(children: [for (final (i, q) in const [(1, 'شهر'), (3, '3 شهور'), (6, '6 شهور'), (12, 'سنة')].indexed) ...[if (i > 0) const SizedBox(width: 6), Expanded(child: _opt(q.$2, mo == q.$1, () async { await _commit(); await _set('mo', '${q.$1}'); }))]]),
        const SizedBox(height: 11),
        _pair(_fld('mo', label: 'أو اكتب عدد الشهور', num: true), _fld('st', label: 'العقد يبدأ')),
        if (rm == 'm') _fld('rent', label: 'الإيجار في الشهر (درهم)', num: true) else _fld('tot', label: 'إجمالي الإيجار (درهم)', num: true),
        const Text('دول بيتحسبوا لوحدهم. دوس على أي سطر تغيّره', style: TextStyle(color: kMuted, fontSize: 12.5)),
        _line('ينتهي', Ct.dm(str(f['en'])), () => _sht('نهاية العقد', () => [_fld('en')]), first: true, miss: true),
        _line('الإجمالي', truthy(f['tot']) ? money(n0(f['tot'])) : '', () => _sht('طريقة الإيجار', _payKids)),
        _line('طريقة الإيجار', rm == 'm' ? _j(['شهري', n0(f['due']) <= 0 ? '' : n0(f['due']) >= 31 ? 'آخر يوم في الشهر' : 'يوم ${f['due']}']) : 'دفعات (${lst(f['pays']).length})', () => _sht('طريقة الإيجار', _payKids)),
        _line('الشيكات', n0(f['cq']) > 0 ? Ct.chqTxt(f, false) : str(f['chq']), () => _sht('الشيكات', _chqKids)),
        if (t == 'b') _line('التأمين', str(f['dep']).isEmpty ? '' : '${f['dep']} ${f['depT'] == 'cash' ? 'كاش' : 'شيك'}', () => _sht('التأمين', _depKids)),
      ]),
      _card([
        _ttl(5, 'أرقامك في العقد', okN, act: okN ? _link(_open.contains('nums') ? 'تمام' : 'تعديل', () { _commit(); setState(() => _open.contains('nums') ? _open.remove('nums') : _open.add('nums')); }) : null),
        if (!okN || _open.contains('nums')) ...[_pair(_fld('lph', label: 'رقمك', hint: '0501234567'), _fld('mph', label: 'رقم الصيانة', hint: '0501234567')), const Text('اكتبهم مرة واحدة، وهيتحطوا لوحدهم في كل عقد جديد.', style: TextStyle(color: kMuted, fontSize: 12.5))]
        else InkWell(onTap: () => setState(() => _open.add('nums')), child: Text('رقمك: ${f['lph']}\nالصيانة: ${f['mph']}', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5, height: 1.7))),
      ]),
      _card([
        _ttl(6, 'التوقيعات', Ct.landlordSig(S) != null && truthy(c['tsig'])),
        _line('المؤجر', Ct.landlordSig(S) != null ? 'موقّع ✓' : 'لسه', () => _sht('التوقيعات', _sigKids), first: true),
        _line('المستأجر', truthy(c['tsig']) ? 'موقّع ✓' : 'لسه', () => _sht('التوقيعات', _sigKids)),
        _line('الشهود', W.values.any(truthy) ? 'موقّع ✓' : 'لسه', () => _sht('التوقيعات', _sigKids)),
      ]),
      _card([
        _line('لغة العقد', const {'ar': 'عربي', 'en': 'English', 'bi': 'عربي + English'}[Ct.cl(S)]!, () => _sht('لغة العقد', () => [_seg([['ar', 'عربي'], ['en', 'English'], ['bi', 'عربي + EN']], Ct.cl(S), _lang)]), first: true),
        _line('بنود العقد', _edSum(), () => _sht('تعديل العقد', _edKids)),
      ]),
      if (iss.isNotEmpty) Container(
        margin: const EdgeInsets.only(bottom: 10), padding: const EdgeInsets.all(13), decoration: BoxDecoration(color: const Color(0xFFFDECEC), borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFF5C2C2))),
        child: Text('راجع في العقد:\n• ${iss.join('\n• ')}', style: const TextStyle(color: Color(0xFF9B1C1C), fontWeight: FontWeight.w600, height: 1.6))),
      Row(children: [
        Expanded(child: _ib(Icons.save_outlined, 'احفظ العقد', _keep)),
        if (!kHakim && rg == null) ...[const SizedBox(width: 9), Expanded(child: _ib(Icons.how_to_reg_rounded, 'سجّله مستأجر', _toLease))],
      ]),
      if (!kHakim && rg != null) Padding(padding: const EdgeInsets.only(top: 10), child: ctRegBadge(rg)),
    ]);
    final bar = Container(padding: const EdgeInsets.fromLTRB(12, 9, 12, 9), decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: Color(0xFFE6EAF0)))), child: Row(children: [
      Expanded(flex: 2, child: _ib(Icons.description_outlined, 'شوف العقد', _preview)), const SizedBox(width: 9), Expanded(flex: 3, child: _ib(Icons.send_rounded, 'ابعت واتساب', _go, solid: true))]));
    final body = Column(children: [Expanded(child: list), bar]);
    if (widget.inTab) return body;
    return Directionality(textDirection: Tr.dir, child: Scaffold(backgroundColor: const Color(0xFFF1F4F9), appBar: AppBar(title: Text(Tr.t('📝 عقد العميل'))), body: SafeArea(top: false, child: body)));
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

/// العقد اللي بيخرج من التطبيق (طباعة أو إرسال) بيبقى صور عالية الدقة: الحروف ماتتقطّعش عند أي طابعة. لو فشل يرجّع الأصلي
Future<Uint8List> ctSolid(BuildContext context, Uint8List pdf) async {
  toast(context, '📄 بجهّز العقد…');
  try {
    final o = <Uint8List>[];
    await for (final p in Printing.raster(pdf, dpi: 300)) { o.add(await compute(rawToJpg, (p.pixels, p.width, p.height))); }
    return o.isEmpty ? pdf : await jpgsPdf(o);
  } catch (_) { return pdf; }
}

/* ═════════ إرسال وتسجيل أي عقد (المفتوح أو المحفوظ) ═════════ */
/// 📤 ابعت العقد للعميل على واتساب: PDF بالتوقيع أو من غيره. [S] فيها ct و sigs بس
Future<void> ctSend(BuildContext context, Obj S) async {
  CtPdf.loader ??= rootBundle.load;
  final c = Ct.ct(S), f = Ct.F(S); final ph = Ct.phone(f);
  final hasSig = Ct.landlordSig(S) != null || truthy(c['tsig']) || (obj(c['wsig'])?.values.any((x) => truthy(x)) ?? false);
  final s = await showDialog<String>(context: context, builder: (ctx) => Directionality(textDirection: Tr.dir, child: AlertDialog(
    title: const Text('📤 ابعت العقد للعميل'),
    content: const Text('هتفتح شاشة المشاركة بملف العقد PDF، وتختار تبعته فين'),
    actions: [
      TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
      if (ph.isNotEmpty) TextButton(onPressed: () => Navigator.pop(ctx, 'w'), child: const Text('شات العميل على طول')),
      OutlinedButton(onPressed: () => Navigator.pop(ctx, '0'), child: const Text('📄 PDF من غير توقيع')),
      FilledButton(onPressed: hasSig ? () => Navigator.pop(ctx, '1') : null, child: Text(hasSig ? '✍️ PDF بالتوقيع' : '✍️ (مفيش توقيع)')),
    ],
  )));
  if (s == null) return;
  final msg = 'مرحبا ${str(f['tn'])} 👋\nعقد إيجار ${str(f['sub'])}\nمن ${str(f['st'])} إلى ${str(f['en'])}\nالإيجار الشهري: ${str(f['rent'])} درهم${truthy(f['mo']) ? ' • ${f['mo']} شهر' : ''}\nنسخة العقد PDF مرفقة.';
  final nm = str(f['tn']).trim().replaceAll(RegExp(r'\s+'), '-');
  try {
    final v = Uint8List.fromList(await CtPdf.build(Ct.finalHtml(S, withSig: s == '1' || (s == 'w' && hasSig)))); if (!context.mounted) return;
    final b = await ctSolid(context, v);
    final fn = 'contract-${nm.isEmpty ? 'contract' : nm}.pdf';
    // 🐞 كان بيفتح الشات وشاشة المشاركة مع بعض فالملف مابيوصلش — دلوقتي الملف نفسه بيروح للشات على طول
    final r = s == 'w' ? await Native.waFile(b, fn, ph, msg) : 'fail'; // أسامه عايز المشاركة العادية هي الأساس
    if (r == 'fail') await Printing.sharePdf(bytes: b, filename: fn, subject: msg);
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
  String q = ''; bool old = false;
  Obj get S => Store.I.S;
  Widget _seg(String t, bool on, VoidCallback f) => Expanded(child: InkWell(borderRadius: BorderRadius.circular(11), onTap: f, child: Container(height: 40, alignment: Alignment.center, decoration: BoxDecoration(color: on ? Colors.white : Colors.transparent, borderRadius: BorderRadius.circular(11), boxShadow: on ? const [BoxShadow(color: Color(0x1A000000), blurRadius: 6, offset: Offset(0, 2))] : null), child: Text(t, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: on ? kNavy : kMuted)))));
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
    // 🗄 اللي خلص في الأرشيف لوحده، والشغال بس قدامك. البحث بيدوّر في الاتنين
    final dn = {for (final e in all) if (Ct.done(S, e, hakim: kHakim)) e['id']}; final ol = Ct.oldLeases(S); final nOld = dn.length + ol.length;
    bool hit(String t) => t.toLowerCase().contains(q.toLowerCase());
    final L = all.where((e) => q.isEmpty ? dn.contains(e['id']) == old : hit('${e['tn']} ${e['sub']} ${e['subU']} ${e['ph']} ${e['tid']}')).toList();
    final OL = ol.where((x) => q.isEmpty ? old : hit('${x['L']!['tenant']} ${x['u']!['name']} ${x['L']!['phone']} ${x['L']!['tid']}')).toList();
    String dt(dynamic ms) { final d = DateTime.fromMillisecondsSinceEpoch(n0(ms).toInt()); return '${d.day}/${d.month}/${d.year}'; }
    return Directionality(textDirection: Tr.dir, child: Scaffold(
      appBar: AppBar(title: const Text('📁 العقود المحفوظة')),
      body: ListView(padding: const EdgeInsets.fromLTRB(10, 10, 10, 40), children: [
        TextField(decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'دوّر باسم المستأجر، الاستديو، الرقم…', border: OutlineInputBorder(), isDense: true), onChanged: (x) => setState(() => q = x.trim())),
        const SizedBox(height: 10),
        if (q.isEmpty) Container(margin: const EdgeInsets.only(bottom: 10), padding: const EdgeInsets.all(4), decoration: BoxDecoration(color: const Color(0xFFE5EAF1), borderRadius: BorderRadius.circular(14)), child: Row(children: [
          _seg('الشغالة (${all.length - dn.length})', !old, () => setState(() => old = false)), _seg('الأرشيف ($nOld)', old, () => setState(() => old = true)),
        ])),
        if (all.isNotEmpty && L.isEmpty && OL.isEmpty) Padding(padding: const EdgeInsets.all(24), child: Text(q.isNotEmpty ? 'مفيش عقد بالاسم أو الرقم ده' : old ? 'الأرشيف فاضي' : 'مفيش عقود شغالة. اللي خلصت في الأرشيف', textAlign: TextAlign.center, style: const TextStyle(color: kMuted))),
        if (all.isEmpty && !old && q.isEmpty) const Padding(padding: EdgeInsets.all(24), child: Text('لسه مفيش عقود محفوظة.\nأي عقد بتعمله من دلوقتي بيتحفظ هنا لوحده مع صورة الهوية.', textAlign: TextAlign.center, style: TextStyle(color: kMuted, height: 1.7))),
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
        // مستأجرين خلصت عقودهم في الاستديوهات من غير عقد مكتوب هنا
        for (final x in OL) Card(child: ListTile(
          title: Text(str(x['L']!['tenant']).isEmpty ? 'مستأجر' : str(x['L']!['tenant']), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
          subtitle: Text('${str(x['u']!['name'])}\nمن ${Ct.dm(str(x['L']!['start']))} لـ ${Ct.dm(truthy(x['L']!['exit']) ? str(x['L']!['exit']) : str(x['L']!['end']))} • ${money(n0(x['L']!['rent']))} في الشهر', style: const TextStyle(fontSize: 12.5, height: 1.5)),
          isThreeLine: true, trailing: const Icon(Icons.chevron_left),
          onTap: () async { await Navigator.of(context).push(MaterialPageRoute(builder: (_) => UnitDetail(x['u']!, old: true))); if (mounted) setState(() {}); },
        )),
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
  static const _plain = {'ll', 'lid', 'tn', 'tid', 'nat', 'ph', 'sub', 'lph', 'mph'};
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
          Expanded(child: _tf(e.value, ltr: ['lid', 'tid', 'ph', 'lph', 'mph'].contains(e.key), h: const ['ll', 'lid', 'sub'].contains(e.key) ? 'دوس واختار' : 'اكتب هنا', pick: const ['ll', 'lid', 'sub'].contains(e.key) ? () => _pickW(e.key) : null)),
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
