/// عقد العميل — نفس disp/ctFill/upd في بنيان القديم: بنحدّث الخانات [data-f] جوه نص العقد المحفوظ (S.ct.html)
import 'dart:convert';
import 'dart:math' as math;
import 'js.dart';
import 'engine.dart';

class Ct {
  static const keys = ['ll', 'lid', 'tn', 'tid', 'nat', 'ph', 'sub', 'st', 'mo', 'en', 'due', 'rent', 'tot', 'chq', 'cx', 'lph', 'mph'];
  static const lb = {'lph': 'رقمك (بيتكتب في العقد)', 'mph': 'رقم الصيانة', 'll': 'اسم المؤجر', 'lid': 'رقم هوية المؤجر', 'tn': 'اسم المستأجر', 'tid': 'رقم هوية المستأجر', 'nat': 'جنسية المستأجر', 'ph': 'موبايل المستأجر (واتساب)', 'sub': 'موضوع الإيجار (الاستديو والعنوان)', 'st': 'بداية العقد', 'en': 'نهاية العقد', 'due': 'يوم دفع الإيجار من كل شهر', 'rent': 'الإيجار الشهري (درهم)', 'mo': 'مدة العقد (شهور)', 'chq': 'الشيكات (زي ما هتتكتب في العقد)', 'cx': 'غرامة الإلغاء المبكر', 'tot': 'إجمالي الإيجار'};

  static Map<String, dynamic> ct(Obj S) { final c = S['ct']; if (c is Map<String, dynamic>) return c; final m = <String, dynamic>{}; S['ct'] = m; return m; }
  static Map<String, dynamic> F(Obj S) { final c = ct(S); final f = c['f']; if (f is Map<String, dynamic>) return f; final m = <String, dynamic>{'ll': '', 'lid': '', 'nat': '', 'tn': '', 'tid': '', 'ph': '', 'sub': '', 'st': '', 'en': '', 'due': '', 'rent': '', 'mo': '', 'chq': '', 'cx': ''}; c['f'] = m; return m; }

