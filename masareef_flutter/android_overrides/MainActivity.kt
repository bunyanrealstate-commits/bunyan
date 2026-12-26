package com.osama.masarefy

import android.annotation.SuppressLint
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var news: (() -> Unit)? = null

    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)
        val ch = MethodChannel(engine.dartExecutor.binaryMessenger, "masarefy/watch")
        ch.setMethodCallHandler { call, res ->
            when (call.method) {
                "setup" -> { setup(call.argument<String>("code") ?: "", call.argument<String>("dev") ?: "", call.argument<Boolean>("on") == true); res.success(null) }
                "autostart" -> { openAutostart(); res.success(null) }
                else -> res.notImplemented()
            }
        }
        news = { runOnUiThread { ch.invokeMethod("news", null) } }
        Core.onNews = news
    }

    override fun cleanUpFlutterEngine(engine: FlutterEngine) {
        if (Core.onNews === news) Core.onNews = null
        super.cleanUpFlutterEngine(engine)
    }

    override fun onResume() { super.onResume(); Core.foreground = true }
    override fun onPause() { Core.foreground = false; super.onPause() }

    private fun setup(code: String, dev: String, on: Boolean) {
        val p = Core.prefs(this)
        val changed = p.getString("code", "") != code || p.getString("dev", "") != dev
        p.edit().putString("code", code).putString("dev", dev).putBoolean("on", on).commit()
        if (changed) stopService(Intent(this, WatchService::class.java))
        Core.apply(this)
        if (!Core.enabled(this)) return
        if (Build.VERSION.SDK_INT >= 33 && checkSelfPermission("android.permission.POST_NOTIFICATIONS") != PackageManager.PERMISSION_GRANTED)
            requestPermissions(arrayOf("android.permission.POST_NOTIFICATIONS"), 31)
        else askBattery()
    }

    override fun onRequestPermissionsResult(code: Int, perms: Array<out String>, grants: IntArray) {
        super.onRequestPermissionsResult(code, perms, grants)
        if (code == 31) { Core.apply(this); askBattery() }
    }

    /** «اسمح للبرنامج يشتغل من غير ما البطارية توقفه» — بالكتير مرة كل يوم */
    @SuppressLint("BatteryLife")
    private fun askBattery() {
        if (Build.VERSION.SDK_INT < 23) return
        if ((getSystemService(Context.POWER_SERVICE) as PowerManager).isIgnoringBatteryOptimizations(packageName)) return
        val p = Core.prefs(this); val now = System.currentTimeMillis()
        if (now - p.getLong("askedBattery", 0L) < 86400000L) return
        p.edit().putLong("askedBattery", now).apply()
        try { startActivity(Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS, Uri.parse("package:$packageName"))) } catch (e: Exception) {}
    }

    /** شاشة «التشغيل التلقائي» في هونر/هواوي، ولو مش موجودة يفتح صفحة التطبيق في الإعدادات */
    private fun openAutostart() {
        val tries = listOf(
            "com.hihonor.systemmanager" to "com.hihonor.systemmanager.startupmgr.ui.StartupNormalAppListActivity",
            "com.hihonor.systemmanager" to "com.hihonor.systemmanager.appcontrol.activity.StartupAppControlActivity",
            "com.huawei.systemmanager" to "com.huawei.systemmanager.startupmgr.ui.StartupNormalAppListActivity",
            "com.huawei.systemmanager" to "com.huawei.systemmanager.appcontrol.activity.StartupAppControlActivity")
        for ((pk, cl) in tries) try { startActivity(Intent().setComponent(ComponentName(pk, cl))); return } catch (e: Exception) {}
        try { startActivity(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:$packageName"))) } catch (e: Exception) {}
    }
}
