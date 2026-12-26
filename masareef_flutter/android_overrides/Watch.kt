// 🔔 إشعارات «مصاريف البيت» الفورية: خدمة شغالة طول الوقت (حتى والبرنامج مقفول) سايبة خط مفتوح
// مع مكان الربط، وأول ما الموبايل التاني يعمل حاجة يطلع إشعار في ثواني.
// لو الموبايل وقّفها: فحص كل ربع ساعة بيرجّعها، وكمان بتقوم لوحدها بعد إعادة تشغيل الموبايل.
package com.osama.masarefy

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.app.job.JobInfo
import android.app.job.JobParameters
import android.app.job.JobScheduler
import android.app.job.JobService
import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.content.pm.ServiceInfo
import android.net.ConnectivityManager
import android.net.Network
import android.os.Build
import android.os.IBinder
import android.os.PowerManager
import android.os.SystemClock
import android.util.Base64
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL
import java.net.URLEncoder
import javax.crypto.Cipher
import javax.crypto.spec.GCMParameterSpec
import javax.crypto.spec.SecretKeySpec

object Core {
    const val CH_NEWS = "masarefy_other"
    const val CH_WATCH = "masarefy_watch"
    private val TOPIC = Regex("^mas[a-z2-7]{21}$")
    internal var base = "https://ntfy.sh/"
    @Volatile var foreground = false
    /** آخر مرة الخط المفتوح جاب أي حاجة (عشان الفحص الاحتياطي مايشتغلش على الفاضي) */
    @Volatile var lastAlive = 0L
    @Volatile var onNews: (() -> Unit)? = null

    fun prefs(c: Context): SharedPreferences = c.getSharedPreferences("masarefy_watch", Context.MODE_PRIVATE)
    fun topic(c: Context): String {
        val t = (prefs(c).getString("code", "") ?: "").substringBefore('.', "")
        return if (TOPIC.matches(t)) t else ""
    }
    private fun key(c: Context) = (prefs(c).getString("code", "") ?: "").substringAfter('.', "")
    fun seeded(c: Context) = prefs(c).getBoolean("seeded_" + topic(c), false)
    fun enabled(c: Context) = prefs(c).getBoolean("on", false) && topic(c).isNotEmpty()

    private fun unseal(message: String, k: String): JSONObject {
        val raw = JSONObject(message)
        require(raw.optString("app") == "masarefy" && raw.optInt("enc") == 1)
        val f = Base64.URL_SAFE or Base64.NO_PADDING or Base64.NO_WRAP
        val cipher = Cipher.getInstance("AES/GCM/NoPadding")
        cipher.init(Cipher.DECRYPT_MODE, SecretKeySpec(Base64.decode(k, f), "AES"), GCMParameterSpec(128, Base64.decode(raw.getString("iv"), f)))
        return JSONObject(String(cipher.doFinal(Base64.decode(raw.getString("ct"), f)), Charsets.UTF_8))
    }

    /** سطر واحد من السيرفر. quiet = علّم عليه إنه اتشاف من غير إشعار */
    @Synchronized
    fun handle(c: Context, line: String, forTopic: String, quiet: Boolean) {
        if (line.isBlank() || topic(c) != forTopic) return
        val o = try { JSONObject(line) } catch (e: Exception) { return }
        if (o.optString("event") != "message") return
        val p = prefs(c)
        val body = try { unseal(o.optString("message"), key(c)) } catch (e: Exception) { null }
        val logs = body?.optJSONObject("logs")
        val order = (p.getString("seen", "") ?: "").split(',').filter { it.isNotEmpty() }.toMutableList()
        val seen = order.toHashSet()
        val fresh = ArrayList<Pair<String, JSONObject>>()
        if (logs != null) for (id in logs.keys()) {
            val l = logs.optJSONObject(id) ?: continue
            if (id.contains(',') || !seen.add(id)) continue
            order.add(id)
            if (l.optString("d") == p.getString("dev", "")) continue          // اتعملت من الموبايل ده نفسه
            val age = System.currentTimeMillis() - l.optLong("t")
            if (age > 2 * 86400000L) continue                                  // قديمة
            if (foreground && age > 90000L) continue                           // البرنامج مفتوح قدامه وشايفها
            fresh.add(id to l)
        }
        val keep = if (order.size > 4000) order.subList(order.size - 4000, order.size) else order
        val ed = p.edit().putString("seen", keep.joinToString(","))
        val mid = o.optString("id")
        if (mid.isNotEmpty()) ed.putString("since_$forTopic", mid)
        ed.commit()
        if (quiet) return
        fresh.sortBy { it.second.optLong("t") }
        for ((id, l) in fresh.takeLast(8)) notifyNews(c, id, l)
        if (body != null && foreground) onNews?.invoke()
    }

    private fun open(url: String, readMs: Int): HttpURLConnection {
        val h = URL(url).openConnection() as HttpURLConnection
        h.connectTimeout = 20000; h.readTimeout = readMs; h.useCaches = false
        h.setRequestProperty("Accept-Encoding", "identity")   // من غير ضغط، عشان السطر يوصل أول ما يتبعت
        return h
    }

