// 📸 صور لكل صفحات التطبيق (للمراجعة بالعين) — مش اختبار: بيكتب PNG في test/goldens
// بيشتغل في الـ CI بـ --update-goldens ويترفع مع الـ APK
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:bunyan/core/store.dart';
import 'package:bunyan/core/js.dart';
import 'package:bunyan/ui/shell.dart';
import 'package:bunyan/ui/home.dart';
import 'package:bunyan/ui/units.dart';
import 'package:bunyan/ui/expenses.dart';
import 'package:bunyan/ui/more.dart';
import 'package:bunyan/ui/accounts.dart';
import 'package:bunyan/ui/cheques.dart';
import 'package:bunyan/ui/forecast.dart';
import 'package:bunyan/ui/groups.dart';
import 'package:bunyan/ui/notif.dart';
import 'package:bunyan/ui/ai.dart';
import 'package:bunyan/ui/lease_edit.dart';
import 'package:bunyan/ui/unit_edit.dart';
import 'package:bunyan/ui/skins.dart';
import 'package:bunyan/ui/upd.dart';
import 'package:bunyan/ui/contract.dart';
import 'package:bunyan/ui/car.dart';
import 'package:bunyan/ui/reminders.dart';
import 'package:bunyan/ui/daily.dart';
import 'package:bunyan/ui/sim.dart';
import 'package:bunyan/ui/monitor.dart';
import 'package:bunyan/ui/trash.dart';
import 'package:bunyan/ui/theme.dart';

Future<void> _font(String family, List<String> files) async {
  final l = FontLoader(family);
  for (final f in files) {
    try {
      if (File(f).existsSync()) { l.addFont(Future.value(ByteData.sublistView(Uint8List.fromList(File(f).readAsBytesSync())))); } else { l.addFont(rootBundle.load(f)); }
    } catch (_) {}
  }
  try { await l.load(); } catch (_) {}
}

