// 🔔 إشعارات «مصاريف البيت»: الشغل كله في خدمة أندرويد (android_overrides/Watch.kt)
// بتفضل شغالة والبرنامج مقفول. الملف ده بس بيوصّل بينها وبين الشاشة.
import 'dart:convert';
import 'package:flutter/services.dart';

const _ch = MethodChannel('masarefy/watch');

/// onNews: وصلت حاجة من الموبايل التاني، خلي الشاشة تتزامن فوراً
void initNotify(void Function() onNews) {
  _ch.setMethodCallHandler((c) async { if (c.method == 'news') onNews(); });
}

/// رسالة من البرنامج: {code, dev, on} أو {act:'autostart'}
Future<void> notifySetup(String msg) async {
  try {
    final j = jsonDecode(msg) as Map;
    if (j['act'] == 'autostart') { await _ch.invokeMethod('autostart'); return; }
    await _ch.invokeMethod('setup', {'code': '${j['code'] ?? ''}', 'dev': '${j['dev'] ?? ''}', 'on': j['on'] == true});
  } catch (_) {}
}
