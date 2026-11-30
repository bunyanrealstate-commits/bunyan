import 'package:flutter/services.dart';
import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'package:flutter/material.dart';
import 'i18n.dart';
import '../core/store.dart';
import '../core/js.dart';
import 'theme.dart';
import 'groups.dart';
import 'accounts.dart';
import 'eye.dart';
import 'dash.dart';
import 'contract.dart';
import 'hadith.dart';
import '../core/hq.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'home.dart';
import 'units.dart';
import 'link.dart';
import 'more.dart';
import 'upd.dart';
import 'ai.dart';
import 'daily.dart';
import '../core/daily.dart';
import 'ai_bot.dart';
import 'skins.dart';
import 'expenses.dart';
import '../core/native.dart';
import '../core/updater.dart';
import '../core/build.dart';
import 'dart:async';
import '../core/reminders.dart';

/// المجموعة المختارة (زي WS في بنيان القديم)
class Ws extends ValueNotifier<String> {
  static final Ws I = Ws._();
  Ws._() : super('');
  /// نفس wsBar في القديم: لو مفيش اختيار، المجموعة اللي فيها أكتر استديوهات — والاختيار بيتحفظ
  String resolve() {
    final S = Store.I.S; final gs = objs(S['groups']).map((g) => str(g['id'])).toList();
    final v = value.isNotEmpty ? value : str(Store.I.cfg['ws']);
    if (v.isNotEmpty && (v == '-' || gs.contains(v))) return v;
    if (gs.isEmpty) return objs(S['units']).isEmpty ? 'all' : '-';
    final us = objs(S['units']); final srt = [...gs]..sort((a, b) => us.where((u) => u['g'] == b).length.compareTo(us.where((u) => u['g'] == a).length));
    return srt.first;
  }
  void pick(String id) { value = id; Store.I.cfg['ws'] = id; Store.I.saveCfg(); }
}

