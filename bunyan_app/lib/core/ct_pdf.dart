/// عقد العميل → PDF من غير WebView: بيقرا نفس نموذج العقد المحفوظ (S.ct.html) ويرسمه بمكتبة pdf (Dart) بخط بنيان العربي
import 'dart:convert';
import 'dart:typed_data';
import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as hp;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// مكان خانة في ورقة العقد (نِسَب من الصفحة) — علشان تدوس عليها في الشاشة
class CtHit { final String k; final int page; final double l, t, r, b; final bool empty; const CtHit(this.k, this.page, this.l, this.t, this.r, this.b, this.empty); }

class _Mark extends pw.SingleChildWidget {
  final String k; final bool empty; final List<CtHit> out;
  _Mark(this.k, this.empty, this.out, pw.Widget child) : super(child: child);
  @override
  void paint(pw.Context context) {
    super.paint(context); paintChild(context);
    try {
      final m = context.canvas.getTransform().storage, x = box!; final pg = context.page.pageFormat;
      final x0 = m[0] * x.left + m[4] * x.bottom + m[12], y0 = m[1] * x.left + m[5] * x.bottom + m[13], x1 = m[0] * x.right + m[4] * x.top + m[12], y1 = m[1] * x.right + m[5] * x.top + m[13];
      out.add(CtHit(k, context.pageNumber - 1, x0 / pg.width, 1 - y1 / pg.height, x1 / pg.width, 1 - y0 / pg.height, empty));
    } catch (_) {}
  }
}