    /** فحص مرة واحدة. أول مرة خالص بيعلّم على القديم من غير إشعارات */
    fun poll(c: Context, hold: (HttpURLConnection) -> Unit = {}) {
        val t = topic(c); if (t.isEmpty()) return
        val p = prefs(c)
        val seeded = p.getBoolean("seeded_$t", false)
        val since = p.getString("since_$t", null) ?: "all"
        val h = open(base + "$t/json?poll=1&since=" + URLEncoder.encode(since, "UTF-8"), 25000)
        hold(h)
        try {
            if (h.responseCode != 200) throw java.io.IOException("http " + h.responseCode)
            h.inputStream.bufferedReader(Charsets.UTF_8).forEachLine { handle(c, it, t, !seeded) }
            if (!seeded) p.edit().putBoolean("seeded_$t", true).commit()
        } finally { h.disconnect() }
    }

    /** خط مفتوح: بيستنى الجديد لحد ما الخط يقطع */
    fun stream(c: Context, hold: (HttpURLConnection) -> Unit, busy: (Boolean) -> Unit) {
        val t = topic(c); if (t.isEmpty()) return
        val since = prefs(c).getString("since_$t", null) ?: (System.currentTimeMillis() / 1000 - 60).toString()
        val h = open(base + "$t/json?since=" + URLEncoder.encode(since, "UTF-8"), 150000) // السيرفر بيبعت نبضة كل شوية
        hold(h)
        try {
            if (h.responseCode != 200) throw java.io.IOException("http " + h.responseCode)
            val r = h.inputStream.bufferedReader(Charsets.UTF_8)
            while (true) {
                val line = r.readLine() ?: break
                lastAlive = SystemClock.elapsedRealtime()
                // النبضات مابتصحّيش المعالج: بيصحى بس لما توصل حركة بجد
                if (line.contains("\"event\":\"message\"")) { busy(true); try { handle(c, line, t, false) } finally { busy(false) } } else busy(false)
            }
        } finally { h.disconnect() }
    }

    fun channels(c: Context) {
        if (Build.VERSION.SDK_INT < 26) return
        val nm = c.getSystemService(NotificationManager::class.java)
        nm.createNotificationChannel(NotificationChannel(CH_NEWS, "الموبايل التاني", NotificationManager.IMPORTANCE_HIGH).apply { description = "لما الموبايل التاني يضيف أو يعدّل حاجة" })
        nm.createNotificationChannel(NotificationChannel(CH_WATCH, "متابعة الحركات", NotificationManager.IMPORTANCE_MIN).apply { description = "إشعار صامت بيخلي الإشعارات توصل والبرنامج مقفول"; setShowBadge(false) })
    }

    @Suppress("DEPRECATION")
    fun builder(c: Context, ch: String): Notification.Builder {
        val b = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(c, ch) else Notification.Builder(c)
        val i = Intent(c, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
        val fl = PendingIntent.FLAG_UPDATE_CURRENT or (if (Build.VERSION.SDK_INT >= 23) PendingIntent.FLAG_IMMUTABLE else 0)
        return b.setSmallIcon(R.drawable.ic_note).setColor(0xFF5B4BDB.toInt()).setContentIntent(PendingIntent.getActivity(c, 0, i, fl))
    }

    @Suppress("DEPRECATION")
    private fun notifyNews(c: Context, id: String, l: JSONObject) {
        channels(c)
        val who = l.optString("n").ifEmpty { "الموبايل التاني" }
        val where = if (l.optString("cn") == "ae") " 🇦🇪" else ""
        val x = l.optString("x")
        val n = builder(c, CH_NEWS).setContentTitle("$who$where — مصاريف البيت").setContentText(x)
            .setStyle(Notification.BigTextStyle().bigText(x)).setAutoCancel(true)
            .setWhen(l.optLong("t")).setShowWhen(true)
            .setPriority(Notification.PRIORITY_HIGH).setDefaults(Notification.DEFAULT_ALL).build()
        // الرقم من رقم الحركة نفسها، فنفس الحركة مايطلعلهاش إشعارين
        try { (c.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager).notify(id.hashCode() or 0x40000000, n) } catch (e: Exception) {}
    }

    /** يشغّل الخدمة والفحص الاحتياطي، أو يقفلهم لو الإشعارات مقفولة */
    fun apply(c: Context) {
        val js = c.getSystemService(Context.JOB_SCHEDULER_SERVICE) as JobScheduler
        val i = Intent(c, WatchService::class.java)
        if (!enabled(c)) { js.cancel(7); c.stopService(i); return }
        if (js.allPendingJobs.none { it.id == 7 }) js.schedule(
            JobInfo.Builder(7, ComponentName(c, CheckJob::class.java)).setPeriodic(15 * 60000L)
                .setRequiredNetworkType(JobInfo.NETWORK_TYPE_ANY).setPersisted(true).build())
        try { if (Build.VERSION.SDK_INT >= 26) c.startForegroundService(i) else c.startService(i) } catch (e: Exception) {}
    }
}

class WatchService : Service() {
    @Volatile private var running = false
    @Volatile private var conn: HttpURLConnection? = null
    private var worker: Thread? = null
    private var gen = 0
    private var netCb: ConnectivityManager.NetworkCallback? = null
    private val lock = Object()