  static String dm(String v) { final p = v.split('-'); return p.length == 3 ? '${p[2]}/${p[1]}/${p[0]}' : v; }
  static String nf(dynamic v) { final x = double.tryParse('$v') ?? 0; if (x == 0) return v == null ? '' : '$v'; final r = x == x.roundToDouble() ? x.toInt().toString() : x.toString(); final p = r.split('.'); return p[0].replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',') + (p.length > 1 ? '.${p[1]}' : ''); }

  static String disp(Obj S, String k, Map f) {
    final en = ct(S)['lang'] == 'en'; final v0 = f[k]; final v = v0 == null ? '' : '$v0';
    if (k == 'st' || k == 'en') return dm(v);
    if (k == 'due') return v.isEmpty || v == '0' ? '' : ((double.tryParse(v) ?? 0) >= 31 ? (en ? 'Last day of every month' : 'آخر يوم من كل شهر') : (en ? 'Day $v of every month' : 'يوم $v من كل شهر'));
    if (k == 'rent' || k == 'tot') return v.isEmpty || v == '0' ? '' : '${nf(v)}${en ? ' AED' : ' درهم'}';
    final pm = RegExp(r'^pay_(\d+)_([adm])$').firstMatch(k);
    if (pm != null) {
      final ps = lst(f['pays']); final i = int.parse(pm[1]!); final P = i < ps.length ? (obj(ps[i]) ?? {}) : <String, dynamic>{}; final w = pm[2];
      if (w == 'a') return truthy(P['a']) ? '${nf(P['a'])}${en ? ' AED' : ' درهم'}' : '';
      if (w == 'd') return truthy(P['d']) ? str(P['d']).replaceAll('-', '/') : '';
      const MM = {'تحويل': 'Transfer', 'شيك': 'Cheque', 'كاش': 'Cash', 'نقدي': 'Cash'};
      return en ? (MM[str(P['m'])] ?? str(P['m'])) : str(P['m']);
    }
    if ((k == 'lph' || k == 'mph') && v.isNotEmpty) return v.trim();
    if (k == 'mr') { final dd = n0(f['due']); if (!truthy(f['rent'])) return ''; return en ? '${nf(f['rent'])} AED${dd != 0 ? ' – ${dd >= 31 ? 'Last Day Of Every Month' : 'Day ${dd.round()} Of Every Month'}' : ''}' : '${nf(f['rent'])} درهم${dd != 0 ? ' – ${dd >= 31 ? 'آخر يوم من كل شهر' : 'يوم ${dd.round()} من كل شهر'}' : ''}'; }
    if (k == 'dep2' && !truthy(f['dep'])) return '';
    if (k == 'dep2') return en ? '${f['depT'] == 'cash' ? 'Cash' : 'Cheque'}${truthy(f['dep']) ? ' of AED ${nf(f['dep'])}' : ''}' : '${f['depT'] == 'cash' ? 'كاش' : 'شيك'}${truthy(f['dep']) ? ' بقيمة ${nf(f['dep'])} درهم' : ''}';
    if (k == 'chq' && n0(f['cq']) > 0) return chqTxt(f, en);
    if (k == 'pc') { final n = lst(f['pays']).length; return n == 0 ? '' : (en ? (n == 1 ? '1 Payment' : '$n Payments') : (n == 1 ? 'دفعة واحدة' : n == 2 ? 'دفعتين' : n >= 11 ? '$n دفعة' : '$n دفعات')); }
    if (k == 'mo') { final m = double.tryParse(v) ?? 0; return v.isEmpty ? '' : (en ? (m == 1 ? '1 Month' : '$v Months') : (m == 1 ? 'شهر واحد' : m == 2 ? 'شهرين' : m >= 11 ? '$v شهر' : '$v أشهر')); }
    return v;
  }

  static String esc(String s) => s.replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;').replaceAll('"', '&quot;');

  /// نفس upd(): كل span فيه data-f بياخد القيمة الجديدة
  static String refresh(Obj S, String html) {
    final f = F(S);
    return html.replaceAllMapped(RegExp(r'(<span[^>]*\bdata-f="([^"]+)"[^>]*>)(.*?)(</span>)', dotAll: true), (m) => '${m[1]}${esc(disp(S, m[2]!, f))}${m[4]}');
  }

  /// نهاية العقد (endOf في موديول العقد): بداية + شهور − يوم
  static String endOf(String st, dynamic mo) { final m = (double.tryParse('$mo') ?? 0).round(); if (st.isEmpty || m == 0) return ''; return iso(pd(addMon(st, m)).subtract(const Duration(days: 1))); }

  /// نفس ctFill: تعبئة من عقد مستأجر قائم
  static void fill(Obj S, Obj u, Obj L) {
    final f = F(S);
    f['tn'] = str(L['tenant']); f['ph'] = str(L['phone']); if (truthy(L['tid'])) f['tid'] = L['tid']; if (truthy(L['nat'])) f['nat'] = L['nat'];
    f['sub'] = 'إيجار استديو مفروش — ${str(u['name'])}'; f['st'] = str(L['start']); f['en'] = truthy(L['end']) ? str(L['end']) : endOf(str(L['start']), L['cmo']);
    f['due'] = L['day'] ?? ''; f['rent'] = L['rent'] ?? ''; f['mo'] = L['cmo'] ?? ''; f['cx'] = L['rent'] ?? '';
    final nc = lst(L['chq']).isNotEmpty ? lst(L['chq']).length : (n0(L['cmo'])).ceil();
    f['chq'] = '$nc شيكات شامل شيك تأمين بقيمة شهر';
    if (truthy(L['rent']) && truthy(L['cmo'])) f['tot'] = (n0(L['rent']) * n0(L['cmo'])).round();
    final ch = ct(S); if (str(ch['html']).isNotEmpty) ch['html'] = refresh(S, str(ch['html']));
  }

  static bool hasPaper(Obj S) => str(ct(S)['html']).contains('data-f=');
  static List<Map<String, dynamic>> leases(Obj S, Engine e) => [for (final u in e.SU()) for (final L in objs(u['leases'])) {'u': u, 'L': L}];

  /* ═════════ نفس عقد العميل في القديم بالظبط: مفروش / فاضي، 3 أشكال للفاضي، التوقيعات، المراجعة ═════════ */
  /// طريقة الإيجار: m = شهري، p = دفعات (افتراضي: المفروش وTenant Contract شهري، الفاضي دفعات)
  static String rm(Obj S) { final v = str(F(S)['rm']); if (v == 'm' || v == 'p') return v; return 'm'; }
  /// نص الشيكات من العدد اللي انت حددته (+ شيك تأمين لو مختاره)
  static String chqTxt(Map f, bool en) {
    final n = n0(f['cq']).round(); final d = truthy(f['cqd']);
    final v = truthy(f['dep']) ? '' : str(f['cqa']).trim(); // 💰 مبلغ شيك التأمين = الإيجار الشهري (أسامه 29/12/2026)؛ عقد الفاضي ليه صف «التأمين» لوحده
    if (en) return '${n == 1 ? '1 Cheque' : '$n Cheques'}${d ? ' + 1 Security Deposit Cheque${v.isEmpty ? '' : ' of AED ${nf(v)}'}' : ''}';
    return '${n == 1 ? 'شيك واحد' : n == 2 ? 'شيكين' : n >= 11 ? '$n شيك' : '$n شيكات'}${d ? ' + شيك تأمين${v.isEmpty ? '' : ' بقيمة ${nf(v)} درهم'}' : ''}';
  }
  static String tpl(Obj S) => ct(S)['tpl'] == 'b' ? 'b' : 'a';
  /// العقد اللي لسه بيتعمل: مبلغ شيك التأمين = الإيجار. اللي بدأ من زمان أو اتوقّع أو اتسجّل بيفضل زي ما اتكتب
  static void depDef(Obj S, String today) {
    final c = ct(S), f = F(S); final st = str(f['st']);
    if (truthy(c['tsig']) || c['reg'] != null || truthy(c['cxl']) || (st.isNotEmpty && st.compareTo(today) < 0)) return;
    // 👤 اسم المؤجر ثلاثي في العقد الجديد
    if (tri(f['ll']) != str(f['ll']).trim()) { f['ll'] = tri(f['ll']); final a = obj(obj(c['alt'])?['ll']); if (a != null) { for (final k in ['ar', 'en']) { a[k] = tri(a[k]); } } c['html'] = ''; }
    if (truthy(f['cqd']) && truthy(f['rent']) && str(f['cqa']).isEmpty) f['cqa'] = f['rent'];
  }
  /// اسم ثلاثي: الأول + اسم الأب + العيلة (عبدالحكيم احمد عبدالحكيم احمد الرفاعى ← عبدالحكيم احمد الرفاعى)
  static String tri(dynamic name) {
    final w = <String>[];
    for (final x in str(name).trim().split(RegExp(r'\s+'))) {
      if (w.isNotEmpty && RegExp(r'^(عبد|ابو|أبو|abu|abdul|abdel|abd|al|el|bin|ibn|بن)$', caseSensitive: false).hasMatch(w.last)) { w.last = '${w.last} $x'; } else if (x.isNotEmpty) { w.add(x); }
    }
    return w.length <= 3 ? w.join(' ') : '${w[0]} ${w[1]} ${w.last}';
  }
  static String lay(Obj S) => 'tc'; // العقد الفاضي دايماً صفحة واحدة
  static bool en(Obj S) => ct(S)['lang'] == 'en';
  static String sp(Obj S, String k, Map f) => '<span class="fv" data-f="$k">${esc(disp(S, k, f))}</span>';

  /// لغة العقد: ar = عربي بس، en = English بس، bi = الاتنين جنب بعض
  static String cl(Obj S) { final v = str(ct(S)['cl']); return v == 'ar' || v == 'en' ? v : 'bi'; }
  static const _faEn = ['Family Housing Only', 'The contract includes water, electricity, and maintenance.', 'If the contract is canceled before the end of its term by the tenant, one month will be deducted from it.', 'The tenant must notify the landlord in the event of non-renewal one month before the end of the contract.', 'The security deposit will be refunded if the property is returned in good condition.', 'Any damage or insufficient cleaning will be deducted from the security deposit or paid in cash upon check-out.', 'The tenant must vacate the apartment on the lease end date. A late checkout fee of AED 300 per day will apply for any delay.'];
  static const _faAr = ['السكن عائلي فقط.', 'العقد شامل المياه والكهرباء والصيانة.', 'في حالة إلغاء العقد قبل انتهاء مدته من قبل المستأجر يتم خصم إيجار شهر عليه.', 'يجب على المستأجر إخطار المؤجر في حالة عدم التجديد قبل نهاية العقد بشهر.', 'يسترد المستأجر شيك التأمين في حالة تسليم السكن في حالة جيدة.', 'في حالة وجود أي تلفيات في الفرش أو الأجهزة أو ترك المكان بدون تنظيف تام كما تم تسليمه للعميل، تقدّر التلفيات ويخصم من شيك التأمين أو يدفع كاش في وقت الخروج من المكان.', 'في حالة إخلاء الشقة يتعهد المستأجر بالإخلاء في نفس يوم تاريخ الانتهاء، وفي حالة تأخر الإخلاء عن الموعد المحدد يتحمل المستأجر 300 درهم عن كل يوم غرامة تأخير.'];

  /// ورقة العقد (صفحة واحدة) بلغة العقد المختارة — rows: [English, key, عربي]؛ key = '@dates' لصف التواريخ
  static String _doc(Obj S, Map f, {required String tEn, required String tAr, required List<List<String>> rows, required List<String> termsEn, required List<String> termsAr, required String cls}) {
    rows = [...rows];
    final L = cl(S), mode = _mode(S, f);
    // ✏️ تعديلاتك على العقد (لكل نوع عقد لوحده): العنوان، صفوف مخفية/مضافة، البنود
    final E = ed(S); final hide = {for (final h in lst(E['hide'])) str(h)};
    if (str(E['tEn']).isNotEmpty) tEn = str(E['tEn']); if (str(E['tAr']).isNotEmpty) tAr = str(E['tAr']);
    if (E['terms'] is List) { final T = [for (final t in lst(E['terms'])) obj(t) ?? {}]; termsEn = [for (final t in T) str(t['en'])]; termsAr = [for (final t in T) str(t['ar'])]; }
    final cr = [for (final x in lst(E['rows'])) obj(x) ?? {}];
    // ✍️ اللي كتبته بإيدك على ورقة العقد: أسامي الصفوف (lb) والقيم (ov)
    final lbo = obj(E['lb']) ?? const {}, ov = obj(E['ov']) ?? const {};
    rows = [for (final r in rows) if (!hide.contains(r[1])) (obj(lbo[r[1]]) == null ? r : [str(obj(lbo[r[1]])!['en']).isEmpty ? r[0] : str(obj(lbo[r[1]])!['en']), r[1], str(obj(lbo[r[1]])!['ar']).isEmpty ? r[2] : str(obj(lbo[r[1]])!['ar'])]), for (var i = 0; i < cr.length; i++) [str(cr[i]['en']), '@c$i', str(cr[i]['ar'])]];
    String vs(String k) => str(ov[k]).isNotEmpty ? esc(str(ov[k])) : sp(S, k, f);
    String val(String k) => k.startsWith('@c') ? esc(str(cr[int.parse(k.substring(2))]['v'])) : vs(k);
    final pay = rm(S) == 'p';
    final b = StringBuffer('<div class="fr t2c $cls${L == 'bi' ? '' : ' $L'}" data-m="$mode">');
    if (L == 'bi') {
      b.write('<h1>$tEn<small>$tAr</small></h1><table>');
      for (final r in rows) {
        if (r[1] == '@dates') { b.write('<tr><td class="en" rowspan="2">${r[0]}</td><td class="en" style="width:13%">Start</td><td style="width:24%" data-k="st">${vs('st')}</td><td style="width:14%">بداية العقد</td><td class="ar" rowspan="2">${r[2]}</td></tr><tr><td class="en">End</td><td data-k="en">${vs('en')}</td><td>نهاية العقد</td></tr>'); continue; }
        b.write('<tr><td class="en">${esc(r[0])}</td><td colspan="3" data-k="${r[1]}">${val(r[1])}</td><td class="ar">${esc(r[2])}</td></tr>');
      }
      b.write('</table>${pay ? _ptbBi(S, f) : ''}<h2>Contract Terms &nbsp; بنود العقد</h2><table class="tc2">');
      for (var i = 0; i < termsEn.length; i++) { b.write('<tr><td class="te">${i + 1}. ${esc(termsEn[i])}</td><td class="ta">${i + 1}. ${esc(termsAr[i])}</td></tr>'); }
      b.write('</table>$_sg</div>');
      return b.toString();
    }
    final e = L == 'en';
    b.write('<h1>${e ? tEn : tAr}</h1><table class="kv">');
    for (final r in rows) {
      if (r[1] == '@dates') { b.write('<tr><td class="k" rowspan="2">${e ? r[0] : r[2]}</td><td class="k2">${e ? 'Start Date' : 'بداية العقد'}</td><td data-k="st">${vs('st')}</td></tr><tr><td class="k2">${e ? 'End Date' : 'نهاية العقد'}</td><td data-k="en">${vs('en')}</td></tr>'); continue; }
      b.write('<tr><td class="k">${esc(e ? r[0] : r[2])}</td><td colspan="2" data-k="${r[1]}">${val(r[1])}</td></tr>');
    }
    b.write('</table>');
    if (pay) b.write('<h2>${e ? 'Payments Schedule' : 'جدول الدفعات'}</h2><table class="ptb">${_ptb(S, f, e ? const {'pn': 'Payment No.', 'pa': 'Amount', 'pd': 'Due Date', 'pm': 'Payment Method'} : const {'pn': 'رقم الدفعة', 'pa': 'المبلغ', 'pd': 'تاريخ الاستحقاق', 'pm': 'طريقة الدفع'})}</table>');
    final tl = e ? termsEn : termsAr;
    b.write('<h2>${e ? 'Contract Terms' : 'بنود العقد'}</h2><table class="tc2">');
    for (var i = 0; i < tl.length; i++) { b.write('<tr><td class="${e ? 'te' : 'ta'}">${i + 1}. ${esc(tl[i])}</td></tr>'); }
    b.write('</table><div class="sg">${e ? '<div>Witness</div><div>Witness</div><div>Tenant Signature</div><div>Landlord Signature</div>' : '<div>الشاهد</div><div>الشاهد</div><div>توقيع المستأجر</div><div>توقيع المؤجر</div>'}</div></div>');
    return b.toString();
  }

  /// ✏️ تعديلاتك على العقد — كل نوع عقد (مفروش/فاضي) ليه تعديلاته
  static Map<String, dynamic> ed(Obj S) { final c = ct(S); final k = 'ed_${tpl(S)}'; if (c[k] is! Map<String, dynamic>) c[k] = <String, dynamic>{}; return c[k] as Map<String, dynamic>; }
  /// بعد أي تعديل: العقد يتعمل من جديد
  static void edTouch(Obj S) { final E = ed(S); E['n'] = n0(E['n']).round() + 1; ct(S)['html'] = ''; }
  /// البنود الحالية (تعديلاتك أو الأصلية)
  static List<Map<String, dynamic>> terms(Obj S) {
    final E = ed(S);
    if (E['terms'] is List) return [for (final t in lst(E['terms'])) Map<String, dynamic>.from(obj(t) ?? {})];
    return defTerms(S);
  }
  static List<Map<String, dynamic>> defTerms(Obj S) {
    final en = tpl(S) == 'b' ? _tcEn : _faEn;
    final ar = tpl(S) == 'b' ? [..._ta, ..._tb].map((x) => x.replaceAll(RegExp(r'\s*\.$'), '')).toList() : _faAr;
    return [for (var i = 0; i < en.length; i++) {'en': en[i], 'ar': i < ar.length ? ar[i] : ''}];
  }
  /// صفوف الجدول الأساسية (عشان تخفي/تظهر)
  static List<List<String>> baseRows(Obj S) {
    final f = F(S);
    return tpl(S) == 'b'
        ? [['Landlord', 'll', 'المؤجر'], ['Landlord ID', 'lid', 'رقم هوية المؤجر'], ['Tenant Name', 'tn', 'اسم المستأجر'], ['Tenant ID', 'tid', 'رقم هوية المستأجر'], ['Nationality', 'nat', 'الجنسية'], ['Mobile', 'ph', 'رقم الموبايل'], ['Tenancy Subject', 'sub', 'موضوع الإيجار'], ['Contract Period', 'mo', 'مدة العقد'], ['Tenancy Dates', '@dates', 'تاريخ الإيجار'], ..._money(S), ['Cheques', 'chq', 'عدد الشيكات'], if (truthy(f['dep'])) ['Security Deposit', 'dep2', 'التأمين'], ..._phones(S)]
        : [['Landlord Name', 'll', 'اسم المؤجر'], ['Landlord ID', 'lid', 'رقم هوية المؤجر'], ['Tenant Name', 'tn', 'اسم المستأجر'], ['Tenant ID', 'tid', 'رقم هوية المستأجر'], ["Tenant's Nationality", 'nat', 'جنسية المستأجر'], ['Tenant Mobile No.', 'ph', 'رقم موبايل المستأجر'], ['Tenancy Subject', 'sub', 'موضوع الإيجار'], ['Contract Period', 'mo', 'مدة العقد'], ['Tenancy Dates', '@dates', 'تاريخ الإيجار'], ..._money(S), ['Cheques', 'chq', 'عدد الشيكات'], ..._phones(S)];
  }
  /// 📞 رقمك ورقم الصيانة: بيتكتبوا مرة واحدة ويتحطوا في أي عقد جديد (العقود القديمة المحفوظة ماتتغيرش)
  static void phDef(Obj S, {String mine = ''}) {
    final c = ct(S), f = F(S), d = obj(S['ctph']) ?? {};
    if (truthy(c['tsig']) || c['reg'] != null || missing(S).isEmpty) return;
    if (!f.containsKey('lph')) f['lph'] = str(d['lph']).isNotEmpty ? str(d['lph']) : mine;
    if (!f.containsKey('mph')) f['mph'] = str(d['mph']);
  }
  static void phSave(Obj S, String k, String v) { final d = (S['ctph'] is Map<String, dynamic>) ? S['ctph'] as Map<String, dynamic> : (S['ctph'] = <String, dynamic>{}); d[k] = v; }
  static List<List<String>> _phones(Obj S) { final f = F(S); return [if (truthy(f['lph'])) const ['Contact No.', 'lph', 'رقم التواصل'], if (truthy(f['mph'])) const ['Maintenance No.', 'mph', 'رقم الصيانة']]; }
  static String _mode(Obj S, Map f) => '${rm(S)}|${tpl(S)}|${cl(S)}|${en(S)}|${lst(f['pays']).length}|${truthy(f['dep'])}|e${n0(ed(S)['n']).round()}${truthy(f['lph']) ? '|c' : ''}${truthy(f['mph']) ? '|t' : ''}';
  static List<List<String>> _money(Obj S) => rm(S) == 'p'
      ? const [['Total Rent', 'tot', 'إجمالي الإيجار'], ['Payments', 'pc', 'الدفعات']]
      : const [['Total Rent', 'tot', 'إجمالي الإيجار'], ['Monthly Rent', 'mr', 'الإيجار الشهري']];

  /// 🛋️ عقد مفروش
  static String paperA(Obj S, Map f) => _doc(S, f, tEn: 'Tenancy Contract', tAr: 'عقد إيجار', cls: 'fa', termsEn: _faEn, termsAr: _faAr, rows: baseRows(S));


  static const _sg = '<div class="sg"><div>Witness<small>الشاهد</small></div><div>Witness<small>الشاهد</small></div><div>Tenant Signature<small>توقيع المستأجر</small></div><div>Landlord Signature<small>توقيع المؤجر</small></div></div>';
  static const _ta = ['السكن عائلي فقط', 'العقد شامل المياة والكهرباء والصيانة', 'في حالة إلغاء العقد قبل انتهاء مدته من قبل المستأجر يتم خصم شهر عليه .', 'يجب علي المستأجر اخطار المؤجر في حالة عدم التجديد قبل نهاية العقد بشهر'];
  static const _tb = ['يسترد المستأجر شيك التأمين في حالة تسليم السكن في حالة جيده', 'في حالة وجود أي تلفيات في الشقة كما تم تسليمها للعميل، تقدر التلفيات ويخصم من شيك التأمين أو يدفع كاش في وقت الخروج من المكان .', 'في حالة إخلاء الشقة يتعهد المستأجر بالإخلاء في نفس يوم تاريخ الانتهاء وفي حالة تأخر الإخلاء عن الموعد المحدد يتحمل المستأجر 300 درهم عن كل يوم غرامة تأخير .'];
  static const _tcEn = ['Family accommodation only.', 'Rent includes water, electricity, and maintenance.', "In case of early termination by the tenant, a penalty equal to one month's rent will be applied.", 'The tenant must notify the landlord at least one month before the contract expiry if not renewing.', 'The security deposit cheque will be returned if the property is handed over in good condition.', 'Any damages will be assessed and deducted from the security deposit or paid in cash upon vacating.', 'The tenant must vacate on the expiry date; a penalty of AED 300 per day applies for any delay.'];
  static String _ptb(Obj S, Map f, Map<String, String> L) {
    final P = lst(f['pays']); var h = '<tr><td>${L['pn']}</td><td>${L['pa']}</td><td>${L['pd']}</td><td>${L['pm']}</td></tr>';
    for (var i = 0; i < (P.isEmpty ? 1 : P.length); i++) { h += '<tr><td>${i + 1}</td><td>${sp(S, 'pay_${i}_a', f)}</td><td>${sp(S, 'pay_${i}_d', f)}</td><td>${sp(S, 'pay_${i}_m', f)}</td></tr>'; }
    return h;
  }
  static String _ptbBi(Obj S, Map f) => '<h2>Payments Schedule &nbsp; جدول الدفعات</h2><table class="ptb">${_ptb(S, f, const {'pn': 'Payment No. / رقم الدفعة', 'pa': 'Amount / المبلغ', 'pd': 'Due Date / تاريخ الاستحقاق', 'pm': 'Payment Method / طريقة الدفع'})}</table>';
  /// 🏠 عقد فاضي — صفحة واحدة (Tenant Contract) بلغة العقد المختارة
  static String paperB(Obj S, Map f) {
    final d = defTerms(S);
    return _doc(S, f, tEn: 'Tenant Contract', tAr: 'عقد إيجار', cls: 'fb', termsEn: [for (final t in d) str(t['en'])], termsAr: [for (final t in d) str(t['ar'])], rows: baseRows(S));
  }


  /// الورقة الحالية: المحفوظة (بتعديلاتك من القديم) لو تنفع للشكل ده، وإلا بتتعمل من النموذج
  static String paper(Obj S) {
    final c = ct(S); var h = str(c['html']); final f = F(S);
    final mode = _mode(S, f);
    if (!h.contains('data-m="$mode"')) { h = tpl(S) == 'b' ? paperB(S, f) : paperA(S, f); c['html'] = h; }
    return refresh(S, h);
  }

  /// التبديل بين المفروش والفاضي — كل واحد بيحتفظ بورقته وبياناته ولغته (ctTpl)
  static void switchTpl(Obj S, String t) {
    final c = ct(S); final o = tpl(S); if (t == o) return;
    c['h_$o'] = str(c['html']); c['tpl'] = t; c['html'] = str(c['h_$t']);
    c['f_$o'] = jsonCopy(F(S)); if (c['f_$t'] is Map) c['f'] = jsonCopy(c['f_$t']);
    c['lang_$o'] = c['lang'] ?? 'ar'; if (c['lang_$t'] != null) c['lang'] = c['lang_$t'];
    if (t == 'b') { final f = F(S); if (lst(f['pays']).isEmpty) autoPays(S); if (!truthy(f['dep']) && truthy(f['rent'])) f['dep'] = f['rent']; if (!truthy(f['tot']) && truthy(f['rent']) && truthy(f['mo'])) f['tot'] = (n0(f['rent']) * n0(f['mo'])).round(); }
  }
  static dynamic jsonCopy(dynamic v) => v is Map ? {for (final e in v.entries) '${e.key}': jsonCopy(e.value)} : v is List ? [for (final x in v) jsonCopy(x)] : v;

  /// إضافة شهور من غير ما يفيض لشهر بعده (31 أكتوبر + 4 شهور = 28 فبراير مش 3 مارس)
  static String addMon(String st, int m) { final d = pd(st); final last = DateTime(d.year, d.month + m + 1, 0).day; return iso(DateTime(d.year, d.month + m, math.min(d.day, last))); }
  /// عدد شهور العقد من البداية للنهاية (31/10/2026 ← 30/10/2027 = 12)
  static int spanMonths(String st, String en) {
    if (st.isEmpty || en.isEmpty) return 0; final a = pd(st), b = pd(en).add(const Duration(days: 1));
    var m = (b.year - a.year) * 12 + (b.month - a.month); if (b.day < a.day && DateTime(b.year, b.month + 1, 0).day != b.day) m--; return math.max(1, m);
  }
  /// 🧮 وزّع الإجمالي على عدد الدفعات بالتساوي، والتواريخ على مدة العقد من البداية للنهاية
  static void autoPays(Obj S) {
    final f = F(S); final n = (n0(f['pn']) > 0 ? n0(f['pn']) : (lst(f['pays']).isNotEmpty ? lst(f['pays']).length : 3)).round().clamp(1, 24);
    final st = str(f['st']), sp = spanMonths(st, str(f['en']));
    final mo = sp > 0 ? sp : (n0(f['mo']) > 0 ? n0(f['mo']).round() : 12);
    final T = n0(f['tot']) > 0 ? n0(f['tot']) : n0(f['rent']) * mo;
    final each = (T / n / 100).round() * 100.0; // مقرّب لأقرب 100، والفرق على آخر دفعة
    final old = lst(f['pays']);
    f['pn'] = n;
    f['pays'] = [for (var i = 0; i < n; i++) {
      'a': (i < n - 1 ? each : T - each * (n - 1)).round(),
      'd': st.isEmpty ? '' : addMon(st, (i * mo / n).round()),
      'm': i < old.length && str(obj(old[i])?['m']).isNotEmpty ? str(obj(old[i])?['m']) : (i == 0 ? 'تحويل' : 'شيك'),
    }];
  }

  static const _need = [['tn', 'اسم المستأجر'], ['tid', 'رقم هوية المستأجر'], ['ph', 'موبايل المستأجر'], ['sub', 'موضوع الإيجار'], ['st', 'من تاريخ'], ['en', 'إلى تاريخ'], ['rent', 'قيمة الإيجار'], ['mo', 'عدد الأشهر'], ['ll', 'اسم المؤجر']];
  /// ⚠️ ناقص في العقد
  static List<String> missing(Obj S) {
    final f = F(S); bool emp(String k) => str(f[k]).trim().isEmpty;
    final base = [for (final x in _need) if (!['rent'].contains(x[0]) && emp(x[0])) x[1]];
    if (rm(S) == 'm') return [...base, if (emp('rent')) 'الإيجار الشهري'];
    return [...base, if (emp('tot')) 'إجمالي الإيجار', if (!lst(f['pays']).any((p) => n0(obj(p)?['a']) > 0)) 'جدول الدفعات'];
  }

  static bool _luhn(String s) { final d = s.replaceAll(RegExp(r'\D'), ''); if (d.length < 8) return true; var t = 0; for (var i = 0; i < d.length; i++) { var x = int.parse(d[d.length - 1 - i]); if (i % 2 == 1) { x *= 2; if (x > 9) x -= 9; } t += x; } return t % 10 == 0; }
  /// 🔎 راجع في العقد (ctIssues)
  static List<String> issues(Obj S) {
    final f = F(S); final o = <String>[]; final e = en(S);
    try { if (truthy(f['st']) && truthy(f['mo']) && truthy(f['en'])) { final w = endOf(str(f['st']), f['mo']); if (w != str(f['en'])) o.add('تاريخ النهاية ${f['en']} مش مظبوط مع ${n0(f['mo']).round()} شهر من ${f['st']} — المفروض $w'); } } catch (_) {}
    try { if (truthy(f['st']) && truthy(f['due'])) { final sd = pd(f['st']).day, want = sd == 1 ? 31 : sd - 1; if (n0(f['due']).round() != want) o.add('يوم الدفع ${f['due']} — المفروض يوم ${want == 31 ? 'آخر الشهر' : want} (قبل يوم البداية بيوم)'); } } catch (_) {}
    for (final q in [['tid', 'رقم هوية المستأجر'], ['lid', 'رقم هوية المؤجر']]) { final v = str(f[q[0]]); final dg = v.replaceAll(RegExp(r'\D'), ''); if (dg.startsWith('784') && (dg.length != 15 || !_luhn(dg))) o.add('${q[1]} $v فيه رقم غلط (رقم هوية الإمارات 15 رقم وآخر رقم للتأكيد مش راكب)'); }
    for (final q in [['tn', 'اسم المستأجر'], ['ll', 'اسم المؤجر']]) { final v = str(f[q[0]]).trim(); if (v.isEmpty) continue;
      if (e && RegExp('[؀-ۿ]').hasMatch(v)) o.add('${q[1]} بالعربي والعقد إنجليزي');
      if (!e && q[0] == 'tn' && RegExp(r"^[A-Za-z\s.'-]+$").hasMatch(v)) o.add('${q[1]} بالإنجليزي والعقد عربي'); }
    final ph = str(f['ph']).replaceAll(RegExp(r'\D'), '');
    if (ph.startsWith('971') && ph.length != 12) o.add('موبايل المستأجر ${f['ph']} ناقص أو زيادة (رقم الإمارات 12 رقم مع 971)');
    if (ph.isNotEmpty && ph.length < 8) o.add('موبايل المستأجر قصير');
    return o;
  }

  static String dmy([DateTime? d]) { d ??= DateTime.now(); return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}'; }
  /// التوقيعات المحفوظة للمؤجر (S.sigs)
  static List<Obj> sigs(Obj S) { if (S['sigs'] is! List) S['sigs'] = <dynamic>[]; return objs(S['sigs']); }
  static String? landlordSig(Obj S) { final id = str(ct(S)['sig']); if (id.isEmpty) return null; return str(sigs(S).where((x) => x['id'] == id).firstOrNull?['img']).isEmpty ? null : str(sigs(S).where((x) => x['id'] == id).firstOrNull?['img']); }

  /// الورقة النهائية للـ PDF: تاريخ العقد تحت العنوان + التوقيعات في خاناتها
  static String finalHtml(Obj S, {bool withSig = true}) {
    var h = paper(S); final c = ct(S);
    if (!truthy(c['d'])) c['d'] = dmy();
    h = h.replaceAll(RegExp(r'<div class="ctdate">.*?</div>'), ''); // تاريخ العقد اتشال من الورقة (أسامه: «امسح دي»)
    h = h.replaceAll(RegExp(r'<img class="ct[tw]?sig\d?"[^>]*>'), '');
    if (!withSig) return h;
    final W = obj(c['wsig']) ?? {}; final imgs = [str(W['1']), str(W['2']), str(c['tsig']), landlordSig(S) ?? ''];
    final m = RegExp(r'(<div class="sg"[^>]*>)(.*?)</div></div>', dotAll: true).firstMatch(h); if (m == null) return h;
    var i = 0;
    final inner = m[2]!.replaceAllMapped(RegExp(r'<div(\s[^>]*)?>'), (x) { final src = i < 4 ? imgs[i] : ''; i++; return src.isEmpty ? x[0]! : '${x[0]}<img class="ctsig" src="$src">'; });
    return h.replaceRange(m.start, m.end, '${m[1]}$inner</div></div>');
  }

  /* ───── 🏠 العقد ⇄ المستأجر ───── */
  static String nz(String t) => t.toLowerCase().replaceAll(RegExp('[أإآ]'), 'ا').replaceAll('ة', 'ه').replaceAll('ى', 'ي').replaceAll(RegExp(r'\s+'), ' ').trim();

  /// العقد ده متسجّل مستأجر؟ يا بالربط (reg) يا بنفس الاسم وفترة متداخلة (العقود اللي اتسجلت قبل الربط)
  static Map<String, Obj>? regOf(Obj S, Map c) {
    final r = obj(c['reg']), f = obj(c['f']) ?? {}; final tn = nz(str(f['tn'])), st = str(f['st']), en = str(f['en']);
    Map<String, Obj>? m;
    for (final u in objs(S['units'])) for (final L in objs(u['leases'])) {
      if (r != null && str(r['l']).isNotEmpty && str(L['id']) == str(r['l'])) return {'u': u, 'L': L};
      if (tn.isEmpty || st.isEmpty || nz(str(L['tenant'])) != tn) continue;
      final ls = str(L['start']), le = str(L['end']);
      if ((en.isEmpty ? ls == st : ls.compareTo(en) <= 0) && (le.isEmpty || st.compareTo(le) < 0)) m ??= {'u': u, 'L': L};
    }
    return m;
  }

  /// الاستديو المقصود في العقد: كل كلمات اسمه موجودة في موضوع الإيجار بأي ترتيب، وإلا بالاسم المحفوظ
  static Obj? unitOf(Obj S, Map c) {
    List<String> w(dynamic v) => nz(digits(str(v)).replaceAll(RegExp(r'\([^)]*\)'), ' ').replaceAll(RegExp(r'[^\w\sء-ي]', unicode: true), ' ')).split(' ').where((x) => x.isNotEmpty).toList();
    final us = objs(S['units']);
    final sb = w(obj(c['f'])?['sub']); Obj? best; var n = 1;
    for (final u in us) { final a = w(u['name']), left = [...sb]; if (a.length > n && a.every(left.remove)) { best = u; n = a.length; } }
    return best ?? us.where((u) => str(c['subU']).isNotEmpty && u['name'] == c['subU']).firstOrNull; // subU ممكن يبقى قديم، فالمكتوب في العقد الأول
  }

  /// العقد ماكملش والاستديو اتأجر لحد تاني في نفس الفترة
  static Obj? takenBy(Obj S, Map c) {
    final f = obj(c['f']) ?? {}; final st = str(f['st']), en = str(f['en']); final u = unitOf(S, c); if (u == null || st.isEmpty || en.isEmpty) return null;
    return objs(u['leases']).where((L) => nz(str(L['tenant'])) != nz(str(f['tn'])) && str(L['start']).compareTo(st) >= 0 && str(L['start']).compareTo(en) <= 0).firstOrNull;
  }

  static bool leaseDone(Obj L) => truthy(L['exit']) || !Engine.lend(L).isAfter(today());
  /// 🗄 العقد المحفوظ ده خلص؟ (المستأجر عقده انتهى أو خرج، أو العقد ملغي، أو الاستديو اتأجر لغيره، أو مدته عدّت) — بيتحسب لوحده كل مرة
  static bool done(Obj S, Map e, {bool hakim = false}) {
    final c = obj(e['ct']) ?? {}; final r = regOf(S, c); if (r != null) return leaseDone(r['L']!);
    if (truthy(c['cxl']) || (!hakim && takenBy(S, c) != null)) return true;
    final en = str(e['en']); return en.isNotEmpty && en.compareTo(iso(today())) < 0;
  }
  /// عقود المستأجرين اللي خلصت في الاستديوهات ومالهاش عقد محفوظ (عشان الأرشيف يبقى فيه الكل) — الأحدث الأول
  static List<Map<String, Obj>> oldLeases(Obj S) {
    final seen = {for (final e in objs(S['ctArc'])) str(regOf(S, obj(e['ct']) ?? {})?['L']!['id'])};
    return [for (final u in objs(S['units'])) for (final L in objs(u['leases'])) if (leaseDone(L) && !seen.contains(str(L['id']))) {'u': u, 'L': L}]..sort((a, b) => str(b['L']!['end']).compareTo(str(a['L']!['end'])));
  }

  /// 📄 عقود محفوظة بدأت ولسه ماتسجلتش مستأجر (مش ملغية، والاستديو ماتأجرش لغيره)
  static List<String> unreg(Obj S, String td) => [
        for (final e in objs(S['ctArc'])) if (obj(e['ct']) != null && !truthy(obj(e['ct'])!['cxl']) && str(e['st']).isNotEmpty && str(e['st']).compareTo(td) <= 0 && str(e['en']).compareTo(td) >= 0 && regOf(S, obj(e['ct'])!) == null && takenBy(S, obj(e['ct'])!) == null)
          '${str(e['tn'])} • من ${dm(str(e['st']))} لـ ${dm(str(e['en']))}',
      ];

  static String digits(String v) => v.replaceAllMapped(RegExp('[٠-٩]'), (m) => '${'٠١٢٣٤٥٦٧٨٩'.indexOf(m[0]!)}').replaceAll('٫', '.');
  /// موبايل المستأجر بكود الدولة (05… ← 9715…)
  static String phone(Map f) { var p = digits(str(f['ph'])).replaceAll(RegExp(r'\D'), ''); if (p.startsWith('00')) p = p.substring(2); if (RegExp(r'^05\d{8}$').hasMatch(p)) p = '971${p.substring(1)}'; return p; }

  /// بيانات العقد جاهزة لشاشة «عقد مستأجر جديد»
  static Map<String, dynamic> leasePre(Map c) {
    final f = obj(c['f']) ?? {};
    // «3,600» بفاصلة أو أرقام عربي = 3600 (كانت بتنزل صفر)
    num nn(dynamic v) => num.tryParse(digits(str(v)).replaceAll(RegExp(r'[^\d.]'), '')) ?? 0;
    final rent = nn(f['rent']), tot = nn(f['tot']), mo = nn(f['mo']), dep = nn(f['dep']); final b = c['tpl'] == 'b';
    final dk = b && dep > 0 ? (f['depT'] == 'cash' ? 'cash' : 'chq') : (truthy(f['cqd']) ? 'chq' : '');
    return {'tenant': str(f['tn']), 'phone': phone(f), 'start': str(f['st']), 'rent': rent > 0 ? rent : (tot > 0 && mo > 0 ? tot / mo : 0), 'day': str(f['due']), 'cmo': mo, 'tid': str(f['tid']), 'nat': str(f['nat']), 'dk': dk, 'da': b && dep > 0 ? dep : dk == 'chq' ? nn(f['cqa']) : 0};
  }

  /// عميل تاني على نفس الشكل: عقد جديد لوحده (اللي قبله بيفضل محفوظ زي ما هو)
  static void detach(Obj S) {
    final c = ct(S), f = F(S);
    for (final k in ['aid', 'reg', 'cxl', 'img', 'ids', 'tsig', 'wsig', 'f_a', 'f_b']) { c.remove(k); }
    for (final k in ['tn', 'tid', 'nat', 'ph']) { f[k] = ''; }
    final a = c['alt']; if (a is Map) { a.remove('tn'); a.remove('nat'); }
    for (final k in ['ed_a', 'ed_b']) { final E = c[k]; if (E is Map && E['ov'] is Map) E.remove('ov'); }
    c['html'] = ''; c['d'] = dmy();
  }

  /// ➕ عقد جديد: كله فاضي، والمؤجر والاستديو بتختارهم من المحفوظين (الشكل واللغة بيفضلوا)
  static void newContract(Obj S) {
    final c = ct(S);
    S['ct'] = {'sig': '', if (c['cl'] != null) 'cl': c['cl'], 'lang': c['lang'] ?? 'ar', 'tpl': c['tpl'] ?? 'a', 'lay': c['lay'], 'd': dmy(),
      'f': <String, dynamic>{'ll': '', 'lid': '', 'nat': '', 'tn': '', 'tid': '', 'ph': '', 'sub': '', 'st': '', 'en': '', 'due': '', 'rent': '', 'mo': '', 'chq': '', 'cx': ''}, 'html': ''};
    phDef(S);
  }

  /* ───── 📑 نماذج العقود: تحفظ نسخة من العقد باسم وترجعلها في أي وقت ───── */
  static List<dynamic> tpls(Obj S) { final a = S['ctTpls']; if (a is List) return a; final l = <dynamic>[]; S['ctTpls'] = l; return l; }
  /// [blank] = نموذج من غير بيانات العميل والإيجار (الشكل والبنود واللغة بس)
  static void saveTpl(Obj S, String name, {bool blank = false}) {
    final c = jsonDecode(jsonEncode(ct(S))) as Map<String, dynamic>..remove('html')..remove('aid')..remove('reg')..remove('cxl')..remove('img')..remove('ids')..remove('tsig')..remove('wsig');
    if (blank) { c['f'] = <String, dynamic>{}; for (final k in ['f_a', 'f_b', 'clr', 'paysMan', 'dueMan']) { c.remove(k); } }
    tpls(S).insert(0, {'id': DateTime.now().microsecondsSinceEpoch.toRadixString(36), 'n': name.trim().isEmpty ? 'نموذج' : name.trim(), 'at': DateTime.now().millisecondsSinceEpoch, 'blank': blank, 'ct': c});
  }
  static void loadTpl(Obj S, Map e) {
    final c = jsonDecode(jsonEncode(e['ct'])) as Map<String, dynamic>;
    final cur = ct(S); if (!truthy(c['sig']) && truthy(cur['sig'])) c['sig'] = cur['sig'];
    c['html'] = ''; c['d'] = dmy(); c.remove('aid');
    S['ct'] = c; phDef(S);
  }
  /// 🆕 عقد فاضي تماماً: من غير مؤجر ولا مستأجر ولا موضوع ولا شهور ولا دفعات (الشكل والبنود اللي عدّلتها بتفضل)
  static void blankContract(Obj S) {
    final c = ct(S);
    final keep = <String, dynamic>{for (final k in c.keys) if (k.startsWith('ed_') || const ['sig', 'lang', 'tpl', 'lay', 'cl'].contains(k)) k: c[k]};
    S['ct'] = {...keep, 'd': dmy(), 'html': '', 'f': <String, dynamic>{'lph': '', 'mph': ''}, 'clr': {for (final k in ['ll', 'lid', 'nat', 'tn', 'tid', 'ph', 'sub', 'st', 'en', 'due', 'rent', 'mo', 'chq', 'cx', 'tot', 'dep']) k: true}};
  }
}
