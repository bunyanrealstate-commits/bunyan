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
      }
    });
  }
}