    override fun onBind(i: Intent?): IBinder? = null

    override fun onStartCommand(i: Intent?, flags: Int, startId: Int): Int {
        Core.channels(this)
        val n = Core.builder(this, Core.CH_WATCH).setContentTitle("مصاريف البيت شغال").setContentText("هيوصلك إشعار أول ما يتسجل جديد").setOngoing(true).build()
        try {
            if (Build.VERSION.SDK_INT >= 34) startForeground(1, n, ServiceInfo.FOREGROUND_SERVICE_TYPE_REMOTE_MESSAGING) else startForeground(1, n)
        } catch (e: Exception) { stopSelf(); return START_NOT_STICKY }
        if (!Core.enabled(this)) { stopSelf(); return START_NOT_STICKY }
        if (!running) {
            running = true
            val cm = getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
            if (Build.VERSION.SDK_INT >= 24) netCb = object : ConnectivityManager.NetworkCallback() {
                private var last: Network? = cm.activeNetwork       // null لو بدأنا من غير نت، فأول ما يرجع يتصل فوراً
                override fun onAvailable(net: Network) { if (net != last) kick(); last = net }   // النت رجع أو اتبدّل: افتح خط جديد
                override fun onLost(net: Network) { last = null }
            }.also { try { cm.registerDefaultNetworkCallback(it) } catch (e: Exception) { netCb = null } }
            worker = Thread({ loop() }, "masarefy-watch").also { it.start() }
        } else if (i?.getBooleanExtra("restart", false) == true) kick()
        return START_STICKY
    }

    private fun kick() {
        synchronized(lock) { gen++; lock.notifyAll() }
        val h = conn
        if (h != null) Thread { try { h.disconnect() } catch (e: Exception) {} }.start()
    }

    private fun hold(h: HttpURLConnection) { if (!running) throw java.io.IOException("stopped"); conn = h }

    @Suppress("DEPRECATION")
    private fun online(): Boolean = Build.VERSION.SDK_INT < 24 || netCb == null ||
        (getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager).activeNetwork != null

    private fun loop() {
        val wl = (getSystemService(Context.POWER_SERVICE) as PowerManager).newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "masarefy:watch")
        wl.setReferenceCounted(false)
        var wait = 5000L
        while (running) {
            val g = synchronized(lock) { gen }
            val t0 = SystemClock.elapsedRealtime()
            val net = online()
            if (net) try {
                wl.acquire(30000L)                                   // وقت فتح الخط بس
                if (!Core.seeded(this)) Core.poll(this) { hold(it) }
                Core.stream(this, { hold(it) }) { busy -> if (busy) wl.acquire(15000L) else if (wl.isHeld) wl.release() }
            } catch (e: Exception) {
            } finally { conn = null; if (wl.isHeld) wl.release() }
            if (SystemClock.elapsedRealtime() - t0 > 60000L) wait = 5000L
            synchronized(lock) {
                if (running && gen == g) {
                    // مفيش نت: يستنى لحد ما يرجع بدل ما يجرب كل شوية
                    try { lock.wait(if (net) wait else 1800000L) } catch (e: InterruptedException) {}
                    wait = minOf(wait * 2, 600000L)
                }
                if (gen != g) wait = 5000L
            }
        }
        if (wl.isHeld) wl.release()
    }

    override fun onDestroy() {
        running = false
        netCb?.let { try { (getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager).unregisterNetworkCallback(it) } catch (e: Exception) {} }
        kick()
        super.onDestroy()
    }
}

/** احتياطي: كل ربع ساعة يفحص ويقوّم الخدمة لو الموبايل كان وقّفها */
class CheckJob : JobService() {
    override fun onStartJob(p: JobParameters): Boolean {
        if (!Core.enabled(this)) return false
        if (Core.lastAlive > 0 && SystemClock.elapsedRealtime() - Core.lastAlive < 300000L) return false   // الخط شغال، مفيش داعي
        Thread {
            try { Core.poll(this) } catch (e: Exception) {}
            Core.apply(this)
            jobFinished(p, false)
        }.start()
        return true
    }
    override fun onStopJob(p: JobParameters) = false
}

/** بعد إعادة تشغيل الموبايل أو تحديث التطبيق */
class BootReceiver : BroadcastReceiver() {
    override fun onReceive(c: Context, i: Intent) {
        if (i.action == Intent.ACTION_BOOT_COMPLETED || i.action == Intent.ACTION_MY_PACKAGE_REPLACED) Core.apply(c)
    }
}
