import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'core/store.dart';
import 'ui/theme.dart';
import 'ui/shell.dart';
import 'ui/lock.dart';
import 'ui/i18n.dart';

final bnyMsg = GlobalKey<ScaffoldMessengerState>();
final bnyNav = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Store.I.init();
  // 🔒 تأكيد قبل ما لينك من بره يغيّر مكان البيانات (وبالبصمة لو القفل شغال)
  Store.I.onConfirmLink = (from, to) async {
    final c = bnyNav.currentContext; if (c == null) return false;
    final ok = await showDialog<bool>(context: c, barrierDismissible: false, builder: (d) => Directionality(textDirection: Tr.dir, child: AlertDialog(
      title: Text(Tr.t('⚠️ لينك ربط جديد')),
      content: Text('${Tr.t('فيه لينك بيحاول يغيّر مكان بيانات بنيان:')}\n\n${Tr.t('من')}: $from\n${Tr.t('إلى')}: $to\n\n${Tr.t('لو انت مش اللي طالب ده دوس «ارفض» — ممكن يكون حد بيحاول ياخد بياناتك.')}'),
      actions: [FilledButton(onPressed: () => Navigator.pop(d, false), child: Text(Tr.t('ارفض'))), TextButton(onPressed: () => Navigator.pop(d, true), child: Text(Tr.t('أيوه أنا')))],
    )));
    if (ok != true) return false;
    if (AppLock.on) return await AppLock.finger(Tr.t('أكّد إنك انت'), true) == true;
    return true;
  };
  Store.I.onMsg = (m) => bnyMsg.currentState?.showSnackBar(SnackBar(content: Text(m), duration: const Duration(seconds: 3)));
  runApp(const BunyanApp());
}

class BunyanApp extends StatelessWidget {
  const BunyanApp({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: Store.I, builder: (_, __) => MaterialApp(
        title: 'بنيان',
        scaffoldMessengerKey: bnyMsg,
        navigatorKey: bnyNav,
        debugShowCheckedModeBanner: false,
        theme: bunyanTheme(),
        locale: Locale(Tr.lang),
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: const [GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate, GlobalCupertinoLocalizations.delegate],
        // خط الموبايل لو مكبّر من الإعدادات ميبوّظش الشاشات: أقصى تكبير 1.0
        builder: (ctx, child) { final mq = MediaQuery.of(ctx); return MediaQuery(data: mq.copyWith(textScaler: mq.textScaler.clamp(minScaleFactor: .85, maxScaleFactor: 1.0)), child: child!); },
        home: const LockGate(child: Shell()),
      ));
}
