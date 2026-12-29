import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:bunyan/core/contract.dart';
import 'package:bunyan/core/ct_pdf.dart';
import 'package:bunyan/core/js.dart';

/// 📄 شكل العقد (29 ديسمبر 2026): صفحة واحدة في كل نوع ولغة، ومفيش ولا خانة بتضيع من الورقة
int pages(List<int> b) => RegExp(r'/Type\s*/Page(?![s\w])').allMatches(latin1.decode(b)).length;
Map<String, dynamic> sample() => {'ct': <String, dynamic>{'tpl': 'a', 'lang': 'ar', 'cl': 'ar', 'html': '', 'f': <String, dynamic>{
  'll': 'مؤجر تجربة أحمد عبدالله الاسم الطويل', 'lid': '784-0000-0000000-1', 'tn': 'مستأجر تجربة محمد', 'tid': '784-0000-0000000-2', 'nat': 'الجمهورية العربية السورية', 'ph': '050 000 0000',
  'sub': 'استديو مفروش رقم 8 فيلا البريكي', 'st': '2026-12-29', 'en': '2027-06-28', 'mo': '6', 'rent': '3500', 'due': '28', 'tot': '21000', 'cq': '5', 'cqd': true, 'rm': 'm'}}};

void main() {
  test('contract look: one page, nothing lost', () async {
    CtPdf.loader = (p) async => ByteData.sublistView(File(p).readAsBytesSync());
    Directory('build').createSync();
    for (final t in ['a', 'b']) for (final l in ['ar', 'en', 'bi']) for (final rm in ['m', 'p']) {
      final S = sample(); final f = Ct.F(S); Ct.ct(S)['tpl'] = t; Ct.ct(S)['cl'] = l; Ct.ct(S)['lang'] = l == 'ar' ? 'ar' : 'en';
      if (l != 'ar') { f['ll'] = 'Landlord Test Ahmed Abdullah Longname Family'; f['tn'] = 'Tenant Test Name'; f['nat'] = 'SYRIAN ARAB REPUBLIC'; f['sub'] = 'Furnished Studio No. 8 Villa Al Bereki'; }
      f['rm'] = rm; if (rm == 'p') { f['pn'] = '4'; Ct.autoPays(S); } if (t == 'b') { f['dep'] = '3500'; f['lph'] = '0501111111'; f['mph'] = '0502222222'; }
      final b = await CtPdf.build(Ct.finalHtml(S)); File('build/look_${t}_${l}_$rm.pdf').writeAsBytesSync(b);
      expect(pages(b), 1, reason: '$t $l $rm');
      expect({for (final h in CtPdf.hits) h.k}, containsAll(['ll', 'lid', 'tn', 'tid', 'nat', 'ph', 'sub', 'st', 'en', 'mo', 'tot', 'chq', rm == 'm' ? 'mr' : 'pc', if (t == 'b') ...['dep2', 'lph', 'mph']]), reason: '$t $l $rm');
    }
    // ✍️ قيمة واسم صف مكتوبين بالإيد + صف مضاف: لازم يفضلوا في الورقة (جديد أو محفوظ من قبل الشكل ده)
    final S = sample(); final E = Ct.ed(S); E['ov'] = {'mr': '3,300 درهم – يوم 1 من كل شهر'}; E['lb'] = {'sub': {'en': 'Unit', 'ar': 'الوحدة'}}; E['rows'] = [{'en': 'Parking', 'ar': 'الموقف', 'v': 'موقف واحد'}]; E['hide'] = ['nat']; Ct.edTouch(S);
    final h = Ct.finalHtml(S);
    for (final x in [h, h.replaceAll(RegExp(r' data-k="[^"]*"'), '')]) { final b = await CtPdf.build(x); expect(pages(b), 1); expect({for (final q in CtPdf.hits) q.k}, containsAll(['mr', 'sub', 'st', 'en', 'tot'])); expect(CtPdf.hits.any((q) => q.k == 'nat'), false); File('build/look_edit.pdf').writeAsBytesSync(b); }
    // 💰 مبلغ شيك التأمين = الإيجار، للعقد الجديد بس
    for (final l in ['ar', 'en']) {
      final D = sample(); Ct.ct(D)['cl'] = l; Ct.ct(D)['lang'] = l; Ct.depDef(D, '2026-12-29'); final h = Ct.finalHtml(D);
      expect(h.contains(l == 'ar' ? '5 شيكات + شيك تأمين بقيمة 3,500 درهم' : '5 Cheques + 1 Security Deposit Cheque of AED 3,500'), true); expect(Ct.leasePre(Ct.ct(D))['da'], 3500);
      File('build/look_dep_$l.pdf').writeAsBytesSync(await CtPdf.build(h));
    }
    final O = sample(); Ct.depDef(O, '2026-12-30'); expect(Ct.finalHtml(O).contains('بقيمة'), false);
    final R = sample(); Ct.ct(R)['reg'] = {'x': 1}; Ct.depDef(R, '2026-12-01'); expect(Ct.finalHtml(R).contains('بقيمة'), false);
    // 📞 رقمك مع المؤجر، ورقم الصيانة تحت بعد التوقيعات
    for (final l in ['ar', 'en', 'bi']) {
      final N = sample(); Ct.ct(N)['cl'] = l; Ct.ct(N)['lang'] = l == 'ar' ? 'ar' : 'en'; Ct.F(N)['lph'] = '0501111111'; Ct.F(N)['mph'] = '0502222222'; Ct.depDef(N, '2026-12-01'); expect(str(Ct.F(N)['ll']).split(' ').length, 3);
      File('build/look_num_$l.pdf').writeAsBytesSync(await CtPdf.build(Ct.finalHtml(N))); final q = {for (final x in CtPdf.hits) x.k: x};
      expect((q['lph']!.t - q['lid']!.t).abs() < .01, true); expect(q['mph']!.t, greaterThan(.88));
    }
    // خانات فاضية
    final Z = sample(); for (final k in Ct.F(Z).keys.toList()) { if (k != 'rm') Ct.F(Z)[k] = ''; }
    final b = await CtPdf.build(Ct.finalHtml(Z)); expect(pages(b), 1); File('build/look_empty.pdf').writeAsBytesSync(b);
    // خط العناوين (المسيري) والخط التخين لازم يكونوا جوه الورقة
    { final x = String.fromCharCodes(await CtPdf.build(Ct.finalHtml(sample()))); for (final n in ['BunyanCtHead', 'BunyanCt-600', 'BunyanCt-700']) expect(x.contains(n), true, reason: 'خط $n'); }
  });
}
