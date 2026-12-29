/// تذكيراتي: نفس بيانات القديم (S.rem) + إشعارات على الموبايل
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzd;
import 'package:timezone/timezone.dart' as tz;
import 'js.dart';
import 'store.dart';
import 'engine.dart';
import 'build.dart';
import 'daily.dart';
import 'dups.dart';

class Rem {
  static final _n = FlutterLocalNotificationsPlugin();
  static bool _ready = false;
  static const _ch = MethodChannel('bny/link');
  /// 📋 لما تدوس على إشعار تقرير اليوم
  static void Function()? onDaily;
  static bool launchDaily = false;
  /// تذكيراتي خاصة بصاحب التطبيق: أسامه مبيشوفش تذكيرات حكيم وحكيم مبيشوفش تذكيرات أسامه
  static String get me => kHakim ? 'hakim' : 'osama';
  /// القديم من غير صاحب: في برنامج أسامه بتاعه — في نسخة حكيم بيتخبى (كان جاي من أسامه)
  static bool mine(Obj r) { final b = str(r['by']); return b.isEmpty ? !kHakim : b == me; }
  static List<Obj> my() => [for (final r in objs(Store.I.S['rem'])) if (mine(r)) r];
  static const rpl = {'once': 'مرة واحدة', 'day': 'كل يوم', 'week': 'كل أسبوع', 'month': 'كل شهر', 'year': 'كل سنة'};

  /// زي nextAt في القديم
  static int nextAt(Obj r, [int? from]) {
    final p = str(r['d']).split('-'); final h = (str(r['tm']).isEmpty ? '09:00' : str(r['tm'])).split(':');
    var t = DateTime(int.tryParse(p[0]) ?? 2026, p.length > 1 ? (int.tryParse(p[1]) ?? 1) : 1, p.length > 2 ? (int.tryParse(p[2]) ?? 1) : 1, int.tryParse(h[0]) ?? 0, h.length > 1 ? (int.tryParse(h[1]) ?? 0) : 0);
    final f = from ?? DateTime.now().millisecondsSinceEpoch;
    if (r['rp'] == 'once') return t.millisecondsSinceEpoch;
    var g = 0;
    while (t.millisecondsSinceEpoch <= f && g++ < 4000) {
      switch (r['rp']) {
        case 'day': t = DateTime(t.year, t.month, t.day + 1, t.hour, t.minute); break;
        case 'week': t = DateTime(t.year, t.month, t.day + 7, t.hour, t.minute); break;
        case 'month': t = DateTime(t.year, t.month + 1, t.day, t.hour, t.minute); break;
        case 'year': t = DateTime(t.year + 1, t.month, t.day, t.hour, t.minute); break;
        default: g = 9999;
      }
    }
    return t.millisecondsSinceEpoch;
  }

