import 'package:flutter/material.dart';
import '../core/store.dart';
import 'i18n.dart';
import 'theme.dart';
import 'skins.dart';
import 'home.dart';
import 'units.dart';
import 'accounts.dart';
import 'expenses.dart';
import 'groups.dart';
import 'more.dart';
import 'contract.dart';
import 'upd.dart';
import 'cheques.dart';
import 'forecast.dart';
import 'car.dart';
import 'reminders.dart';
import 'daily.dart';
import 'sim.dart';
import 'notif.dart';

/// 🗂 التبويبات: إنت اللي بتختار أنهي صفحات تبقى تبويب بره «المزيد» وبترتّبها
class TabDef {
  final int id; final IconData icon; final String label; final Color c;
  const TabDef(this.id, this.icon, this.label, this.c);
}

class Tabs {
  static const all = <TabDef>[
    TabDef(0, Icons.home_rounded, 'الرئيسية', Color(0xFF0F766E)),
    TabDef(1, Icons.apartment_rounded, 'الاستديوهات', Color(0xFF4F46E5)),
    TabDef(2, Icons.bar_chart_rounded, 'الحسابات', Color(0xFF059669)),
    TabDef(3, Icons.receipt_long_rounded, 'المصاريف', Color(0xFFEA580C)),
    TabDef(6, Icons.description_rounded, 'عقد العميل', Color(0xFF2563EB)),
    TabDef(4, Icons.groups_rounded, 'المجموعات', Color(0xFF0891B2)),
    TabDef(7, Icons.campaign_rounded, 'الأبديت', Color(0xFF9333EA)),
    TabDef(8, Icons.fact_check_rounded, 'الشيكات', Color(0xFF0D9488)),
    TabDef(9, Icons.trending_up_rounded, 'التوقعات', Color(0xFF7C3AED)),
    TabDef(14, Icons.notifications_rounded, 'التنبيهات', Color(0xFFDC2626)),
    TabDef(11, Icons.alarm_rounded, 'تذكيراتي', Color(0xFFD97706)),
    TabDef(12, Icons.today_rounded, 'تقرير اليوم', Color(0xFF0369A1)),
    TabDef(10, Icons.directions_car_rounded, 'السيارة', Color(0xFF64748B)),
    TabDef(13, Icons.calculate_rounded, 'المحاكي', Color(0xFFB45309)),
    TabDef(5, Icons.menu_rounded, 'المزيد', Color(0xFF475569)),
  ];
  static TabDef of(int id) => all.firstWhere((t) => t.id == id, orElse: () => all.first);

  /// الشريط اللي تحت بيساع: الرئيسية + 4 + المزيد
  static const maxBottom = 6;
  static List<int> get defaults => Skin.classic ? const [0, 1, 2, 3, 4, 6, 7, 5] : const [0, 1, 2, 3, 7, 5];

  /// اختيارك (الرئيسية دايماً أول واحدة والمزيد دايماً آخر واحدة)
  static List<int> get order {
    final v = Store.I.cfg['tabs'];
    if (v is! List) return defaults;
    final ids = <int>[];
    for (final x in v) { if (x is num && all.any((t) => t.id == x.toInt()) && !ids.contains(x.toInt())) ids.add(x.toInt()); }
    return fix(ids);
  }
  static List<int> fix(List<int> ids) => [0, ...ids.where((i) => i != 0 && i != 5), 5];

  /// اللي بيظهر في الشريط اللي تحت (الأشكال غير الكلاسيك)
  static List<int> get bottom { final o = order; if (o.length <= maxBottom) return o; return [...o.take(maxBottom - 1), 5]; }

  static Future<void> save(List<int> ids) async { Store.I.cfg['tabs'] = fix(ids); await Store.I.saveCfg(); Store.I.notifyListeners(); }
  static Future<void> reset() async { Store.I.cfg.remove('tabs'); await Store.I.saveCfg(); Store.I.notifyListeners(); }

  static Widget page(int id) => switch (id) {
        1 => const UnitsPage(),
        2 => const AccountsPage(inTab: true),
        3 => const ExpensesPage(),
        4 => const GroupsPage(inTab: true),
        5 => const MorePage(),
        6 => const ContractPage(inTab: true),
        7 => const UpdPage(inTab: true),
        8 => const ChequesPage(),
        9 => const ForecastPage(),
        10 => const CarPage(),
        11 => const RemindersPage(),
        12 => const DailyPage(),
        13 => const SimPage(),
        14 => const NotifPage(),
        _ => const HomePage(),
      };
}