class Shell extends StatefulWidget {
  const Shell({super.key});
  /// التاب المفتوح — أي صفحة تقدر تنقل لتاب تاني (مثلاً مربعات الحالة في الداشبورد ← الاستديوهات)
  static final tabN = ValueNotifier<int>(0);
  static void go(int i) => tabN.value = i;
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int get tab => Shell.tabN.value;
  set tab(int v) => Shell.tabN.value = v;
  @override
  void initState() {
    super.initState();
    Store.I.addListener(_r); Ws.I.addListener(_r); Shell.tabN.addListener(_r);
    Native.init();
    AiChat.onReady = _aiReady;
    // 📋 تقرير آخر اليوم: دوسة على الإشعار تفتحه، ولو فتحت التطبيق بعد ميعاده ولسه ماشفتوش يفتح لوحده
    Rem.onDaily = _openDaily;
    Future.delayed(const Duration(milliseconds: 3800), () { if (Rem.launchDaily || (DateTime.now().hour >= Daily.hour && !Daily.seenToday())) { Rem.launchDaily = false; _openDaily(); } });
    Native.takeLink().then((ok) { if (!ok && Store.I.linked) Store.I.sync(); });
    Future.delayed(const Duration(seconds: 5), () => Updater.check());
    Future.delayed(const Duration(seconds: 3), () => Rem.schedule());
    Store.I.addListener(Rem.later); // تنبيهات الموبايل تتجدد مع أي تعديل أو أرقام جديدة (حكيم)
    Future.delayed(const Duration(seconds: 4), () => HQ.maybeShow());
    WidgetsBinding.instance.addObserver(_life);
    // نسخة حكيم: بتشوف أرقام أسامه الجديدة كل دقيقة
    if (kHakim) _hkT = Timer.periodic(const Duration(seconds: 60), (_) { if (Store.I.linked && WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) Store.I.sync(); });
  }
  Timer? _hkT;
  late final _life = _Life(() { HQ.maybeShow(); Native.takeLink().then((ok) { if (!ok && Store.I.linked) Store.I.sync(); }); Updater.check(force: Updater.needPerm || Updater.state.value != null).then((m) { if (m != null && mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m))); }); });
  void _r() { if (mounted) setState(() {}); }
  bool _dOpen = false;
  Future<void> _openDaily() async {
    if (!mounted || _dOpen) return; _dOpen = true;
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const DailyPage()));
    _dOpen = false;
  }
  void _aiReady(String pv) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      duration: const Duration(seconds: 8), behavior: SnackBarBehavior.floating,
      content: Text('🤖 رد المساعد جهز: ${pv.length > 70 ? '${pv.substring(0, 70)}…' : pv}', maxLines: 2, overflow: TextOverflow.ellipsis),
      action: SnackBarAction(label: 'افتح', onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AiPage()))),
    ));
  }
  @override
  void dispose() { Store.I.removeListener(_r); Store.I.removeListener(Rem.later); Ws.I.removeListener(_r); Shell.tabN.removeListener(_r); WidgetsBinding.instance.removeObserver(_life); _hkT?.cancel(); super.dispose(); }

  double _dir = 0;
  Offset? _p0; DateTime _t0 = DateTime(2000); bool _hs = false;
  /// ترتيب التبويبات زي ما هي ظاهرة (الكلاسيك فوق، والأشكال التانية في الشريط اللي تحت)
  List<int> get _order => Skin.classic ? const [0, 1, 2, 3, 4, 6, 7, 5] : [for (final x in SkinNav.items) x[0] as int];
  void _swipe(double v) {
    final o = _order; var i = o.indexOf(tab); if (i < 0) i = 0;
    // في العربي (يمين لشمال): السحب لليمين = التبويب اللي بعده
    final rtl = Tr.dir == TextDirection.rtl;
    final next = (v > 0) == rtl;
    final j = (i + (next ? 1 : -1)).clamp(0, o.length - 1);
    if (j == i) return;
    HapticFeedback.selectionClick();
    setState(() { _dir = (next == rtl) ? -1 : 1; tab = o[j]; });
  }

  @override
  Widget build(BuildContext context) {
    final st = Store.I;
    if (!st.loaded) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (!st.linked && lst(st.S['units']).isEmpty) return const LinkScreen();
    // مش const: لازم الصفحة تتبني من جديد لما المجموعة أو البيانات تتغير
    final tabs = [
      [Icons.home_outlined, Tr.t('الداشبورد')], [Icons.apartment_outlined, Tr.t('الاستديوهات')], [Icons.bar_chart, Tr.t('الحسابات')],
      [Icons.receipt_long_outlined, Tr.t('المصاريف')], [Icons.groups_outlined, Tr.t('المجموعات')], [Icons.menu, Tr.t('المزيد')], [Icons.description_outlined, Tr.t('عقد العميل')], [Icons.campaign_outlined, Tr.t('الأبديت')],
    ];
    return Directionality(
      textDirection: Tr.dir,
      // 📖 كارت الحديث الأخضر بيطلع فوق كل حاجة (زي القديم)
      child: Stack(children: [Scaffold(
        backgroundColor: Skin.dark && tab == 0 ? Skin.bg : (Skin.classic ? null : (tab == 0 ? Skin.bg : kBg)),
        bottomNavigationBar: Skin.classic ? null : SkinNav(tab, (i) => setState(() { _dir = 0; tab = i; })),
        appBar: AppBar(
          backgroundColor: Skin.bar, surfaceTintColor: Skin.bar,
          toolbarHeight: 62,
          titleSpacing: 10,
          // الهيدر زي القديم: اللوجو • العين • المجموعة • الساعة • الجرس • المزامنة
          title: Row(children: [
            Column(mainAxisSize: MainAxisSize.min, children: [(Skin.id == 'ps' || Skin.id == 'bank') ? Text('بنيان', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 21, color: Skin.id == 'ps' ? const Color(0xFF5EEAD4) : Colors.white)) : SvgPicture.asset('assets/logo.svg', height: 21), kHakim ? Container(margin: const EdgeInsets.only(top: 2), padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1), decoration: BoxDecoration(color: const Color(0xFF2A9D5C), borderRadius: BorderRadius.circular(99)), child: const Text('حكيم', style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: Colors.white, height: 1.3))) : Text('Furnished', style: TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: Skin.dark || Skin.id == 'bank' ? const Color(0xFFB8C4D2) : const Color(0xFF1D4B66), letterSpacing: 1.4, height: 1.2))]),
            EyeBtn(key: ValueKey('eye${Priv.on}')),
            const SizedBox(width: 8),
            const SizedBox(width: 118, child: GroupPill()),
            const Spacer(),
            const SizedBox(width: 8),
            const BellBtn(),
            SizedBox(width: 36, child: IconButton(
              padding: EdgeInsets.zero, tooltip: Tr.t('مزامنة'),
              onPressed: st.syncing ? null : () async { final m = await st.sync(); if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m))); },
              icon: st.syncing ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : Icon(Icons.sync, color: st.cfg['dirty'] == true ? kTerra : (Skin.id == 'bank' || Skin.dark ? const Color(0xFF5EEAD4) : kAc)),
            )),
          ]),
          // التبويبات: كبسولات — المختار كحلي وكلامه أبيض
          bottom: !Skin.classic ? null : PreferredSize(preferredSize: const Size.fromHeight(50), child: Container(
            height: 50, decoration: const BoxDecoration(color: Colors.white, border: Border(bottom: BorderSide(color: kBd))),
            child: SingleChildScrollView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.fromLTRB(8, 6, 8, 8), child: Row(children: [
              for (final i in const [0, 1, 2, 3, 4, 6, 7, 5]) Padding(padding: const EdgeInsetsDirectional.only(end: 6), child: InkWell(
                borderRadius: BorderRadius.circular(99), onTap: () => setState(() { _dir = 0; tab = i; }),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180), padding: const EdgeInsets.symmetric(horizontal: 13),
                  decoration: BoxDecoration(color: tab == i ? kNavy : const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(99)),
                  child: Row(children: [
                    Icon(tabs[i][0] as IconData, size: 17, color: tab == i ? const Color(0xFF5EEAD4) : kMuted),
                    const SizedBox(width: 6),
                    Text(tabs[i][1] as String, style: TextStyle(fontSize: 13.5, fontWeight: tab == i ? FontWeight.w800 : FontWeight.w600, color: tab == i ? Colors.white : const Color(0xFF334155))),
                  ]),
                ),
              )),
            ])),
          )),
        ),
        body: RefreshIndicator(onRefresh: () async { await st.sync(); }, child: ListenableBuilder(listenable: Listenable.merge([Store.I, Ws.I]), builder: (_, __) {
          final w = Ws.I.resolve();
          final page = [const HomePage(), const UnitsPage(), const AccountsPage(inTab: true), const ExpensesPage(), const GroupsPage(inTab: true), const MorePage(), const ContractPage(inTab: true), const UpdPage(inTab: true)][tab];
          return Column(children: [
            const _UpdBar(),
            // 👆 اسحب يمين/شمال تتنقل بين التبويبات
            // (Listener خام بدل GestureDetector عشان الصفحات اللي فيها قوايم ماتاكلش الحركة)
            Expanded(child: NotificationListener<ScrollUpdateNotification>(
              onNotification: (n) { if (n.metrics.axis == Axis.horizontal && n.dragDetails != null) _hs = true; return false; },
              child: Listener(
              behavior: HitTestBehavior.translucent,
              onPointerDown: (e) { _p0 = e.position; _t0 = DateTime.now(); _hs = false; },
              onPointerUp: (e) {
                final p0 = _p0; _p0 = null; if (p0 == null || _hs) return;
                final d = e.position - p0; final ms = DateTime.now().difference(_t0).inMilliseconds;
                if (d.dx.abs() > 70 && d.dx.abs() > d.dy.abs() * 2 && ms < 700) _swipe(d.dx);
              },
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                transitionBuilder: (c, a) => FadeTransition(opacity: a, child: SlideTransition(position: Tween<Offset>(begin: Offset(.12 * _dir, 0), end: Offset.zero).animate(a), child: c)),
                child: KeyedSubtree(key: ValueKey('$tab|$w|${Tr.lang}|${Priv.on}|${Skin.id}'), child: page),
              ),
            ))),
          ]);
        })),
      ),
        // 🤖 المساعد الشخصي: أيقونة عائمة في كل الصفحات — اسحبها وحطها في أي حتة في الشاشة (مكانها بيتحفظ)
        if (!kHakim && Skin.id != 'ps') const AiBubble(),
        const HadithOverlay()]),
    );
  }
}

