package com.bunyan.bunyan

import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageInstaller
import android.os.Build
import java.io.File
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/** بيستقبل كود الربط اللي بنيان القديم بيبعته لوحده (bnyapp://link?c=...) */
class MainActivity : FlutterFragmentActivity() {
    private var link: String? = null
    private var ch: MethodChannel? = null
    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)
        link = intent?.dataString
        ch = MethodChannel(engine.dartExecutor.binaryMessenger, "bny/link")
        ch!!.setMethodCallHandler { call, res ->
            when (call.method) {
                "take" -> { val l = link; link = null; res.success(l) }
                "openOld" -> { val i = packageManager.getLaunchIntentForPackage("com.bunyan.furnished"); if (i != null) { startActivity(i); res.success(true) } else res.success(false) }
                "openUrl" -> { try { startActivity(Intent(Intent.ACTION_VIEW, android.net.Uri.parse(call.argument<String>("u")!!)).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)); res.success(true) } catch (e: Exception) { res.success(false) } }
                "waFile" -> res.success(waFile(call.argument<ByteArray>("b")!!, call.argument<String>("name") ?: "contract.pdf", call.argument<String>("phone") ?: "", call.argument<String>("text") ?: ""))
                "hasOld" -> res.success(packageManager.getLaunchIntentForPackage("com.bunyan.furnished") != null)
                "version" -> res.success(try { val pi = packageManager.getPackageInfo(packageName, 0); if (Build.VERSION.SDK_INT >= 28) pi.longVersionCode else @Suppress("DEPRECATION") pi.versionCode.toLong() } catch (e: Exception) { 0L })
                "canInstall" -> res.success(if (Build.VERSION.SDK_INT >= 26) packageManager.canRequestPackageInstalls() else true)
                "installPerm" -> { try { startActivity(Intent(android.provider.Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES, android.net.Uri.parse("package:$packageName"))); res.success(true) } catch (e: Exception) { res.success(false) } }
                "notifOk" -> res.success(androidx.core.app.NotificationManagerCompat.from(this).areNotificationsEnabled())
                "notifSettings" -> { try { startActivity(if (Build.VERSION.SDK_INT >= 26) Intent(android.provider.Settings.ACTION_APP_NOTIFICATION_SETTINGS).putExtra(android.provider.Settings.EXTRA_APP_PACKAGE, packageName) else Intent(android.provider.Settings.ACTION_APPLICATION_DETAILS_SETTINGS, android.net.Uri.parse("package:$packageName"))); res.success(true) } catch (e: Exception) { res.success(false) } }
                "battery" -> res.success(battery(call.argument<Boolean>("force") == true))
                "updStatus" -> { val sp = getSharedPreferences("bny_upd", MODE_PRIVATE); res.success(sp.getString("st", "")) }
                "install" -> { try { install(File(call.argument<String>("path")!!)); res.success(true) } catch (e: Exception) { res.success(false) } }
                else -> res.notImplemented()
            }
        }
    }
    private fun has(p: String) = try { packageManager.getPackageInfo(p, 0); true } catch (e: Exception) { false }

    /** 📤 ملف PDF على شات العميل على طول: واتساب أعمال الأول، ولو مش موجود العادي، ولو مفيش الاتنين شاشة المشاركة */
    private fun waFile(b: ByteArray, name: String, phone: String, text: String): String {
        return try {
            val d = File(cacheDir, "wa"); d.mkdirs()
            val f = File(d, name.replace(Regex("[\\\\/:*?\"<>|]"), "-")); f.writeBytes(b)
            val u = androidx.core.content.FileProvider.getUriForFile(this, "$packageName.wafiles", f)
            fun mk() = Intent(Intent.ACTION_SEND).apply {
                type = "application/pdf"; putExtra(Intent.EXTRA_STREAM, u); putExtra(Intent.EXTRA_TEXT, text)
                clipData = android.content.ClipData.newRawUri(name, u)
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            for ((pkg, r) in listOf("com.whatsapp.w4b" to "w4b", "com.whatsapp" to "wa")) {
                if (!has(pkg)) continue
                try { startActivity(mk().apply { setPackage(pkg); if (phone.isNotEmpty()) putExtra("jid", "$phone@s.whatsapp.net") }); return r } catch (_: Exception) {}
            }
            startActivity(Intent.createChooser(mk(), "ابعت العقد").addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)); "share"
        } catch (e: Exception) { "fail" }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        val d = intent.dataString
        if (d != null) { link = d; ch?.invokeMethod("ping", null) }
    }

    /** أونر/هواوي بيوقفوا المنبهات لو التطبيق تحت توفير البطارية — بنسأل مرة واحدة (true = مسموح خلاص) */
    private fun battery(force: Boolean): Boolean {
        if (Build.VERSION.SDK_INT < 23) return true
        val pm = getSystemService(android.content.Context.POWER_SERVICE) as android.os.PowerManager
        if (pm.isIgnoringBatteryOptimizations(packageName)) return true
        val sp = getSharedPreferences("bny_notif", MODE_PRIVATE)
        if (!force && sp.getBoolean("batAsked", false)) return false
        sp.edit().putBoolean("batAsked", true).apply()
        try { startActivity(Intent(android.provider.Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS, android.net.Uri.parse("package:$packageName"))) } catch (_: Exception) {}
        return false
    }

    /** تحديث لوحده: أول مرة أندرويد بيسأل، وبعد كده بيتسطّب من غير ما تعمل حاجة */
    private fun install(f: File) {
        val pi = packageManager.packageInstaller
        val p = PackageInstaller.SessionParams(PackageInstaller.SessionParams.MODE_FULL_INSTALL)
        p.setAppPackageName(packageName)
        if (Build.VERSION.SDK_INT >= 31) p.setRequireUserAction(PackageInstaller.SessionParams.USER_ACTION_NOT_REQUIRED)
        val id = pi.createSession(p)
        pi.openSession(id).use { s ->
            s.openWrite("app.apk", 0, f.length()).use { out -> f.inputStream().use { it.copyTo(out) }; s.fsync(out) }
            val i = Intent(this, UpdRx::class.java)
            val pend = PendingIntent.getBroadcast(this, 77, i, PendingIntent.FLAG_UPDATE_CURRENT or (if (Build.VERSION.SDK_INT >= 31) PendingIntent.FLAG_MUTABLE else 0))
            s.commit(pend.intentSender)
        }
    }
}

