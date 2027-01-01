package com.bunyan.maktabati

import android.annotation.SuppressLint
import android.content.Intent
import android.net.Uri
import android.webkit.CookieManager
import android.webkit.WebResourceRequest
import android.webkit.WebView
import android.webkit.WebViewClient
import android.widget.Toast
import androidx.activity.compose.BackHandler
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.ui.viewinterop.AndroidView
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import org.json.JSONObject
import java.io.File
import java.net.HttpURLConnection
import java.net.URL

/** بينزّل الملف اللي المستخدم داس عليه في الصفحة، بنفس دخوله هو على الموقع */
private suspend fun grabPdf(u: String, ua: String, ref: String, to: File, prog: (Float) -> Unit) = withContext(Dispatchers.IO) {
    var url = u; var n = 0
    var c: HttpURLConnection
    while (true) {
        if (url.startsWith("http://")) url = "https://" + url.removePrefix("http://")
        c = URL(url).openConnection() as HttpURLConnection
        c.connectTimeout = 20000; c.readTimeout = 60000; c.instanceFollowRedirects = false
        c.setRequestProperty("User-Agent", ua); if (ref.startsWith("https://")) c.setRequestProperty("Referer", ref)
        CookieManager.getInstance().getCookie(url)?.let { c.setRequestProperty("Cookie", it) }
        if (c.responseCode in 300..399 && n < 8) { url = URL(URL(url), c.getHeaderField("Location")).toString(); c.disconnect(); n++; continue }
        break
    }
    if (c.responseCode >= 400) throw Exception("HTTP ${c.responseCode}")
    val total = c.contentLengthLong; val tmp = File(to.path + ".web"); var got = 0L; var last = 0L
    c.inputStream.use { i -> tmp.outputStream().use { o ->
        val buf = ByteArray(128 * 1024)
        while (true) { val k = i.read(buf); if (k < 0) break; o.write(buf, 0, k); got += k
            if (total > 0 && got - last > 200_000) { last = got; val p = got.toFloat() / total; withContext(Dispatchers.Main) { prog(p.coerceIn(0f, 0.99f)) } } }
    } }
    val head = tmp.inputStream().use { i -> val h = ByteArray(1024); val k = i.read(h); if (k > 0) String(h, 0, k, Charsets.ISO_8859_1) else "" }
    if (!head.contains("%PDF")) { tmp.delete(); throw Exception("notpdf") }
    if (!tmp.renameTo(to)) { tmp.copyTo(to, true); tmp.delete() }
}

/** صفحة الكتاب جوه التطبيق: تدوس PDF فيها فينزل على طول في مكتبتك */
@SuppressLint("SetJavaScriptEnabled")
@Composable
fun WebGrab(b: JSONObject) {
    val ctx = LocalContext.current
    val id = b.optString("id")
    val start = remember(id) { b.optString("web").ifEmpty { b.optJSONArray("iaff")?.optString(0) ?: "" } }
    var view by remember { mutableStateOf<WebView?>(null) }
    var pct by remember { mutableStateOf<Float?>(null) }
    fun toast(s: String) = Toast.makeText(ctx.applicationContext, s, Toast.LENGTH_LONG).show()
    fun grab(u: String) {
        if (pct != null) return
        val path = (Uri.parse(u).path ?: "").lowercase()
        if (!u.startsWith("http")) { toast("⚠️ الملف ده مش بينزل من هنا — جرّب «المتصفح»"); return }
        if (path.endsWith(".epub") || path.endsWith(".kfx")) { toast("اختار PDF مش النوع ده 🙏"); return }
        pct = 0f
        val ua = view?.settings?.userAgentString ?: "Maktabati"; val ref = view?.url ?: ""
        Lib.bg.launch {
            try {
                grabPdf(u, ua, ref, File(Lib.dir, "books/$id.pdf")) { pct = it }
                withContext(Dispatchers.IO) { cover(b) }
                b.remove("derr"); Lib.save(); toast("✅ «${b.optString("t")}» نزل في مكتبتك"); Dl.web = null
            } catch (e: Exception) {
                toast(if (e.message == "notpdf") "🔑 سجّل دخول في الصفحة الأول، وبعدها دوس PDF تاني" else "⚠️ التحميل وقف — جرّب تاني (${e.message?.take(40)})")
            } finally { pct = null }
        }
    }
    BackHandler { if (view?.canGoBack() == true) view?.goBack() else Dl.web = null }
    DisposableEffect(id) { onDispose { view?.destroy(); view = null } }
    Column(Modifier.fillMaxSize().background(Paper).statusBarsPadding().navigationBarsPadding().imePadding()) {
        Row(Modifier.fillMaxWidth().padding(horizontal = 8.dp, vertical = 6.dp), verticalAlignment = Alignment.CenterVertically) {
            IconBtn("✕") { Dl.web = null }
            Text(b.optString("t"), Modifier.weight(1f).padding(horizontal = 10.dp), fontWeight = FontWeight.Bold, fontSize = 15.sp, maxLines = 1, color = Ink)
            TextButton({
                Lib.cfg.put("webWait", id); Lib.save()
                try { ctx.startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(start)).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)); toast("نزّل الـPDF، وبعدها ارجع ودوس «📄 من موبايلي» واختاره") } catch (_: Exception) {}
            }) { Text("المتصفح", fontSize = 13.sp) }
        }
        val p = pct
        if (p != null) { LinearProgressIndicator(progress = { p }, Modifier.fillMaxWidth(), color = Green); Text("⬇️ بنزّل الكتاب… ${(p * 100).toInt()}%", Modifier.padding(10.dp), color = Ink, fontWeight = FontWeight.Bold) }
        else Text(if (start.contains("safahat.org")) "سجّل دخول مرة واحدة بس، وبعدها دوس على PDF وهينزل هنا لوحده" else "دوس على تحميل PDF في الصفحة وهينزل هنا لوحده",
            Modifier.fillMaxWidth().background(soft(0xFFE8F3EE)).padding(10.dp), color = Green, fontWeight = FontWeight.Bold, fontSize = 14.sp)
        AndroidView(modifier = Modifier.weight(1f).fillMaxWidth(), factory = { c ->
            WebView(c).apply {
                settings.javaScriptEnabled = true; settings.domStorageEnabled = true
                settings.allowFileAccess = false; settings.allowContentAccess = false
                settings.builtInZoomControls = true; settings.displayZoomControls = false
                webViewClient = object : WebViewClient() {
                    override fun shouldOverrideUrlLoading(v: WebView, r: WebResourceRequest): Boolean {
                        val s = r.url.scheme ?: ""
                        if (s != "https" && s != "http") return true
                        if ((r.url.path ?: "").lowercase().endsWith(".pdf")) { grab(r.url.toString()); return true }
                        return false
                    }
                }
                setDownloadListener { u, _, _, _, _ -> grab(u) }
                view = this
                loadUrl(start)
            }
        })
    }
}