class _Life extends WidgetsBindingObserver {
  final VoidCallback onResume;
  DateTime _last = DateTime(2000);
  _Life(this.onResume);
  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed && DateTime.now().difference(_last).inSeconds > 20) { _last = DateTime.now(); onResume(); }
  }
}

/// شريط التحديث: بيظهر لو فيه نسخة جديدة (ومحتاجة إذن مرة واحدة أو بتتنزّل)
class _UpdBar extends StatelessWidget {
  const _UpdBar();
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<String?>(valueListenable: Updater.state, builder: (_, v, __) {
        if (v == null) return const SizedBox.shrink();
        final t = {'perm': Tr.t('⬆️ فيه نسخة جديدة — دوس هنا ووافق مرة واحدة على «السماح من هذا المصدر» وارجع'), 'dl': Tr.t('⏳ بنزّل النسخة الجديدة…'), 'inst': Tr.t('⬆️ بيتسطّب — التطبيق هيقفل ثواني ويفتح لوحده (لو مفتحش دوس على إشعار «بنيان اتحدّث»)'), 'new': Tr.t('⬆️ فيه نسخة جديدة — دوس هنا تتحدث'), 'ready': '⬆️ التحديث جاهز — مستني لحد ما تخلص العقد عشان شغلك مايضيعش. دوس هنا لما تحب تسطّبه'}[v] ?? '';
        return Material(color: v == 'perm' ? kTerra : kAc, child: InkWell(
          onTap: () async { if (v == 'perm') { await Updater.askPerm(); } else if (v == 'ready') { await Updater.installPending(); } else if (v == 'new') { await Updater.check(force: true, user: true); } },
          child: Padding(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10), child: Row(children: [
            Expanded(child: Text(t, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800))),
            if (v == 'perm' || v == 'new' || v == 'ready') const Icon(Icons.chevron_left, color: Colors.white),
          ])),
        ));
      });
}