/** بيسمح للواتساب يقرا ملف العقد اللي بنبعته بس */
class WaFiles : androidx.core.content.FileProvider()

class UpdRx : BroadcastReceiver() {
    override fun onReceive(ctx: Context, intent: Intent) {
        val st = intent.getIntExtra(PackageInstaller.EXTRA_STATUS, -999)
        ctx.getSharedPreferences("bny_upd", Context.MODE_PRIVATE).edit().putString("st", "$st ${intent.getStringExtra(PackageInstaller.EXTRA_STATUS_MESSAGE) ?: ""}").apply()
        if (st == PackageInstaller.STATUS_PENDING_USER_ACTION) {
            @Suppress("DEPRECATION") val c = intent.getParcelableExtra<Intent>(Intent.EXTRA_INTENT)
            if (c != null) { c.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK); try { ctx.startActivity(c) } catch (_: Exception) {} }
        }
    }
}

/** أندرويد بيقفل التطبيق وهو بيسطّب النسخة الجديدة — بعد ما يخلص بنفتحه تاني لوحده،
 *  ولو الموبايل منع الفتح من الخلفية بيطلع إشعار «بنيان اتحدّث — دوس تفتحه» */
class Reopen : BroadcastReceiver() {
    override fun onReceive(ctx: Context, intent: Intent) {
        if (intent.action != Intent.ACTION_MY_PACKAGE_REPLACED) return
        val li = ctx.packageManager.getLaunchIntentForPackage(ctx.packageName) ?: return
        li.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
        try { ctx.startActivity(li) } catch (_: Exception) {}
        try {
            val nm = ctx.getSystemService(Context.NOTIFICATION_SERVICE) as android.app.NotificationManager
            if (Build.VERSION.SDK_INT >= 26) nm.createNotificationChannel(android.app.NotificationChannel("bny_upd", "تحديث بنيان", android.app.NotificationManager.IMPORTANCE_HIGH))
            val pi = PendingIntent.getActivity(ctx, 78, li, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
            @Suppress("DEPRECATION") val b = if (Build.VERSION.SDK_INT >= 26) android.app.Notification.Builder(ctx, "bny_upd") else android.app.Notification.Builder(ctx)
            val n = b.setSmallIcon(ctx.applicationInfo.icon).setContentTitle("✅ بنيان اتحدّث").setContentText("دوس هنا تفتحه").setContentIntent(pi).setAutoCancel(true).build()
            nm.notify(78, n)
        } catch (_: Exception) {}
    }
}
