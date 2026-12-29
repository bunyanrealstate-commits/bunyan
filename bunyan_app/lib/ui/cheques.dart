import 'package:flutter/material.dart';
import 'i18n.dart';
import '../core/store.dart';
import '../core/engine.dart';
import '../core/contract.dart';
import '../core/actions.dart';
import '../core/js.dart';
import 'theme.dart';
import 'dialogs.dart';
import 'shell.dart';

/// الشيكات اللي معايا — نفس chqList/chqCard/mChq في القديم (للعلم فقط، مش بتغيّر الحسابات)
class Chq {
  static List<Map<String, dynamic>> list(Obj L) {
    final c = L['chq'];
    if (c == null || c == false) return [];
    if (c is List) return c.whereType<Map<String, dynamic>>().toList();
    if (c is Map) {
      final r = [for (final q in c.keys) {'no': str(obj(c[q])?['no']), 'd': iso(Engine.payD(L, int.tryParse('$q') ?? 0)), 'a': Engine.la(L, int.tryParse('$q') ?? 0).round()}];
      r.sort((a, b) => str(a['d']).compareTo(str(b['d'])));
      return r;
    }
    return [];
  }

  /// q = null → شيك جديد
  static Future<void> edit(BuildContext context, Obj L, int? q) async {
    final l = list(L); L['chq'] = l;
    final c = q == null ? {'no': '', 'd': Act.td(), 'a': (n0(L['rent']) + n0(L['inet'])).round()} : l[q];
    final r = await formDlg(context, '${q == null ? 'شيك جديد' : 'شيك'} — ${str(L['tenant']).isEmpty ? 'مستأجر' : str(L['tenant'])}', [
      FieldSpec('no', Tr.t('رقم الشيك'), v: str(c['no'])),
      FieldSpec('d', Tr.t('التاريخ'), type: 'd', v: truthy(c['d']) ? str(c['d']) : Act.td()),
      FieldSpec('a', Tr.t('المبلغ'), type: 'n', v: n0(c['a']) == n0(c['a']).roundToDouble() ? n0(c['a']).toInt() : n0(c['a'])),
    ]);
    if (r == null) return;
    final a = double.tryParse(r['a'] ?? '') ?? 0;
    final x = {'no': (r['no'] ?? '').trim(), 'd': truthy(r['d']) ? r['d'] : Act.td(), 'a': a == a.roundToDouble() ? a.toInt() : a};
    if (q == null) { l.add(x); } else { l[q] = x; }
    l.sort((a, b) => str(a['d']).compareTo(str(b['d'])));
    await Store.I.save(log: '📑 ${q == null ? 'شيك جديد' : 'عدّلت شيك'} — ${str(L['tenant'])}');
  }

  static Future<void> del(BuildContext context, Obj L, int q) async {
    if (!await confirmDlg(context, Tr.t('تمسح الشيك ده؟'), ok: Tr.t('امسح'))) return;
    final l = list(L); l.removeAt(q); L['chq'] = l;
    await Store.I.save(log: '🗑 مسحت شيك — ${str(L['tenant'])}');
  }
}

class ChequesPage extends StatelessWidget {
  const ChequesPage({super.key});
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(listenable: Store.I, builder: (context, _) {
      final e = Engine(Store.I.S, WS: Ws.I.resolve());
      final R = <Map<String, dynamic>>[];
      for (final u in e.SU()) { final ls = objs(u['leases']); for (var k = 0; k < ls.length; k++) { if (Ct.leaseDone(ls[k])) continue; final cl = Chq.list(ls[k]); for (var q = 0; q < cl.length; q++) { R.add({'u': u, 'L': ls[k], 'q': q, 'c': cl[q]}); } } }
      R.sort((a, b) => str((a['c'] as Map)['d']).compareTo(str((b['c'] as Map)['d'])));
      final sc = objs(Store.I.S['dep']).where((x) => x['mode'] == 'chq' && !truthy(x['r'])).toList();
      final td = Act.td();
      return Directionality(textDirection: Tr.dir, child: Scaffold(
        appBar: AppBar(title: Text(Tr.t('📑 الشيكات اللي معايا'))),
        body: ListView(padding: const EdgeInsets.all(12), children: [
          Row(children: [
            for (final x in [[Tr.t('شيكات الإيجار'), R.length, R.fold<double>(0, (s, x) => s + n0((x['c'] as Map)['a'])), const Color(0xFF0F766E)], [Tr.t('شيكات التأمين'), sc.length, sc.fold<double>(0, (s, x) => s + n0(x['a'])), const Color(0xFF4F46E5)]])
              Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: Surf(pad: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${x[0]} (${x[1]})', style: const TextStyle(fontSize: 12, color: kMuted)),
                ptxt(moneyRaw(x[2] as double), style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17, color: x[3] as Color)),
              ])))),
          ]),
          const SizedBox(height: 6),
          Text(Tr.t('للعلم بس — الشيك مش بيغيّر الحسابات. دوس تعدّل، ومطوّل تمسح.'), style: const TextStyle(color: kMuted, fontSize: 11.5)),
          const SizedBox(height: 8),
          if (R.isNotEmpty || sc.isNotEmpty) Surf(pad: const EdgeInsets.symmetric(vertical: 4), child: Column(children: [
            for (final (n, x) in R.take(200).indexed) ...[if (n > 0) const Divider(height: 1, indent: 14, endIndent: 14), ListTile(
              dense: true,
              leading: Text(str((x['c'] as Map)['d']).compareTo(td) <= 0 ? '🟢' : '📑'),
              title: Text('${str((x['L'] as Obj)['tenant']).isEmpty ? 'مستأجر' : str((x['L'] as Obj)['tenant'])} • ${Priv.un((x['u'] as Obj)['name'])}', maxLines: 1, overflow: TextOverflow.ellipsis),
              subtitle: Text('${str((x['c'] as Map)['no']).isEmpty ? '' : 'رقم ${(x['c'] as Map)['no']} • '}${(x['c'] as Map)['d']}'),
              trailing: ptxt(moneyRaw(n0((x['c'] as Map)['a'])), style: const TextStyle(fontWeight: FontWeight.bold)),
              onTap: () => Chq.edit(context, x['L'] as Obj, x['q'] as int),
              onLongPress: () => Chq.del(context, x['L'] as Obj, x['q'] as int),
            )],
            for (final (n, d) in sc.indexed) ...[if (n > 0 || R.isNotEmpty) const Divider(height: 1, indent: 14, endIndent: 14), ListTile(dense: true, leading: const Text('🔐'), title: Text('${Tr.t('شيك ضمان')} — ${str(d['w'])}', maxLines: 1, overflow: TextOverflow.ellipsis), subtitle: str(d['no']).isEmpty ? null : Text(str(d['no'])), trailing: ptxt(moneyRaw(n0(d['a'])), style: const TextStyle(fontWeight: FontWeight.bold)))],
          ])),
        ]),
      ));
    });
  }
}
