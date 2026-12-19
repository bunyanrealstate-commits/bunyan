package com.osama.masarefy

import android.content.Intent
import android.net.Uri
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * مفيش أي صلاحية لتثبيت تطبيقات ولا تنزيل ملفات APK من جوه البرنامج.
 * لما يبقى فيه نسخة جديدة، البرنامج بيقولك بس، والتنزيل بيتم من المتصفح وانت اللي بتثبت.
 */
class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)
        MethodChannel(engine.dartExecutor.binaryMessenger, "mas/upd").setMethodCallHandler { call, res ->
            when (call.method) {
                "version" -> res.success(try { val pi = packageManager.getPackageInfo(packageName, 0); if (Build.VERSION.SDK_INT >= 28) pi.longVersionCode else @Suppress("DEPRECATION") pi.versionCode.toLong() } catch (e: Exception) { 0L })
                "openUrl" -> {
                    val u = call.argument<String>("u") ?: ""
                    // نفتح بس لينك التحديث بتاعنا، مفيش أي لينك تاني
                    if (!u.startsWith("https://raw.githubusercontent.com/bunyanrealstate-commits/bunyan/apk-masareef/")) { res.success(false) }
                    else { try { startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(u)).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)); res.success(true) } catch (e: Exception) { res.success(false) } }
                }
                else -> res.notImplemented()
            }
        }
    }
}
