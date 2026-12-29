/// التواصل مع أندرويد: كود الربط اللي بنيان القديم بيبعته لوحده، وفتح بنيان القديم
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'store.dart';
import 'js.dart';

class Native {
  static const _ch = MethodChannel('bny/link');
  static bool _inited = false;

  static void init() {
    if (_inited || kIsWeb) return; _inited = true;
    _ch.setMethodCallHandler((c) async { if (c.method == 'ping') await takeLink(); return null; });
  }

  /// لو بنيان القديم بعت كود ربط: نربط ونحمّل كل البيانات من غير ما تعمل حاجة
  static Future<bool> takeLink() async {
    if (kIsWeb) return false;
    try {
      final l = await _ch.invokeMethod<String>('take');
      if (l == null || !l.contains('c=')) return false;
      final code = Uri.parse(l).queryParameters['c'] ?? '';
      final to = Store.I.linkRepo(code); if (to == null) return false;
      // 🔒 ثغرة اتقفلت: أي لينك bnyapp من بره كان يقدر يحوّل بياناتك لمكان تاني من غير ما تحس
      final from = str(Store.I.cfg['repo']);
      if (Store.I.linked && from.isNotEmpty && from != to) {
        final ok = await Store.I.onConfirmLink?.call(from, to) ?? false;
        if (!ok) return false;
      }
      if (!Store.I.link(code)) return false;
      await Store.I.sync();
      Store.I.S['flutLinked'] = DateTime.now().millisecondsSinceEpoch;
      await Store.I.save();
      Store.I.sync();
      return true;
    } catch (_) { return false; }
  }

  /// فتح لينك (واتساب مثلاً) في التطبيق المناسب
  static Future<bool> openUrl(String u) async { if (kIsWeb) return false; try { return await _ch.invokeMethod<bool>('openUrl', {'u': u}) ?? false; } catch (_) { return false; } }

  /// 📤 ملف PDF على واتساب (أعمال الأول) لشات الرقم على طول. بيرجّع w4b / wa / share أو fail
  static Future<String> waFile(Uint8List b, String name, String phone, String text) async { if (kIsWeb) return 'fail'; try { return await _ch.invokeMethod<String>('waFile', {'b': b, 'name': name, 'phone': phone, 'text': text}) ?? 'fail'; } catch (_) { return 'fail'; } }

  static Future<bool> openOld() async { try { return await _ch.invokeMethod<bool>('openOld') ?? false; } catch (_) { return false; } }
}