  static Future<void> init() async {
    if (kIsWeb || _ready) return;
    tzd.initializeTimeZones();
    try { tz.setLocalLocation(tz.getLocation('Asia/Dubai')); } catch (_) {}
    await _n.initialize(const InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_notif')), onDidReceiveNotificationResponse: (r) { if (r.payload == 'daily') onDaily?.call(); });
    try { final l = await _n.getNotificationAppLaunchDetails(); if (l?.didNotificationLaunchApp == true && l?.notificationResponse?.payload == 'daily') launchDaily = true; } catch (_) {}
    final a = _n.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    _ready = true;
    try { await a?.requestNotificationsPermission(); } catch (_) {}
    try { await a?.requestExactAlarmsPermission(); } catch (_) {}
    try { await _ch.invokeMethod('battery'); } catch (_) {}
  }

  /// نعيد جدولة كل التذكيرات الشغالة (لحد 60 جاية)
  /// لو بنيان القديم لسه متسطّب، هو اللي بيرن (علشان التذكير ميجيش مرتين)
  static Future<bool> oldInstalled() async { try { return await const MethodChannel('bny/link').invokeMethod<bool>('hasOld') ?? false; } catch (_) { return false; } }

  /// 🔔 تنبيه فوري (مثلاً: رد المساعد الشخصي جهز)
  static Future<void> now(String title, String body) async {
    if (kIsWeb) return;
    try {
      await init();
      await _n.show(777, title, body, const NotificationDetails(android: AndroidNotificationDetails('bny_ai', 'المساعد الشخصي', channelDescription: 'لما رد المساعد يجهز', importance: Importance.high, priority: Priority.high, styleInformation: BigTextStyleInformation(''))));
    } catch (_) {}
  }

  /// الجدولة واحدة واحدة: لو اتنين اشتغلوا مع بعض كل واحد بيمسح شغل التاني
  static Future<int> _q = Future.value(0);
  static Future<int> schedule() => _q = _q.then((_) => _schedule()).catchError((_) => 0);

  static Future<int> _schedule() async {
    if (kIsWeb) return 0;
    await init();
    try { await _n.cancelAll(); } catch (_) {} // مايوقفش الجدولة لو المسح وقع
    // بنيان الجديد بياناته منفصلة عن القديم — فبيرن لوحده دايماً (الأساسي ونسخة حكيم)
    final now = DateTime.now().millisecondsSinceEpoch; var k = 0;
    const det = NotificationDetails(android: AndroidNotificationDetails('bny_rem', 'تذكيراتي', channelDescription: 'تذكيرات بنيان', importance: Importance.max, priority: Priority.high, playSound: true, enableVibration: true));
    for (final r in my()) {
      if (r['on'] == false) continue;
      var at = nextAt(r);
      for (var rep = 0; rep < (r['rp'] == 'once' ? 1 : 3) && k < 60; rep++) {
        if (at > now) {
          try {
            await _n.zonedSchedule(k++, '⏰ ${str(r['t'])}', str(r['n']).isEmpty ? 'تذكير من بنيان' : str(r['n']),
              tz.TZDateTime.fromMillisecondsSinceEpoch(tz.local, at), det, androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
              uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime);
          } catch (_) {
            try { await _n.zonedSchedule(k++, '⏰ ${str(r['t'])}', str(r['n']), tz.TZDateTime.fromMillisecondsSinceEpoch(tz.local, at), det, androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle, uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime); } catch (_) {}
          }
        }
        if (r['rp'] == 'once') break;
        at = nextAt(r, at);
      }
    }
    k = await _alerts(k, now);
    await _daily(now);
    return k;
  }

  /// 📋 تقرير آخر اليوم: إشعار كل يوم الساعة 10 بالليل — مايتشالش بالسحب لحد ما تفتحه
  static Future<void> _daily(int now) async {
    const det = NotificationDetails(android: AndroidNotificationDetails('bny_daily', 'تقرير آخر اليوم', channelDescription: 'ملخص اليوم واللي جاي قريب', importance: Importance.max, priority: Priority.high, playSound: true, enableVibration: true, ongoing: true, autoCancel: true, styleInformation: BigTextStyleInformation('')));
    final t0 = DateTime.now();
    for (var i = 0; i < 3; i++) {
      final at = DateTime(t0.year, t0.month, t0.day + i, Daily.hour);
      if (at.millisecondsSinceEpoch <= now) continue;
      final body = i == 0 ? Daily.summary() : 'تقرير اليوم جاهز — دوس تشوف اللي اتعمل واللي جاي';
      final when = tz.TZDateTime.fromMillisecondsSinceEpoch(tz.local, at.millisecondsSinceEpoch);
      try {
        await _n.zonedSchedule(900 + i, '📋 تقرير اليوم جاهز', body, when, det, payload: 'daily', androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle, uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime);
      } catch (_) {
        try { await _n.zonedSchedule(900 + i, '📋 تقرير اليوم جاهز', body, when, det, payload: 'daily', androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle, uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime); } catch (_) {}
      }
    }
  }

  static String _f(num v) { final r = v.round().abs().toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => ','); return '${v < 0 ? '-' : ''}$r'; }
  static String _when(int n) => n == 0 ? 'النهارده' : n == 1 ? 'بكرة' : n == 7 ? 'بعد أسبوع' : n == 30 ? 'بعد شهر' : 'بعد $n يوم';

