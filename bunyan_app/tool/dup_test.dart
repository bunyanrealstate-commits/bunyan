/// 🔁 كاشف المتكرر: يمسك المتكرر بجد، ومايزعجش بالعادي. dart run tool/dup_test.dart [bunyan-new.json]
import 'dart:convert';import 'dart:io';
import '../lib/core/js.dart';import '../lib/core/dups.dart';
var bad = 0; void t(String n, bool ok) { print('${ok ? '✅' : '❌'} $n'); if (!ok) bad++; }
Obj le(String id, String n, String ph, {String s = '2026-12-01', String e = '2027-06-01', String tid = '', String exit = '', List chq = const []}) => {'id': id, 'tenant': n, 'phone': ph, 'start': s, 'end': e, 'rent': 3000, 'cmo': 6, 'months': 6, 'tid': tid, 'exit': exit, 'rcv': <dynamic>[], 'chq': [for (final c in chq) {'no': c, 'd': '2027-01-01', 'a': 3000}], 'sch': [{'d': s, 'a': 3000}]};
Obj un(String id, List l) => {'id': id, 'name': 'استديو $id', 'g': 'g', 'start': '2026-11-01', 'cm': 12, 'total': 24000, 'leases': l, 'inst': <dynamic>[]};
Obj S(List u, [Map<String, dynamic> x = const {}]) => {'units': u, 'wab': '971523501023', ...x};
List<String> ks(Obj s) => Dup.find(s).map((d) => d.key.split(':').first).toList();
void main(List<String> a) {
  fixedToday = DateTime(2026, 12, 29);
  final nz = le('a', 'Nazeem Nazar', '971569004205'), an = le('b', 'Ana Maria Suta', '0569004205');
  t('رقم Nazeem عند Ana (0569 و971569)', ks(S([un('1', [nz]), un('2', [an])])).join() == 'ph');
  t('نفس المستأجر في استديوهين عادي', ks(S([un('1', [nz]), un('2', [le('b', 'nazeem  nazar', '+971 56 900 4205')])])).isEmpty);
  t('عقد خلص مابيتحسبش', ks(S([un('1', [le('a', 'Saghir', '0569004205', s: '2026-10-01', e: '2026-12-01')]), un('2', [an])])).isEmpty && ks(S([un('1', [le('a', 'Saghir', '0569004205', exit: '2026-12-10')]), un('2', [an])])).isEmpty);
  t('من غير رقم مابيتحسبش', ks(S([un('1', [le('a', 'A', '')]), un('2', [le('b', 'B', '')])])).isEmpty);
  t('رقم أسامه عند مستأجر', ks(S([un('1', [le('a', 'A', '0523501023')])])).join() == 'me');
  t('هوية واحدة عند اتنين', ks(S([un('1', [le('a', 'Ana X', '0501111111', tid: '784-1')]), un('2', [le('b', 'Omar Y', '0502222222', tid: '784-1')])])).isEmpty && ks(S([un('1', [le('a', 'Ana X', '0501111111', tid: '784-1989-2474313-5')]), un('2', [le('b', 'Omar Y', '0502222222', tid: '784198924743135')])])).join() == 'tid');
  t('عقدين فوق بعض', ks(S([un('1', [le('a', 'A', '0501111111'), le('b', 'B', '0502222222', s: '2027-05-01', e: '2027-09-01')])])).join() == 'ov');
  t('عقدين ورا بعض عادي', ks(S([un('1', [le('a', 'A', '0501111111'), le('b', 'B', '0502222222', s: '2027-06-01', e: '2027-09-01')])])).isEmpty);
  t('رقم شيك متكرر', ks(S([un('1', [le('a', 'A', '0501111111', chq: ['000123'])]), un('2', [le('b', 'B', '0502222222', chq: ['123'])])])).isEmpty && ks(S([un('1', [le('a', 'A', '0501111111', chq: ['001234'])]), un('2', [le('b', 'B', '0502222222', chq: ['1234'])])])).join() == 'cq');
  final ex = {'d': '2026-12-20', 'a': 50, 'g': 'g', 'u': '', 'w': 'تنظيف'};
  t('مصروف مرتين', ks(S([], {'exp': [{...ex, 'id': '1'}, {...ex, 'id': '2'}]})).join() == 'ex');
  t('مصروفين مختلفين عادي', ks(S([], {'exp': [{...ex, 'id': '1'}, {...ex, 'id': '2', 'a': 60}]})).isEmpty);
  t('بنزين مرتين بنفس المبلغ', ks(S([], {'car': [{'id': '1', 'd': '2026-12-11', 'a': 104, 'k': 'fuel', 'n': ''}, {'id': '2', 'd': '2026-12-11', 'a': 104, 'k': 'fuel', 'n': ''}]})).join() == 'car');
  final s = S([un('1', [nz]), un('2', [an])]); Dup.accept(s, Dup.find(s).first, 1); t('«عادي» مايرجعش', Dup.find(s).isEmpty);
  t('عقد العميل برقم مستأجر تاني', ks(S([un('1', [nz])], {'ctArc': [{'id': 'c', 'tn': 'Ana Maria Suta', 'ph': '0569004205', 'tid': '', 'en': '2027-03-28'}]})).join() == 'ct');
  t('عقد العميل لنفس المستأجر بالعربي عادي', ks(S([un('1', [nz])], {'ctArc': [{'id': 'c', 'tn': 'نظيم نزار', 'ph': '0569004205', 'tid': '', 'en': '2027-03-28'}]})).isEmpty);
  final q = S([un('1', [nz])], {'ctArc': []});
  t('وانت بتكتب: رقم Nazeem لـ Ana', Dup.live(q, 'ph', '0569004205', name: 'Ana Maria')?.contains('Nazeem') == true && Dup.live(q, 'ph', '٠٥٦٩٠٠٤٢٠٥')?.contains('Nazeem') == true);
  t('وانت بتكتب: رقم لسه ناقص أو جديد مافيش تنبيه', Dup.live(q, 'ph', '05690042', name: 'Ana') == null && Dup.live(q, 'ph', '0552591943', name: 'Ana') == null);
  t('تعديل نفس العقد أو تجديد نفس المستأجر عادي', Dup.live(q, 'ph', '0569004205', name: 'X', lid: 'a') == null && Dup.live(q, 'ph', '0569004205', name: 'Nazeem Nazar') == null);
  t('الاستديو مأجّر في الأيام دي', Dup.busy(un('1', [nz]), '2027-02-01', 3) != null && Dup.busy(un('1', [nz]), '2027-06-01', 3) == null && Dup.busy(un('1', [nz]), '2026-12-01', 6, lid: 'a') == null);
  t('بيانات فاضية', Dup.find({}).isEmpty);
  for (final f in a) { final d = Dup.find(jsonDecode(File(f).readAsStringSync()) as Obj); print('$f: ${d.length}'); for (final x in d) print('  ${x.t}: ${x.l}'); }
  print(bad == 0 ? 'ALL GOOD' : 'FAILED $bad'); exit(bad == 0 ? 0 : 1);
}
