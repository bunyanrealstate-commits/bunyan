import 'package:flutter/material.dart';
import 'hadith.dart';
import '../core/hq.dart';
import 'i18n.dart';
import '../core/store.dart';
import '../core/js.dart';
import 'theme.dart';
import 'forecast.dart';
import 'groups.dart';
import 'reminders.dart';
import 'trash.dart';
import 'accounts.dart';
import 'dialogs.dart';
import '../core/updater.dart';
import 'cheques.dart';
import 'lock.dart';
import 'skins.dart';
import 'tabs.dart';
import 'sim.dart';
import 'contract.dart';
import 'ai.dart';
import 'daily.dart';
import 'monitor.dart';
import 'upd.dart';
import 'car.dart';
import '../core/build.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

class MorePage extends StatelessWidget {
  const MorePage({super.key});
  @override
  Widget build(BuildContext context) {
    final st = Store.I;
    // 🔁 أي صفحة ليها تبويب ظاهر مابتتكررش هنا — ولو شلتها من التبويبات بترجع لوحدها
    final inBar = (Skin.classic ? Tabs.order : Tabs.bottom).toSet();
    final h = objs(st.S['hist']).take(60).toList();
    return ListView(padding: const EdgeInsets.all(14), children: [
      Card(child: ListTile(
        leading: IcoBox(icon: st.linked ? Icons.cloud_done_rounded : Icons.cloud_off_rounded, c: st.linked ? kGreen : kTerra),
        title: Text(st.linked ? Tr.t('متزامن مع حسابك') : Tr.t('مش مربوط')),
        subtitle: Text('${st.cfg['repo'] ?? ''}\n${st.syncMsg}'),
        isThreeLine: true,
      )),
      if (kHakim) Card(child: ListTile(leading: const IcoBox(emoji: '🤝'), title: const Text('نسخة حكيم', style: TextStyle(fontWeight: FontWeight.w800)), subtitle: const Text('الأرقام بتيجي لوحدها من برنامج أسامه — مجموعتكم بس')))
      else if (st.linked) Card(child: ListTile(leading: const IcoBox(emoji: '🤝'), title: const Text('نسخة حكيم (بنيان الجديد)'), subtitle: const Text('ابعتله التطبيق وكود الربط مرة واحدة'), trailing: const Icon(Icons.chevron_left), onTap: () => _hakim(context))),
      Padding(padding: const EdgeInsets.fromLTRB(6, 16, 6, 6), child: Text(Tr.t('الأدوات'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: kMuted))),
      Card(child: ListTile(leading: const IcoBox(emoji: '🗂'), title: Text(Tr.t('التبويبات'), style: const TextStyle(fontWeight: FontWeight.w800)), subtitle: Text(Tr.t('طلّع أي صفحة تبويب بره المزيد ورتّبهم')), trailing: const Icon(Icons.chevron_left), onTap: () => tabsEditor(context))),
      Card(child: ListTile(leading: const IcoBox(emoji: '🎨'), title: const Text('شكل البرنامج', style: TextStyle(fontWeight: FontWeight.w800)), subtitle: Text('دلوقتي: ${Skin.all.firstWhere((x) => x[0] == Skin.id)[1]} — جرّب الأشكال كلها'), trailing: const Icon(Icons.chevron_left), onTap: () => skinPicker(context))),
      for (final i in const [1, 3]) if (!inBar.contains(i)) Card(child: ListTile(leading: IcoBox(icon: Tabs.of(i).icon, c: Tabs.of(i).c), title: Text(Tr.t(Tabs.of(i).label)), trailing: const Icon(Icons.chevron_left), onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => Directionality(textDirection: Tr.dir, child: Scaffold(appBar: AppBar(title: Text(Tr.t(Tabs.of(i).label))), body: Tabs.page(i))))))),
      if (!inBar.contains(12)) Card(child: ListTile(leading: const IcoBox(emoji: '📋'), title: const Text('تقرير اليوم', style: TextStyle(fontWeight: FontWeight.w800)), subtitle: const Text('اللي اتعمل النهارده واللي جاي قريب — بيجيلك كل يوم 10 بالليل'), trailing: const Icon(Icons.chevron_left), onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const DailyPage())))),
      if (kHakim || Skin.id == 'ps') Card(child: ListTile(leading: const IcoBox(emoji: '🤖'), title: const Text('المساعد الشخصي (الذكاء الاصطناعي)'), subtitle: const Text('بيجاوب، يكتب واتساب، ينصح، وينفّذ بعد موافقتك'), trailing: const Icon(Icons.chevron_left), onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AiPage())))),
      if (!inBar.contains(2)) Card(child: ListTile(leading: const IcoBox(emoji: '📒'), title: Text(Tr.t('الحسابات')), subtitle: Text(Tr.t('الرصيد، التأمينات، قفل الشهور، الدفتر')), trailing: const Icon(Icons.chevron_left), onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AccountsPage())))),
      if (!inBar.contains(10)) Card(child: ListTile(leading: const IcoBox(emoji: '🚗'), title: Text(kHakim ? 'مصاريف العربية' : 'مصاريف السيارة', style: TextStyle(fontWeight: FontWeight.w800)), subtitle: Text(kHakim ? 'اللي أسامه بيسجّله — للعرض بس' : 'بنزين وغيره • منفصلة عن الحسابات • حكيم بيشوفها للعرض بس'), trailing: const Icon(Icons.chevron_left), onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CarPage())))),
      if (!inBar.contains(8)) Card(child: ListTile(leading: const IcoBox(emoji: '📑'), title: Text(Tr.t('الشيكات اللي معايا')), trailing: const Icon(Icons.chevron_left), onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ChequesPage())))),
      if (!inBar.contains(11)) Card(child: ListTile(leading: const IcoBox(emoji: '⏰'), title: Text(Tr.t('تذكيراتي')), trailing: const Icon(Icons.chevron_left), onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const RemindersPage())))),
      if (!inBar.contains(4)) Card(child: ListTile(leading: const IcoBox(emoji: '📂'), title: Text(Tr.t('المجموعات والشراكة')), subtitle: Text(Tr.t('فلوس الشراكة، الشركاء، طريقة الحساب')), trailing: const Icon(Icons.chevron_left), onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const GroupsPage())))),
      if (!inBar.contains(9)) Card(child: ListTile(leading: const IcoBox(emoji: '🔮'), title: Text(Tr.t('التوقعات — الرصيد سنة قدام')), trailing: const Icon(Icons.chevron_left), onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ForecastPage())))),
      if (!inBar.contains(7)) Card(child: ListTile(leading: const IcoBox(emoji: '📢'), title: Text(Tr.t('الأبديت (صورة الإعلان)')), subtitle: Text(Tr.t('نفس قايمة القديم — بتتزامن معاه')), trailing: const Icon(Icons.chevron_left), onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const UpdPage())))),
      if (!inBar.contains(6)) Card(child: ListTile(leading: const IcoBox(emoji: '📝'), title: Text(Tr.t('عقد العميل (PDF)')), trailing: const Icon(Icons.chevron_left), onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ContractPage())))),
      if (!inBar.contains(13)) Card(child: ListTile(leading: const IcoBox(emoji: '🧮'), title: Text(Tr.t('المحاكي — أفتح استديو جديد؟')), trailing: const Icon(Icons.chevron_left), onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SimPage())))),
      Padding(padding: const EdgeInsets.fromLTRB(6, 16, 6, 6), child: Text(Tr.t('المحتوى'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: kMuted))),
      Card(child: ListTile(leading: const IcoBox(emoji: '📖'), title: Text(Tr.t('حديث أو قول دلوقتي')), subtitle: Text(Tr.t('بيظهر لوحده مرة كل ساعة')), trailing: const Icon(Icons.chevron_left), onTap: () => HQ.maybeShow(force: true))),
      Card(child: ListTile(leading: const IcoBox(emoji: '📜'), title: Text(Tr.t('طبقات الصوفية')), subtitle: Text(Tr.t('للسلمي — تراجمهم وأقوالهم وأخبارهم')), trailing: const Icon(Icons.chevron_left), onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SalafPage())))),
      Padding(padding: const EdgeInsets.fromLTRB(6, 16, 6, 6), child: Text(Tr.t('الإعدادات والأمان'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: kMuted))),
      Card(child: ListTile(leading: const IcoBox(emoji: '🛡'), title: Text(Tr.t('المراقب والشكاوى')), subtitle: Text(Tr.t('فحص البيانات + «مش عاجبني»')), trailing: const Icon(Icons.chevron_left), onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const MonitorPage())))),
      Card(child: ListTile(leading: const IcoBox(emoji: '🗑'), title: Text(Tr.t('سلة المحذوفات')), trailing: const Icon(Icons.chevron_left), onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const TrashPage())))),
      Card(child: ListTile(leading: const IcoBox(emoji: '🔒'), title: Text(Tr.t('قفل التطبيق (بصمة / رقم سري)')), subtitle: Text(AppLock.on ? [if (AppLock.bio) Tr.t('👆 بالبصمة'), if (AppLock.pin) Tr.t('🔢 برقم سري')].join(' + ') : Tr.t('مش مفعّل')), trailing: const Icon(Icons.chevron_left), onTap: () => lockSettings(context))),
      Card(child: ListTile(leading: const IcoBox(emoji: '⬆️'), title: Text(Tr.t('تحديث التطبيق')), subtitle: Text('${Tr.t('النسخة')} ${Updater.mine}${Updater.latest > Updater.mine ? ' • ${Tr.t('فيه')} ${Updater.latest}' : ''}'), trailing: const Icon(Icons.chevron_left), onTap: () async { final m = await Updater.check(force: true, user: true); if (context.mounted) toast(context, m ?? (Updater.needPerm ? Tr.t('وافق على «السماح من هذا المصدر» من الشريط اللي فوق') : Tr.t('⏳ بيتحقق…'))); })),
      Card(child: ListTile(leading: const IcoBox(emoji: '🌐'), title: Text(Tr.t('اللغة / Language')), trailing: SegmentedButton<String>(segments: [ButtonSegment(value: 'ar', label: Text(Tr.t('عربي'))), ButtonSegment(value: 'en', label: Text('EN'))], selected: {Tr.lang}, onSelectionChanged: (x) => Tr.set(x.first)))),
      const SizedBox(height: 8),
      Padding(padding: const EdgeInsets.fromLTRB(6, 10, 6, 6), child: Text(Tr.t('🕘 سجل النشاط'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: kInk))),
      for (final e in h) Card(child: ListTile(
        dense: true,
        title: Text(str(e['d']).split('\n').first, maxLines: 2, overflow: TextOverflow.ellipsis),
        subtitle: Text('${str(e['by'])} • ${DateTime.fromMillisecondsSinceEpoch(n0(e['t']).toInt())}'.split('.').first),
        trailing: st.canUndo(e) ? TextButton(child: Text(Tr.t('↩ تراجع')), onPressed: () async {
          if (await confirmDlg(context, 'تلغي التعديل ده؟\n${str(e['d']).split('\n').first}', ok: Tr.t('ألغيه'))) { await st.undo(e); if (context.mounted) toast(context, Tr.t('↩ اتلغى التعديل')); }
        }) : null,
      )),
    ]);
  }
}