void main() {
  setUpAll(() async {
    await _font('Plex', ['fonts/PlexArabic-500.ttf', 'fonts/PlexArabic-700.ttf']);
    await _font('Poppins', ['assets/fonts/poppins-600.ttf', 'assets/fonts/poppins-700.ttf']);
    await _font('Tajawal', ['assets/fonts/tajawal-700.ttf']);
    final fr = Platform.environment['FLUTTER_ROOT'] ?? '';
    await _font('MaterialIcons', ['$fr/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf']);
  });
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Store.I.initTest(jsonDecode(File('test/fixture.json').readAsStringSync()) as Map<String, dynamic>);
  });

  Future<void> shot(WidgetTester t, Widget w, String name, {bool nav = false, int tab = 0, double h = 2340}) async {
    t.view.physicalSize = Size(1080, h); t.view.devicePixelRatio = 2.625;
    final k = GlobalKey();
    await t.pumpWidget(RepaintBoundary(key: k, child: MaterialApp(debugShowCheckedModeBanner: false, theme: bunyanTheme(), home: Directionality(textDirection: TextDirection.rtl,
        child: Scaffold(backgroundColor: tab == 0 ? Skin.bg : kBg, body: SafeArea(child: w), bottomNavigationBar: nav && !Skin.classic ? SkinNav(tab, (_) {}) : null)))));
    await t.pump(const Duration(milliseconds: 400));
    t.takeException();
    try { await expectLater(find.byKey(k), matchesGoldenFile('goldens/$name.png')); } catch (_) {}
  }

  for (final skin in ['classic', 'ps', 'bank']) {
    testWidgets('📸 صور ($skin)', (t) async {
      Store.I.cfg['skin'] = skin;
      final gs = objs(Store.I.S['groups']).map((g) => str(g['id'])).toList();
      Ws.I.value = gs.isNotEmpty ? gs.first : 'all';
      await shot(t, const HomePage(), '${skin}_01_home', nav: true, tab: 0);
      await shot(t, const UnitsPage(), '${skin}_02_units', nav: true, tab: 1);
      await shot(t, const AccountsPage(), '${skin}_03_accounts', nav: true, tab: 2);
      await shot(t, const ExpensesPage(), '${skin}_04_expenses', nav: true, tab: 3);
      await shot(t, const GroupsPage(), '${skin}_05_groups', nav: true, tab: 4);
      await shot(t, const MorePage(), '${skin}_06_more', nav: true, tab: 5);
      if (skin == 'bank') await shot(t, const UpdPage(inTab: true), '${skin}_07_upd', nav: true, tab: 7);
      if (skin == 'classic') {
        await shot(t, const ChequesPage(), '${skin}_07_cheques');
        await shot(t, const ForecastPage(), '${skin}_08_forecast');
        await shot(t, const NotifPage(), '${skin}_09_notif');
        await shot(t, const AiPage(), '${skin}_10_ai');
        final us = objs(Store.I.S['units']);
        if (us.isNotEmpty) {
          final u = us.first;
          await shot(t, UnitDetail(u), '${skin}_11_unit');
          await shot(t, UnitEdit(str(u['id'])), '${skin}_12_unitedit');
          if (objs(u['leases']).isNotEmpty) await shot(t, LeaseEdit(u, 0), '${skin}_13_lease');
        }
        await shot(t, const UpdPage(inTab: true), '${skin}_14_upd');
        await shot(t, const ContractPage(inTab: true), '${skin}_15_contract');
        Store.I.S['ct'] = <String, dynamic>{'lang': 'en', 'tpl': 'a', 'cqAuto': true, 'f': <String, dynamic>{'ll': 'Owner Name', 'lid': '1', 'tn': 'عميل تجريبي', 'tid': '1', 'nat': 'سوريا', 'ph': '0500000000', 'sub': 'Furnished Studio 7', 'st': '2027-01-01', 'en': '2027-03-31', 'mo': '3', 'rent': '3200', 'tot': 9600, 'due': '31', 'cq': '2', 'cqd': true, 'lph': '0500000001', 'mph': ''}};
        await shot(t, const ContractPage(inTab: true, key: ValueKey('full')), '${skin}_15a_contract', h: 4300);
        Store.I.S['ctArc'] = [for (final x in [['a1', 'عميل تجريبي', 'استديو مفروش رقم 6'], ['a2', 'Test Tenant', 'Furnished studio 7']]) {'id': x[0], 'at': 1798500000000, 'tn': x[1], 'sub': x[2], 'ph': '0500000000', 'st': '2027-01-01', 'en': '2027-03-31', 'ct': {'f': {'tn': x[1], 'sub': x[2], 'st': '2027-01-01', 'en': '2027-03-31', 'rent': 3500, 'mo': 3}}}];
        (Store.I.S['ctArc'] as List).add({'id': 'a3', 'at': 1790000000000, 'tn': 'مستأجر قديم', 'sub': 'استديو مفروش رقم 3', 'ph': '0500000000', 'st': '2026-08-01', 'en': '2026-10-31', 'ct': {'f': {'tn': 'مستأجر قديم', 'st': '2026-08-01', 'en': '2026-10-31'}}});
        await shot(t, const CtArcPage(), '${skin}_15b_ctarc');
        await t.tap(find.textContaining('الأرشيف (')); await t.pump(const Duration(milliseconds: 400));
        try { await expectLater(find.byType(CtArcPage), matchesGoldenFile('goldens/${skin}_15c_ctold.png')); } catch (_) {}
        await shot(t, const CarPage(), '${skin}_16_car');
        await shot(t, const RemindersPage(), '${skin}_17_reminders');
        await shot(t, const DailyPage(), '${skin}_18_daily');
        await shot(t, const SimPage(), '${skin}_19_sim');
        await shot(t, const MonitorPage(), '${skin}_20_monitor');
        await shot(t, const TrashPage(), '${skin}_21_trash');
        // صورة الجدول البسيط ببيانات تجريبية (للتأكد إن الصفوف ظاهرة)
        await shot(t, Center(child: FittedBox(fit: BoxFit.scaleDown, child: UpdTable({'villas': [
          {'id': 'v1', 'name': 'فيلا', 'vno': '30', 'zone': 'Zone 87', 'units': [
            {'id': 'a', 'no': '4', 'floor': '1', 'type': 'st', 'furn': true, 'mo': 3500},
            {'id': 'b', 'no': '6', 'floor': '1', 'type': 'st', 'furn': true, 'mo': 3500, 'booked': true},
          ]},
          {'id': 'v2', 'name': 'المصعبي', 'zone': 'Zone 20', 'units': [{'id': 'c', 'no': '2', 'floor': 'G', 'type': 'st', 'furn': true, 'mo': 3100}]},
        ]}))), '${skin}_22_updtable');
        await shot(t, const Center(child: FittedBox(fit: BoxFit.scaleDown, child: UpdTable({'pn': 4, 'villas': [
          {'id': 'v1', 'name': '', 'zone': 'Zone 51', 'img': _img, 'units': [
            {'id': 'a', 'no': '1', 'floor': 'G', 'type': '1bk2b', 'price': 42000},
            {'id': 'b', 'no': '2', 'floor': 'G', 'type': 'st', 'price': 24000, 'booked': true},
            {'id': 'c', 'no': '6', 'floor': '1', 'type': '1bk', 'desc': '1 BHK · Balcony', 'price': 38000, 'nw': true},
            {'id': 'd', 'no': '9', 'floor': 'R', 'type': 'st', 'price': 21000, 'mo': 2500},
          ]},
        ]}, empty: true))), '${skin}_23_updempty');
      }
    });
  }
}
// صورة فيلا صغيرة للمعاينة
const _img = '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';