/// 🤖 أيقونة المساعد الشخصي العائمة — بتتسحب بصباعك لأي مكان، ولما تسيبها بتلزق في أقرب جنب، ومكانها بيتحفظ على الموبايل
class AiBubble extends StatefulWidget {
  const AiBubble({super.key});
  @override
  State<AiBubble> createState() => _AiBubbleState();
}

class _AiBubbleState extends State<AiBubble> with SingleTickerProviderStateMixin {
  static const sz = 48.0;
  void _ch() { if (mounted) setState(() {}); }
  double? fx, fy; // مكانها كنسبة من الشاشة (0..1) عشان يفضل صح لو الشاشة لفّت
  // ⚡ السحب السلس: المكان بيتحرك لوحده (ValueNotifier) من غير ما نعيد بناء الأيقونة كل فريم
  final pos = ValueNotifier<Offset>(Offset.zero);
  final drag = ValueNotifier<bool>(false);
  late final AnimationController snap = AnimationController(vsync: this, duration: const Duration(milliseconds: 320));
  Animation<Offset>? _snapA;
  double minX = 8, maxX = 0, top = 0, bot = 0;

  @override
  void initState() {
    super.initState();
    AiChat.I.addListener(_ch);
    final p = obj(Store.I.cfg['aiPos']);
    if (p != null) { fx = n0(p['x']).toDouble().clamp(0.0, 1.0); fy = n0(p['y']).toDouble().clamp(0.0, 1.0); }
    snap.addListener(() { final a = _snapA; if (a != null) pos.value = a.value; });
  }