/// شاشة اختيار وترتيب التبويبات
Future<void> tabsEditor(BuildContext context) => showModalBottomSheet(
    context: context, isScrollControlled: true,
    builder: (ctx) => Directionality(textDirection: Tr.dir, child: const _TabsEd()));

class _TabsEd extends StatefulWidget {
  const _TabsEd();
  @override
  State<_TabsEd> createState() => _TabsEdState();
}

class _TabsEdState extends State<_TabsEd> {
  late List<int> items; late Set<int> sel;
  @override
  void initState() {
    super.initState();
    final o = Tabs.order;
    sel = o.toSet();
    items = [...o.where((i) => i != 5), ...Tabs.all.map((t) => t.id).where((i) => !o.contains(i)), 5];
  }

  @override
  Widget build(BuildContext context) {
    final n = sel.length;
    final over = !Skin.classic && n > Tabs.maxBottom;
    return SafeArea(child: ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * .86),
      child: Padding(padding: const EdgeInsets.fromLTRB(16, 14, 16, 10), child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(Tr.t('🗂 التبويبات'), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 17)),
        const SizedBox(height: 2),
        Text(Tr.t('علّم على الصفحات اللي عايزها تبويب، واسحب ☰ ترتّبها'), style: const TextStyle(color: kMuted, fontSize: 12.5)),
        if (over) Padding(padding: const EdgeInsets.only(top: 6), child: Text(Tr.t('الشريط اللي تحت بيساع 6 — الزيادة هتفضل في المزيد'), style: const TextStyle(color: kTerra, fontSize: 12, fontWeight: FontWeight.w700))),
        const SizedBox(height: 8),
        Flexible(child: ReorderableListView(
          shrinkWrap: true, buildDefaultDragHandles: false,
          onReorder: (a, b) => setState(() {
            if (b > a) b--;
            final id = items.removeAt(a); items.insert(b.clamp(1, items.length - 1), id);
            if (items.first != 0) { items.remove(0); items.insert(0, 0); }
            if (items.last != 5) { items.remove(5); items.add(5); }
          }),
          children: [
            for (var i = 0; i < items.length; i++) _row(i, Tabs.of(items[i])),
          ],
        )),
        const SizedBox(height: 8),
        Row(children: [
          TextButton(onPressed: () async { await Tabs.reset(); if (context.mounted) Navigator.pop(context); }, child: Text(Tr.t('رجّع الأصلي'))),
          const Spacer(),
          FilledButton(onPressed: () async { await Tabs.save(items.where(sel.contains).toList()); if (context.mounted) Navigator.pop(context); }, child: Text(Tr.t('حفظ'))),
        ]),
      ])),
    ));
  }

  Widget _row(int i, TabDef t) {
    final locked = t.id == 0 || t.id == 5;
    final on = sel.contains(t.id);
    return Container(
      key: ValueKey(t.id),
      margin: const EdgeInsets.only(bottom: 6),
      decoration: BoxDecoration(color: on ? t.c.withOpacity(.07) : Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: on ? t.c.withOpacity(.35) : kBd)),
      child: ListTile(
        dense: true, contentPadding: const EdgeInsetsDirectional.only(start: 10, end: 4),
        leading: Container(width: 34, height: 34, decoration: BoxDecoration(color: t.c.withOpacity(.13), borderRadius: BorderRadius.circular(10)), child: Icon(t.icon, size: 19, color: t.c)),
        title: Text(Tr.t(t.label), style: TextStyle(fontWeight: on ? FontWeight.w800 : FontWeight.w600, fontSize: 14)),
        onTap: locked ? null : () => setState(() => on ? sel.remove(t.id) : sel.add(t.id)),
        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
          locked ? const Padding(padding: EdgeInsets.all(12), child: Icon(Icons.lock_outline, size: 18, color: kMuted))
              : Checkbox(value: on, activeColor: t.c, onChanged: (v) => setState(() => v == true ? sel.add(t.id) : sel.remove(t.id))),
          if (!locked) ReorderableDragStartListener(index: i, child: const Padding(padding: EdgeInsets.all(8), child: Icon(Icons.drag_handle_rounded, color: kMuted))) else const SizedBox(width: 40),
        ]),
      ),
    );
  }
}