class CtPdf {
  /// خانات آخر عقد اترسم
  static List<CtHit> hits = [];
  static List<CtHit> _cur = [];
  /// الخانة الفاضية بتترسم رفيعة: نمدّها لحد أول الصف اللي بعدها علشان الدوسة تبقى على الخانة كلها
  static List<CtHit> _full(List<CtHit> l) => [for (final x in l) () { if (x.b - x.t >= .018) return x; var n = x.t + .023; for (final y in l) { if (y.page == x.page && y.t > x.t + .008 && y.t < n) n = y.t; } return CtHit(x.k, x.page, x.l, x.t, x.r, n, x.empty); }()];
  static final _ar = RegExp('[؀-ۿ]');
  static pw.Font? _f, _m, _b, _h; static List<pw.Font> _fb = [];
  /// الخطوط بتتبعت من برّه (rootBundle في التطبيق، ملف في الاختبار)
  static Future<ByteData> Function(String path)? loader;
  static Future<void> _fonts() async {
    if (_h != null) return;
    Future<pw.Font> g(String p) async => pw.Font.ttf(await loader!(p));
    _fb = [await g('fonts/PlexArabic-500.ttf')];
    _f = await g('assets/fonts/ct-400.ttf'); _m = await g('assets/fonts/ct-600.ttf'); _b = await g('assets/fonts/ct-700.ttf'); _h = await g('assets/fonts/ct-head.ttf');
  }
  static String _t(dom.Element e) => e.text.replaceAll('\u00a0', ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
  static bool _isAr(String s) => _ar.hasMatch(s);
  static pw.TextDirection _dir(String s) => _isAr(s) ? pw.TextDirection.rtl : pw.TextDirection.ltr;
  // ألوان الشكل اللي أسامه اختاره (29 ديسمبر 2026)
  static const ink = PdfColor.fromInt(0xFF23252B), navy = PdfColor.fromInt(0xFF1F2F4D), gold = PdfColor.fromInt(0xFFB08D3C), line = PdfColor.fromInt(0xFFD9C9A0), cream = PdfColor.fromInt(0xFFF8F4EA), mute = PdfColor.fromInt(0xFF6B675C), num_ = PdfColor.fromInt(0xFF8D6D24);

  /// مقاس من التصميم (بكسل) ← نقط، × مقاس الصفحة الحالي
  static double _s = 1;
  static double _x(num px) => px * .75 * _s;

  static pw.Widget _txt(String s, {double size = 14.6, pw.Font? font, pw.TextAlign? align, PdfColor color = ink, double gap = 0}) =>
      pw.Text(s, textDirection: _dir(s), textAlign: align ?? (_isAr(s) ? pw.TextAlign.right : pw.TextAlign.left), style: pw.TextStyle(font: font ?? _f, fontFallback: _fb, fontSize: _x(size), color: color, lineSpacing: _x(gap)));
  static pw.Widget _head(String s, {double size = 20}) => _txt(s, size: size, font: _h, color: navy);

  /* ───── قراية العقد من الـ HTML (نفس المحفوظ، القديم والجديد) ───── */
  static const _lbl = <String, List<String>>{
    'll': ['Landlord Name', 'اسم المؤجر', 'Landlord', 'المؤجر'], 'lid': ['Landlord ID', 'رقم هوية المؤجر'], 'tn': ['Tenant Name', 'اسم المستأجر'], 'tid': ['Tenant ID', 'رقم هوية المستأجر'],
    'nat': ["Tenant's Nationality", 'جنسية المستأجر', 'Nationality', 'الجنسية'], 'ph': ['Tenant Mobile No.', 'رقم موبايل المستأجر', 'Mobile', 'رقم الموبايل'], 'sub': ['Tenancy Subject', 'موضوع الإيجار'], 'mo': ['Contract Period', 'مدة العقد'],
    'st': ['Start', 'Start Date', 'بداية العقد'], 'en': ['End', 'End Date', 'نهاية العقد'], 'tot': ['Total Rent', 'إجمالي الإيجار'], 'mr': ['Monthly Rent', 'الإيجار الشهري'], 'pc': ['Payments', 'الدفعات'], 'chq': ['Cheques', 'عدد الشيكات'], 'dep2': ['Security Deposit', 'التأمين'], 'lph': ['Contact No.', 'رقم التواصل'], 'mph': ['Maintenance No.', 'رقم الصيانة']};
  /// الأسامي المختصرة جوه قسم المؤجر والمستأجر (لو مغيّر الاسم بإيدك بيفضل اسمك)
  static const _short = {'ll': ['Name', 'الاسم'], 'tn': ['Name', 'الاسم'], 'lid': ['ID No.', 'رقم الهوية'], 'tid': ['ID No.', 'رقم الهوية'], 'nat': ['Nationality', 'الجنسية'], 'ph': ['Mobile', 'رقم الموبايل'], 'st': ['Start Date', 'بداية العقد'], 'en': ['End Date', 'نهاية العقد'], 'lph': ['Mobile', 'رقم الموبايل']};

  static List<_Fld> _fields(dom.Element root) {
    final out = <_Fld>[];
    for (final t in root.querySelectorAll('table')) {
      if (t.classes.contains('tc2') || t.classes.contains('ptb')) continue;
      final kv = t.classes.contains('kv');
      for (final tr in t.querySelectorAll('tr')) {
        var td = tr.children.where((c) => c.localName == 'td').toList(); if (td.length < 2) continue;
        if (td.any((c) => c.attributes['rowspan'] != null)) td = [for (final c in td) if (c.attributes['rowspan'] == null) c];
        if (td.length < 2) continue;
        final v = kv ? td.last : td[1]; final a = _t(td.first), z = kv || td.length < 3 ? '' : _t(td[2]);
        var k = v.attributes['data-k'] ?? v.querySelector('[data-f]')?.attributes['data-f'] ?? '';
        if (k.isEmpty) k = _lbl.entries.where((e) => e.value.contains(a) || (z.isNotEmpty && e.value.contains(z))).firstOrNull?.key ?? '';
        out.add(_Fld(k, kv && _isAr(a) ? '' : a, kv ? (_isAr(a) ? a : '') : z, _t(v)));
      }
    }
    return out;
  }

  /* ───── الرسم ───── */
  static pw.Widget _lab(_Fld f, {bool center = false}) {
    final sh = _short[f.k], d = _lbl[f.k] ?? const <String>[];
    final en = f.en.isEmpty ? '' : (sh != null && d.contains(f.en) ? sh[0] : f.en), ar = f.ar.isEmpty ? '' : (sh != null && d.contains(f.ar) ? sh[1] : f.ar);
    pw.Widget t(String s) => _txt(s, size: 13, color: mute);
    if (en.isEmpty || ar.isEmpty) return t(en.isEmpty ? ar : en);
    return pw.FittedBox(fit: pw.BoxFit.scaleDown, child: pw.Row(mainAxisSize: pw.MainAxisSize.min, children: [t(en), pw.SizedBox(width: _x(7)), t(ar)]));
  }
  /// 052 809 1984 — رقم الموبايل مقسوم علشان يتقري بسهولة
  static String phone(String v) { final t = v.trim(); return RegExp(r'^05\d{8}$').hasMatch(t) ? '${t.substring(0, 3)} ${t.substring(3, 6)} ${t.substring(6)}' : t; }
  /// خانة: الاسم فوق والقيمة تحته على سطر واحد
  static pw.Widget _cell(_Fld f, bool rtl, {double size = 14.6, bool center = false, pw.Font? font, PdfColor color = ink, String? main, String sub = ''}) {
    final al = center ? pw.Alignment.center : rtl ? pw.Alignment.centerRight : pw.Alignment.centerLeft; final v = main ?? (const ['lph', 'mph', 'ph'].contains(f.k) ? phone(f.v) : f.v);
    return pw.Column(crossAxisAlignment: center ? pw.CrossAxisAlignment.center : rtl ? pw.CrossAxisAlignment.end : pw.CrossAxisAlignment.start, mainAxisSize: pw.MainAxisSize.min, children: [
      _lab(f, center: center),
      _mk(f, pw.Container(width: double.infinity, height: _x(size * 1.55), alignment: al, child: v.isEmpty ? pw.SizedBox() : pw.FittedBox(fit: pw.BoxFit.scaleDown, alignment: al, child: _txt(v, size: size, font: font ?? _m, color: color)))),
      if (sub.isNotEmpty) sub.trim().isEmpty ? _txt(' ', size: 13) : pw.FittedBox(fit: pw.BoxFit.scaleDown, child: _txt(sub, size: 13, color: ink)),
    ]);
  }
  static pw.Widget _mk(_Fld f, pw.Widget w) => f.k.isEmpty || f.k.startsWith('@') ? w : _Mark(f.k, f.v.isEmpty, _cur, w);
  static List<pw.Widget> _ord(bool rtl, List<pw.Widget> l) => rtl ? l.reversed.toList() : l;
  static pw.Widget _vl(double h) => pw.Container(width: .75, height: _x(h), color: line);
  /// خانات جنب بعض بالتساوي وبينهم خط
  static pw.Widget _strip(bool rtl, List<pw.Widget> cs, double h) => pw.Row(children: _ord(rtl, [for (final (i, c) in cs.indexed) ...[if (i > 0) _vl(h), pw.Expanded(child: pw.Padding(padding: pw.EdgeInsets.symmetric(horizontal: _x(8)), child: c))]]));

  static pw.Widget _party(String en, String ar, bool rtl, List<List<_Fld>> cols, [List<_Fld> last = const []]) => pw.Column(crossAxisAlignment: rtl ? pw.CrossAxisAlignment.end : pw.CrossAxisAlignment.start, children: [
        _title(en, ar, rtl), pw.SizedBox(height: _x(7)),
        pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: _ord(rtl, [for (final (i, c) in cols.indexed) ...[if (i > 0) pw.SizedBox(width: _x(16)), pw.Expanded(child: pw.Column(children: [for (final (j, f) in c.indexed) ...[if (j > 0) pw.SizedBox(height: _x(9)), _cell(f, rtl)]]))]])),
        // رقم الهوية وجنبه رقم الموبايل (المؤجر)
        if (last.isNotEmpty) ...[pw.SizedBox(height: _x(9)), pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: _ord(rtl, [for (final (i, f) in last.indexed) ...[if (i > 0) pw.SizedBox(width: _x(12)), pw.Expanded(flex: f.k == 'lid' ? 58 : 42, child: _cell(f, rtl))]]))],
      ]);
  static pw.Widget _title(String en, String ar, bool rtl, {double size = 20}) {
    if (en.isEmpty || ar.isEmpty) return _head(en.isEmpty ? ar : en, size: size);
    return pw.Row(mainAxisSize: pw.MainAxisSize.min, crossAxisAlignment: pw.CrossAxisAlignment.end, children: [_head(en, size: size * .8), pw.SizedBox(width: _x(10)), _head(ar, size: size)]);
  }

  static pw.Widget _pays(dom.Element table) {
    final rows = table.querySelectorAll('tr'); final rtl = rows.isNotEmpty && !RegExp('[A-Za-z]').hasMatch(_t(rows.first)) && _isAr(_t(rows.first));
    return pw.Table(border: pw.TableBorder.all(color: line, width: .75), defaultVerticalAlignment: pw.TableCellVerticalAlignment.middle, children: [
      for (var r = 0; r < rows.length; r++) pw.TableRow(decoration: r == 0 ? const pw.BoxDecoration(color: cream) : null, children: [
        for (final c in (rtl ? rows[r].children.reversed : rows[r].children).where((c) => c.localName == 'td')) pw.Container(alignment: pw.Alignment.center, padding: pw.EdgeInsets.symmetric(horizontal: _x(4), vertical: _x(3)), child: _txt(_t(c), size: r == 0 ? 12 : 13.5, font: r == 0 ? _f : _m, color: r == 0 ? mute : ink, align: pw.TextAlign.center)),
      ]),
    ]);
  }

  static pw.Widget _term(String s, bool rtl, double size) {
    final m = RegExp(r'^(\d+)\.\s*').firstMatch(s); final n = m?[1] ?? '', b = m == null ? s : s.substring(m.end);
    return pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: _ord(rtl, [
      pw.SizedBox(width: _x(size * 1.9), child: _txt(n, size: size, font: _b, color: num_, align: rtl ? pw.TextAlign.right : pw.TextAlign.left)),
      pw.Expanded(child: pw.Align(alignment: rtl ? pw.Alignment.topRight : pw.Alignment.topLeft, child: _txt(b, size: size, gap: 3))),
    ]));
  }
  static List<pw.Widget> _terms(dom.Element t) {
    final out = <pw.Widget>[];
    for (final tr in t.querySelectorAll('tr')) {
      final c = [for (final x in tr.children) if (x.localName == 'td') _t(x)];
      out.add(pw.Padding(padding: pw.EdgeInsets.symmetric(vertical: _x(c.length > 1 ? 2.5 : 4)), child: c.length > 1
          ? pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [pw.Expanded(child: _term(c[0], false, 12.4)), pw.SizedBox(width: _x(22)), pw.Expanded(child: _term(c[1], true, 13))])
          : _term(c.isEmpty ? '' : c.first, c.isNotEmpty && t.querySelector('td.ta') != null, 14.6)));
    }
    return out;
  }

  static pw.Widget _sigs(dom.Element sg) {
    final ds = sg.children.where((c) => c.localName == 'div').toList();
    return pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
      for (final (i, d) in ds.indexed) ...[if (i > 0) pw.SizedBox(width: _x(22)), pw.Expanded(child: pw.Column(children: [
        pw.SizedBox(height: _x(50), child: () {
          final src = d.querySelector('img')?.attributes['src'] ?? '';
          if (src.startsWith('data:image')) { try { return pw.Image(pw.MemoryImage(base64.decode(src.substring(src.indexOf(',') + 1))), fit: pw.BoxFit.contain); } catch (_) {} }
          return pw.SizedBox();
        }()),
        pw.Container(height: 1, color: ink), pw.SizedBox(height: _x(5)),
        _txt(d.nodes.whereType<dom.Text>().map((t) => t.text).join(' ').trim(), size: 13.6, font: _m, align: pw.TextAlign.center),
        if (d.querySelector('small') != null) _txt(_t(d.querySelector('small')!), size: 12.6, color: mute, align: pw.TextAlign.center),
      ]))],
    ]);
  }

  /// أقسام الورقة: كل قسم لوحده، والمسافات بينهم بتتوزع على الصفحة
  static List<List<pw.Widget>> _blocks(dom.Element root) {
    final cls = root.classes, bi = !cls.contains('ar') && !cls.contains('en'), rtl = !cls.contains('en');
    String E(String s) => rtl && !bi ? '' : s; String A(String s) => rtl ? s : '';
    final F = _fields(root); _Fld? g(String k) => F.where((x) => x.k == k).firstOrNull; final used = <_Fld>{};
    List<_Fld> pick(List<String> ks) => [for (final k in ks) if (g(k) != null) () { used.add(g(k)!); return g(k)!; }()];
    final out = <List<pw.Widget>>[];
    // العنوان
    final h1 = root.querySelector('h1');
    if (h1 != null) {
      final sm = h1.querySelector('small'), main = h1.nodes.whereType<dom.Text>().map((t) => t.text).join(' ').trim();
      out.add([pw.Center(child: _txt(sm == null ? (main.isEmpty ? _t(h1) : main) : _t(sm), size: 42, font: _h, color: navy, align: pw.TextAlign.center)),
        if (sm != null) pw.Center(child: _txt(main, size: 21, font: _h, color: navy, align: pw.TextAlign.center)),
        pw.SizedBox(height: _x(4)), pw.Center(child: pw.Container(width: _x(120), height: _x(2), color: gold))]);
    }
    // المؤجر | المستأجر
    final l = pick(['ll', 'lid']), lp = pick(['lph']), mt = pick(['mph']), t1 = pick(['tn', 'tid']), t2 = pick(['nat', 'ph']);
    if (l.isNotEmpty || lp.isNotEmpty || t1.isNotEmpty || t2.isNotEmpty) {
      final wide = bi || l.any((f) => !_isAr(f.v) && f.v.length > 30);
      out.add([pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: _ord(rtl, [
        pw.Expanded(flex: wide ? 48 : 42, child: _party(E('Landlord'), A('المؤجر'), rtl, [l.where((f) => lp.isEmpty || f.k == 'll').toList()], [if (lp.isNotEmpty) ...l.where((f) => f.k != 'll'), ...lp])),
        pw.SizedBox(width: _x(18)), _vl(138), pw.SizedBox(width: _x(18)),
        pw.Expanded(flex: wide ? 52 : 58, child: _party(E('Tenant'), A('المستأجر'), rtl, [if (t1.isNotEmpty) t1, if (t2.isNotEmpty) t2])),
      ]))]);
    }
    // موضوع الإيجار
    for (final f in pick(['sub'])) {
      out.add([pw.Container(decoration: const pw.BoxDecoration(border: pw.Border.symmetric(horizontal: pw.BorderSide(color: line, width: .75))), padding: pw.EdgeInsets.symmetric(vertical: _x(9)), child: pw.Row(children: _ord(rtl, [
        _title(f.en, f.ar, rtl, size: 19), pw.SizedBox(width: _x(24)),
        pw.Expanded(child: _mk(f, pw.Container(height: _x(26), alignment: rtl ? pw.Alignment.centerRight : pw.Alignment.centerLeft, child: f.v.isEmpty ? pw.SizedBox() : pw.FittedBox(fit: pw.BoxFit.scaleDown, child: _txt(f.v, size: 16.5, font: _m))))),
      ])))]);
    }
    // التواريخ
    final d = pick(['st', 'mo', 'en']); if (d.isNotEmpty) out.add([_strip(rtl, [for (final f in d) _cell(f, rtl, size: 19, center: true)], 50)]);
    // الفلوس
    final mo = g('mo')?.v ?? '';
    final m = pick(['mr', 'tot', 'pc', 'chq']);
    if (m.isNotEmpty) {
      out.add([pw.Container(decoration: pw.BoxDecoration(color: cream, border: pw.Border.all(color: line, width: .75)), padding: pw.EdgeInsets.symmetric(vertical: _x(11)), child: _strip(rtl, [
        for (final f in m) () {
          var v = f.v, s = ''; final i = f.k == 'mr' ? v.indexOf(' – ') : f.k == 'chq' ? v.indexOf(' + ') : -1;
          if (i > 0) { s = f.k == 'chq' ? v.substring(i + 1).trim() : v.substring(i + 3).trim(); v = v.substring(0, i).trim(); }
          else if (f.k == 'tot' && v.isNotEmpty && mo.isNotEmpty) { s = _isAr(mo) ? 'عن $mo' : 'For $mo'; }
          if (f.k == 'mr' && RegExp(r'^(يوم|آخر يوم)').hasMatch(s)) s = 'الدفع $s';
          return _cell(f, rtl, size: 21, center: true, font: _b, color: navy, main: v, sub: s.isEmpty ? ' ' : s);
        }(),
      ], 74))]);
    }
    // أي صفوف تانية (تأمين، أرقام التواصل، صفوف مضافة بإيدك)
    final ex = [for (final f in F) if (!used.contains(f)) f];
    if (ex.isNotEmpty) out.add([for (var i = 0; i < ex.length; i += 3) pw.Padding(padding: pw.EdgeInsets.only(top: i == 0 ? 0 : _x(8)), child: _strip(rtl, [for (final f in ex.skip(i).take(3)) _cell(f, rtl, size: 15, center: true)], 40))]);
    // جدول الدفعات
    final pt = root.querySelector('table.ptb'); if (pt != null) out.add([pw.Align(alignment: rtl ? pw.Alignment.centerRight : pw.Alignment.centerLeft, child: _title(E('Payments Schedule'), A('جدول الدفعات'), rtl)), pw.SizedBox(height: _x(5)), _pays(pt)]);
    // البنود
    final tm = root.querySelector('table.tc2'); if (tm != null) out.add([pw.Align(alignment: rtl ? pw.Alignment.centerRight : pw.Alignment.centerLeft, child: _title(E('Contract Terms'), A('بنود العقد'), rtl)), pw.SizedBox(height: _x(5)), ..._terms(tm)]);
    final sg = root.querySelector('div.sg'); if (sg != null) out.add([_sigs(sg)]);
    // 🔧 رقم الصيانة آخر الورقة خالص
    if (mt.isNotEmpty) out.add([pw.Container(height: .75, color: line), pw.SizedBox(height: _x(6)), pw.Center(child: pw.Row(mainAxisSize: pw.MainAxisSize.min, children: _ord(rtl, [_lab(mt.first), pw.SizedBox(width: _x(10)), _mk(mt.first, _txt(phone(mt.first.v), size: 15, font: _m))])))]);
    return out;
  }

  static pw.PageTheme _theme() => pw.PageTheme(pageFormat: PdfPageFormat.a4, margin: const pw.EdgeInsets.fromLTRB(48, 40, 48, 38), buildBackground: (_) => pw.FullPage(ignoreMargins: true, child: pw.Padding(padding: const pw.EdgeInsets.all(18), child: pw.Container(
      decoration: pw.BoxDecoration(border: pw.Border.all(color: gold, width: 1.1)), padding: const pw.EdgeInsets.all(4), child: pw.Container(decoration: pw.BoxDecoration(border: pw.Border.all(color: line, width: .6)))))));

  static Future<Uint8List> build(String html) async {
    await _fonts();
    final doc = hp.parseFragment(html); final root = doc.querySelector('.fr') ?? doc.children.firstOrNull ?? dom.Element.tag('div');
    // العقد صفحة واحدة: بنصغّر كل المقاسات سنة سنة لحد ما يكفي
    for (final s in const [1.0, .95, .9, .85, .8, .75, .7]) {
      _s = s; _cur = <CtHit>[]; final t = pw.Document();
      t.addPage(pw.MultiPage(pageTheme: _theme(), build: (_) => [for (final (i, b) in _blocks(root).indexed) ...[if (i > 0) pw.SizedBox(height: _x(13)), ...b]]));
      if (t.document.pdfPageList.pages.length > 1) continue;
      final my = _cur = <CtHit>[]; final pdf = pw.Document();
      pdf.addPage(pw.Page(pageTheme: _theme(), build: (_) => pw.Column(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, crossAxisAlignment: pw.CrossAxisAlignment.stretch, children: [for (final b in _blocks(root)) pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.stretch, mainAxisSize: pw.MainAxisSize.min, children: b)])));
      final b = await pdf.save(); hits = _full(my); return b;
    }
    // بنود كتير جداً: أكتر من صفحة
    _s = .85; final my = _cur = <CtHit>[]; final pdf = pw.Document();
    pdf.addPage(pw.MultiPage(pageTheme: _theme(), build: (_) => [for (final (i, b) in _blocks(root).indexed) ...[if (i > 0) pw.SizedBox(height: _x(13)), ...b]]));
    final b = await pdf.save(); hits = _full(my); return b;
  }
}

/// صف من العقد: المفتاح، الاسم إنجليزي وعربي، القيمة
class _Fld { final String k, en, ar, v; const _Fld(this.k, this.en, this.ar, this.v); }