const _hkApk = 'https://raw.githubusercontent.com/bunyanrealstate-commits/bunyan/apk-flutter/Hakim.apk';

/// أسامه بيبعت لحكيم: لينك التطبيق + كود الربط (مرة واحدة) — وبعدها الأرقام بتوصله لوحدها
void _hakim(BuildContext context) {
  final code = Store.I.hakimCode();
  Store.I.exportHakim();
  final msg = 'السلام عليكم يا حكيم 👋\nده تطبيق «بنيان حكيم» — فيه مجموعتنا وأرقامها بتتحدّث لوحدها:\n\n1) نزّل التطبيق من هنا وسطّبه:\n$_hkApk\n\n2) افتحه والصق الكود ده:\n$code';
  showModalBottomSheet(context: context, isScrollControlled: true, builder: (_) => Directionality(textDirection: Tr.dir, child: Padding(
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
    child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const Text('🤝 نسخة حكيم', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
      const SizedBox(height: 6),
      const Text('تطبيق منفصل لحكيم: بيعرض مجموعتكم بس، والأرقام بتوصله لوحدها كل ما تعدّل عندك. حكيم مابيقدرش يغيّر أرقامك.', style: TextStyle(color: kMuted, height: 1.6)),
      const SizedBox(height: 12),
      FilledButton.icon(onPressed: () => Share.share(msg), icon: const Icon(Icons.share), label: const Text('ابعتله التطبيق والكود (واتساب)')),
      const SizedBox(height: 8),
      OutlinedButton(onPressed: () { Clipboard.setData(ClipboardData(text: code)); toast(context, '✅ اتنسخ الكود'); }, child: const Text('انسخ كود الربط بس')),
    ]),
  )));
}