  /// 🔔 تنبيهات البرنامج (نفس صفحة التنبيهات): إيجار، أقساط، مستحقات، انتهاء عقود، تجديد، أيام السماح…
  /// كل بند بيرن الساعة 9 الصبح في أيام التنبيه بتاعته (offs) — على الموبايل بره التطبيق
  static Future<int> _alerts(int k, int now) async {
    const det = NotificationDetails(android: AndroidNotificationDetails('bny_alerts', 'تنبيهات بنيان', channelDescription: 'الإيجارات والأقساط والعقود', importance: Importance.max, priority: Priority.high, playSound: true, enableVibration: true, styleInformation: BigTextStyleInformation('')));
    final List<Map<String, dynamic>> it;
    try { it = Engine(Store.I.S, WS: 'all').items(); } catch (_) { return k; }
    final t0 = DateTime.now();
    final fires = <List<dynamic>>[]; // [وقت، عنوان، تفاصيل]
    // المتأخر: إشعار واحد مجمّع كل يوم 9 الصبح (لحد 3 أيام لقدام — بيتجدد كل ما تفتح التطبيق)
    final od = it.where((x) => Engine.dd(str(x['d'])) < 0 && const ['rent', 'inst', 'debt'].contains(str(x['ty']))).toList();
    if (od.isNotEmpty) {
      final sum = od.fold<double>(0, (s, x) => s + n0(x['amt']));
      final body = od.take(6).map((x) => '• ${str(x['label'])} (${-Engine.dd(str(x['d']))} يوم)').join('\n') + (od.length > 6 ? '\n… و${od.length - 6} كمان' : '');
      for (var i = 0; i < 3; i++) {
        final at = DateTime(t0.year, t0.month, t0.day + i, 9);
        if (at.millisecondsSinceEpoch <= now) continue;
        fires.add([at.millisecondsSinceEpoch, '🔴 ${od.length} متأخر — ${_f(sum)}', body]);
      }
    }
    // 🔁 متكرر لسه ما اتراجعش: إشعار 9 الصبح لحد ما يتصلح أو تقول «عادي»
    if (!kHakim) { try { final dl = Dup.find(Store.I.S); if (dl.isNotEmpty) { for (var i = 0; i < 3; i++) { final at = DateTime(t0.year, t0.month, t0.day + i, 9).millisecondsSinceEpoch; if (at > now) fires.add([at, dl.length == 1 ? '🔁 ${dl.first.t}' : '🔁 ${dl.length} حاجات متكررة', dl.take(4).map((x) => '• ${dl.length == 1 ? '' : '${x.t}: '}${x.l.join(' + ')}').join('\n')]); } } } catch (_) {} }
    for (final x in it) {
      final d = DateTime.tryParse(str(x['d'])); if (d == null) continue;
      for (final o in lst(x['offs'])) {
        final off = n0(o).toInt();
        final at = DateTime(d.year, d.month, d.day - off, 9).millisecondsSinceEpoch;
        if (at <= now || at > now + 40 * 864e5) continue;
        final a = n0(x['amt']);
        fires.add([at, '🔔 ${_when(off)}: ${str(x['label'])}', '${a != 0 ? 'المبلغ: ${_f(a)} — ' : ''}الميعاد ${str(x['d']).split('-').reversed.join('/')}']);
      }
    }
    fires.sort((a, b) => (a[0] as int).compareTo(b[0] as int));
    for (final f in fires.take(120)) {
      final when = tz.TZDateTime.fromMillisecondsSinceEpoch(tz.local, f[0] as int);
      try {
        await _n.zonedSchedule(k++, f[1] as String, f[2] as String, when, det, androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle, uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime);
      } catch (_) {
        try { await _n.zonedSchedule(k++, f[1] as String, f[2] as String, when, det, androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle, uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime); } catch (_) {}
      }
    }
    return k;
  }

  /// بعد أي تعديل أو مزامنة: نعيد الجدولة (بعد 4 ثواني علشان منكررش)
  static Timer? _deb;
  static bool _busy = false, _again = false;
  static void later() { if (kIsWeb) return; _deb?.cancel(); _deb = Timer(const Duration(seconds: 4), _run); }
  static Future<void> _run() async { if (_busy) { _again = true; return; } _busy = true; try { await schedule(); } catch (_) {} _busy = false; if (_again) { _again = false; later(); } }

  /// تجربة: إشعار دلوقتي + إشعار مجدول بعد دقيقة (ده اللي بيثبت إنها شغالة والتطبيق مقفول). بترجّع رسالة للمستخدم
  static Future<String> test() async {
    if (kIsWeb) return 'الإشعارات بتشتغل في تطبيق الأندرويد بس';
    await init();
    try {
      if (await _ch.invokeMethod<bool>('notifOk') == false) { await _ch.invokeMethod('notifSettings'); return 'الإشعارات مقفولة لبنيان — شغّلها من الصفحة اللي اتفتحت'; }
    } catch (_) {}
    try { await _ch.invokeMethod('battery', {'force': true}); } catch (_) {}
    try {
      await _n.zonedSchedule(998, '🔔 تجربة بعد دقيقة', 'الإشعارات شغالة حتى والتطبيق مقفول ✅', tz.TZDateTime.now(tz.local).add(const Duration(minutes: 1)),
        const NotificationDetails(android: AndroidNotificationDetails('bny_alerts', 'تنبيهات بنيان', channelDescription: 'الإيجارات والأقساط والعقود', importance: Importance.max, priority: Priority.high)),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle, uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime);
    } catch (e) { return 'الجدولة وقعت: $e'; }
    await _n.show(999, '🔔 تجربة', 'التذكيرات شغالة ✅', const NotificationDetails(android: AndroidNotificationDetails('bny_rem', 'تذكيراتي', importance: Importance.max, priority: Priority.high)));
    return 'جالك إشعار دلوقتي، والتاني بعد دقيقة — اقفل التطبيق واستناه';
  }
}
