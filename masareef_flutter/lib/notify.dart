// 🔔 إشعارات «مصاريف البيت»: كل ربع ساعة (حتى والبرنامج مقفول) التطبيق بيبص على الربط،
// ولو الموبايل التاني عمل حاجة (ضاف/عدّل/مسح...) يطلع إشعار باسمه واللي عمله.
// البيانات متشفرة، والتطبيق بيفك التشفير بنفس كود الربط اللي على الموبايل.
import 'dart:convert';
import 'dart:typed_data';
import 'package:cryptography/cryptography.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';

const _task = 'masarefy-check';
final _fln = FlutterLocalNotificationsPlugin();
bool _flnReady = false;

@pragma('vm:entry-point')
void notifyDispatcher() {
  Workmanager().executeTask((task, data) async {
    WidgetsFlutterBinding.ensureInitialized();
    try { await checkNew(); } catch (_) {}
    return true;
  });
}

Future<void> initNotify() async {
  try {
    await Workmanager().initialize(notifyDispatcher, isInDebugMode: false);
    await Workmanager().registerPeriodicTask('masarefy-periodic', _task,
        frequency: const Duration(minutes: 15),
        existingWorkPolicy: ExistingWorkPolicy.keep,
        constraints: Constraints(networkType: NetworkType.connected));
  } catch (_) {}
}

Future<void> _initFln() async {
  if (_flnReady) return;
  await _fln.initialize(const InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher')));
  _flnReady = true;
}

/// رسالة من البرنامج: {code, dev, on}
Future<void> notifySetup(String msg) async {
  try {
    final j = jsonDecode(msg) as Map;
    final p = await SharedPreferences.getInstance();
    final code = '${j['code'] ?? ''}', dev = '${j['dev'] ?? ''}';
    final on = j['on'] == true;
    await p.setString('code', code);
    await p.setString('dev', dev);
    await p.setBool('on', on);
    if (on) {
      await _initFln();
      await _fln.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()?.requestNotificationsPermission();
    }
    await checkNew(silent: true); // أول مرة: يعلّم على القديم إنه اتشاف
  } catch (_) {}
}

Uint8List _b64u(String t) {
  t = t.replaceAll('-', '+').replaceAll('_', '/');
  while (t.length % 4 != 0) { t += '='; }
  return base64.decode(t);
}

Future<Map> _unseal(Map raw, String k) async {
  if (raw['app'] != 'masarefy' || raw['enc'] != 1) throw 'bad';
  final ct = _b64u('${raw['ct']}');
  if (ct.length < 17) throw 'bad';
  final key = _b64u(k);
  final algo = key.length == 32 ? AesGcm.with256bits() : AesGcm.with128bits();
  final box = SecretBox(ct.sublist(0, ct.length - 16), nonce: _b64u('${raw['iv']}'), mac: Mac(ct.sublist(ct.length - 16)));
  final pt = await algo.decrypt(box, secretKey: SecretKey(key));
  return jsonDecode(utf8.decode(pt)) as Map;
}

bool _busy = false;
Future<void> checkNew({bool silent = false}) async {
  if (_busy) return;
  _busy = true;
  try {
    final p = await SharedPreferences.getInstance();
    await p.reload();
    final code = p.getString('code') ?? '', dev = p.getString('dev') ?? '';
    final on = p.getBool('on') ?? false;
    final i = code.indexOf('.');
    if (i <= 0) return;
    final topic = code.substring(0, i), key = code.substring(i + 1);
    if (!RegExp(r'^mas[a-z2-7]{21}$').hasMatch(topic)) return;
    final seededKey = 'seeded_$topic', sinceKey = 'since_$topic';
    final seeded = p.getBool(seededKey) ?? false;
    final since = p.getString(sinceKey) ?? 'all';
    final r = await http.get(Uri.parse('https://ntfy.sh/$topic/json?poll=1&since=${Uri.encodeQueryComponent(since)}')).timeout(const Duration(seconds: 25));
    if (r.statusCode != 200) return;
    final seenList = p.getStringList('seen') ?? <String>[];
    final seen = seenList.toSet();
    String? lastId;
    final now = DateTime.now().millisecondsSinceEpoch;
    final news = <List<String>>[];
    for (final line in const LineSplitter().convert(utf8.decode(r.bodyBytes))) {
      if (line.trim().isEmpty) continue;
      Map o;
      try { o = jsonDecode(line) as Map; } catch (_) { continue; }
      if (o['event'] != 'message') continue;
      lastId = '${o['id']}';
      Map body;
      try { body = await _unseal(jsonDecode('${o['message']}') as Map, key); } catch (_) { continue; }
      final logs = body['logs'];
      if (logs is! Map) continue;
      logs.forEach((id, l) {
        final sid = '$id';
        if (l is! Map || seen.contains(sid)) return;
        seen.add(sid); seenList.add(sid);
        if ('${l['d']}' == dev) return;                    // حاجة اتعملت من الموبايل ده نفسه
        final t = l['t'] is num ? (l['t'] as num).toInt() : 0;
        if (now - t > 2 * 86400000) return;                // قديمة
        news.add(['${l['n'] ?? ''}', '${l['x'] ?? ''}', '${l['cn'] ?? ''}']);
      });
    }
    if (lastId != null) await p.setString(sinceKey, lastId);
    if (seenList.length > 3000) seenList.removeRange(0, seenList.length - 3000);
    await p.setStringList('seen', seenList);
    if (!seeded) { await p.setBool(seededKey, true); return; }
    if (silent || !on || news.isEmpty) return;
    await _initFln();
    const det = NotificationDetails(android: AndroidNotificationDetails('masarefy_other', 'الموبايل التاني',
        channelDescription: 'لما الموبايل التاني يضيف أو يعدّل حاجة', importance: Importance.high, priority: Priority.high,
        styleInformation: BigTextStyleInformation('')));
    final show = news.length > 5 ? news.sublist(news.length - 5) : news;
    var nid = (now ~/ 1000) % 100000;
    for (final n in show) {
      final who = n[0].isEmpty ? 'الموبايل التاني' : n[0];
      final where = n[2] == 'ae' ? ' 🇦🇪' : '';
      await _fln.show(nid++, '📲 $who$where — مصاريف البيت', n[1], det);
    }
    if (news.length > 5) {
      await _fln.show(nid++, '📲 مصاريف البيت', 'و${news.length - 5} حاجات تانية — افتح البرنامج تشوفها', det);
    }
  } catch (_) {
  } finally {
    _busy = false;
  }
}
