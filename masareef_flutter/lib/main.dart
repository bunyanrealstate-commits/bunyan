// مصاريف البيت — تطبيق Flutter بيفتح شاشة البرنامج من النت.
// أي تعديل بيوصل لوحده أول ما تفتح البرنامج، من غير ما تنزّل أو تثبّت حاجة،
// ومن غير أي صلاحية تثبيت تطبيقات (عشان الموبايل مايعتبرهوش ضار).
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'notify.dart';

const kHome = 'https://bunyanrealstate-commits.github.io/bunyan/masarefy/';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  initNotify(); // 🔔 فحص كل ربع ساعة: لو الموبايل التاني ضاف حاجة يطلع إشعار
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(statusBarColor: Color(0xFFF4F5FB), statusBarIconBrightness: Brightness.dark));
  runApp(const MaterialApp(debugShowCheckedModeBanner: false, title: 'مصاريف البيت', home: Shell()));
}

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> with WidgetsBindingObserver {
  late final WebViewController _c;
  bool _loading = true, _failed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _c = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFFF4F5FB))
      // جسر للنت: طلبات الربط بين الموبايلين بتتبعت من التطبيق نفسه (لمكان التخزين بس)
      ..addJavaScriptChannel('MasHttp', onMessageReceived: (m) => _nativeHttp(m.message))
      // 🔔 البرنامج بيبلّغ التطبيق بكود الربط وهل الإشعارات شغالة على الموبايل ده
      ..addJavaScriptChannel('MasNotify', onMessageReceived: (m) => notifySetup(m.message))
      ..setNavigationDelegate(NavigationDelegate(
        // أمان: الشاشة تفتح صفحة البرنامج بس، أي لينك تاني بيتقفل
        onNavigationRequest: (r) => r.url.startsWith(kHome) ? NavigationDecision.navigate : NavigationDecision.prevent,
        onPageFinished: (_) { if (mounted) setState(() => _loading = false); },
        onWebResourceError: (e) { if (e.isForMainFrame == true && mounted) setState(() { _failed = true; _loading = false; }); },
      ))
      ..loadRequest(Uri.parse(kHome));
  }

  Future<void> _nativeHttp(String msg) async {
    String id = '0';
    try {
      final j = jsonDecode(msg) as Map;
      id = '${j['id']}'.replaceAll(RegExp(r'[^0-9]'), '');
      final u = Uri.parse('${j['url']}');
      if (u.scheme != 'https' || (u.host != 'getpantry.cloud' && u.host != 'ntfy.sh')) throw 'blocked';
      final m = '${j['method']}'.toUpperCase();
      final h = {'Content-Type': u.host == 'ntfy.sh' ? 'text/plain; charset=utf-8' : 'application/json', 'Accept': 'application/json'}; // ntfy.sh بقى بيرفض النشر من صفحات الويب، فالطلب بيعدي من التطبيق نفسه
      final b = j['body'] == null ? null : '${j['body']}';
      final r = m == 'POST'
          ? await http.post(u, headers: h, body: b).timeout(const Duration(seconds: 25))
          : await http.get(u, headers: h).timeout(const Duration(seconds: 25));
      await _c.runJavaScript('__nhDone($id,${r.statusCode},"${base64.encode(r.bodyBytes)}")');
    } catch (e) {
      await _c.runJavaScript('__nhDone($id,0,"")');
    }
  }

  @override
  void dispose() { WidgetsBinding.instance.removeObserver(this); super.dispose(); }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    // لما ترجع للبرنامج: يشوف لو فيه نسخة جديدة ويتحدّث لوحده
    if (s == AppLifecycleState.resumed) {
      _c.runJavaScript('try{checkUpdate&&checkUpdate()}catch(e){}');
      checkNew(silent: true); // إنت فاتح البرنامج وشايف كل حاجة — مفيش داعي لإشعار باللي حصل قبل كده
    }
  }

  void _retry() { setState(() { _failed = false; _loading = true; }); _c.loadRequest(Uri.parse(kHome)); }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        // زرار الرجوع: يقفل الشاشة المفتوحة جوه البرنامج، ولو مفيش يخرج
        if (await _c.canGoBack()) { await _c.goBack(); } else { SystemNavigator.pop(); }
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFF4F5FB),
        body: SafeArea(
          child: Stack(children: [
            WebViewWidget(controller: _c),
            if (_loading) const Center(child: CircularProgressIndicator(color: Color(0xFF5B4BDB))),
            if (_failed) Container(
              color: const Color(0xFFF4F5FB),
              alignment: Alignment.center,
              padding: const EdgeInsets.all(24),
              child: Directionality(textDirection: TextDirection.rtl, child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Text('📶', style: TextStyle(fontSize: 44)),
                const SizedBox(height: 8),
                const Text('محتاج نت أول مرة تفتح البرنامج', textAlign: TextAlign.center, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                const Text('شغّل النت ودوس «جرب تاني». بعد أول مرة هيشتغل من غير نت.', textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: Color(0xFF7B809D))),
                const SizedBox(height: 14),
                FilledButton(onPressed: _retry, style: FilledButton.styleFrom(backgroundColor: const Color(0xFF5B4BDB)), child: const Text('جرب تاني')),
              ])),
            ),
          ]),
        ),
      ),
    );
  }
}