  @override
  void dispose() { AiChat.I.removeListener(_ch); snap.dispose(); pos.dispose(); drag.dispose(); super.dispose(); }

  Offset _fromF() => Offset(minX + fx! * (maxX - minX), top + fy! * (bot > top ? bot - top : 0));
  Offset _clamp(Offset o) => Offset(o.dx.clamp(minX, maxX < minX ? minX : maxX), o.dy.clamp(top, bot < top ? top : bot));

  void _start() { if (!snap.isAnimating) pos.value = _fromF(); snap.stop(); drag.value = true; HapticFeedback.selectionClick(); }
  void _move(Offset d) => pos.value = _clamp(pos.value + d);
  void _end(Velocity v) {
    drag.value = false;
    final c = pos.value; final vx = v.pixelsPerSecond.dx, vy = v.pixelsPerSecond.dy;
    // بتلزق في أقرب جنب — ولو رميتها بسرعة بتروح ناحية الرمية
    final mid = (minX + maxX) / 2;
    final goRight = vx.abs() > 600 ? vx > 0 : c.dx + vx * .08 > mid;
    final to = _clamp(Offset(goRight ? maxX : minX, c.dy + vy * .12));
    fx = goRight ? 1 : 0; fy = bot > top ? ((to.dy - top) / (bot - top)).clamp(0.0, 1.0) : 0;
    _snapA = Tween<Offset>(begin: c, end: to).animate(CurvedAnimation(parent: snap, curve: Curves.easeOutCubic));
    snap.forward(from: 0);
    Store.I.cfg['aiPos'] = {'x': fx, 'y': fy}; Store.I.saveCfg();
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final bubble = RepaintBoundary(child: Material(
      color: Colors.white, shape: const CircleBorder(), elevation: 6, shadowColor: Colors.black54,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AiPage())),
        child: SizedBox(width: sz, height: sz, child: Stack(alignment: Alignment.center, clipBehavior: Clip.none, children: [
          const AiBot(size: sz - 2),
          if (AiChat.I.busy) const SizedBox(width: sz + 4, height: sz + 4, child: CircularProgressIndicator(strokeWidth: 2.5, color: Color(0xFF0F766E))),
          if (AiChat.I.unread) Positioned(top: -3, right: -3, child: Container(width: 16, height: 16, decoration: BoxDecoration(color: const Color(0xFFEF4444), shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2)))),
        ])),
      ),
    ));
    return LayoutBuilder(builder: (ctx, bc) {
      final W = bc.maxWidth, H = bc.maxHeight;
      top = mq.padding.top + 66; bot = H - mq.padding.bottom - (Skin.classic ? 16 : 84) - sz; // تحت الهيدر وفوق الشريط اللي تحت
      maxX = W - sz - 8;
      fx ??= Tr.dir == TextDirection.rtl ? 1.0 : 0.0; fy ??= 1.0; // عكس زرار الإضافة (+) عشان مايتغطّوش
      return Stack(children: [
        ValueListenableBuilder<Offset>(valueListenable: pos, child: GestureDetector(
          behavior: HitTestBehavior.opaque, dragStartBehavior: DragStartBehavior.down,
          onPanStart: (_) => _start(), onPanUpdate: (d) => _move(d.delta), onPanEnd: (d) => _end(d.velocity), onPanCancel: () { if (drag.value) _end(Velocity.zero); },
          child: ValueListenableBuilder<bool>(valueListenable: drag, child: bubble, builder: (_, dg, ch) => AnimatedScale(scale: dg ? 1.15 : 1, duration: const Duration(milliseconds: 120), child: ch)),
        ), builder: (_, v, ch) { final o = (drag.value || snap.isAnimating) ? v : _fromF(); return Positioned(left: o.dx, top: o.dy, child: ch!); }),
      ]);
    });
  }
}
