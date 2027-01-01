package com.bunyan.maktabati

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.selection.SelectionContainer
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import kotlinx.coroutines.Deferred
import kotlinx.coroutines.async
import kotlinx.coroutines.delay
import org.json.JSONObject
import java.io.File

/** 🌐 ترجمة الكتب للعربي: كل صفحة بتتترجم أول مرة بـGemini وبتتحفظ على الموبايل */
object Trans {
    private const val PROMPT = "دي صورة صفحة من كتاب. ترجم كل كلام الصفحة للعربي الفصيح السهل الواضح، ترجمة كاملة ودقيقة بالترتيب، من غير اختصار ولا شرح ولا رأي. " +
        "حافظ على العناوين والفقرات والنقط، وسيب الأرقام زي ما هي. المصطلح المهم اكتب جنبه الأصل بالإنجليزي بين قوسين أول مرة بس. لو فيه جدول أو رسم ترجم الكلام اللي فيه. " +
        "متكتبش رقم الصفحة ولا العنوان المتكرر فوق. لو الصفحة مفيهاش كلام اكتب: (صفحة من غير كلام). رجّع الترجمة بس."
    private val jobs = HashMap<String, Deferred<String?>>()

    fun isEn(b: JSONObject) = b.optString("lg") == "en"
    /** الكتب الإنجليزي بتتفتح مترجمة لوحدها، وأي كتاب تاني لما تشغّلها */
    fun on(b: JSONObject) = if (b.has("tr")) b.optBoolean("tr") else isEn(b)
    private fun file(b: JSONObject, p: Int) = File(Lib.dir, "tts/${b.optString("id")}_tr_$p.txt")
    fun cached(b: JSONObject, p: Int): String? = file(b, p).let { if (it.exists()) it.readText().ifBlank { null } else null }

    suspend fun page(doc: Doc, b: JSONObject, p: Int): String? {
        cached(b, p)?.let { return it }
        val f = file(b, p); val k = f.name
        val d = jobs[k] ?: Lib.bg.async {
            try {
                val t = Net.gemini(PROMPT, doc.render(p, 1500))?.replace(Regex("[*#`]"), "")?.trim()
                if (t.isNullOrEmpty()) null else { f.writeText(t); t }
            } catch (_: Exception) { null } finally { jobs.remove(k) }
        }.also { jobs[k] = it }
        return d.await()
    }
}

@Composable
fun TransPage(doc: Doc, b: JSONObject, p: Int, current: Boolean, night: Boolean) {
    var txt by remember(p) { mutableStateOf(Trans.cached(b, p)) }
    var fail by remember(p) { mutableStateOf(false) }
    var again by remember(p) { mutableIntStateOf(0) }
    var size by remember { mutableIntStateOf(Lib.cfg.optInt("trSize", 18)) }
    LaunchedEffect(p, current, again) {
        if (txt != null) return@LaunchedEffect
        fail = false
        delay(if (current) 300L else 2500L)
        val t = Trans.page(doc, b, p)
        if (t == null) fail = true else txt = t
    }
    val ink = if (night) Color(0xFFEDE6D8) else Color(0xFF1D2733)
    val mut = if (night) Color(0xFFB0A590) else Color(0xFF7A6A55)
    Column(Modifier.fillMaxSize().padding(horizontal = 6.dp).clip(RoundedCornerShape(8.dp)).background(if (night) Color(0xFF242424) else Color(0xFFFFFDF8))
        .verticalScroll(rememberScrollState()).padding(horizontal = 18.dp, vertical = 12.dp)) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            Text("🌐 ترجمة صفحة $p", Modifier.weight(1f), fontSize = 12.sp, fontWeight = FontWeight.Bold, color = mut)
            fun sz(d: Int) { size = (size + d).coerceIn(14, 30); Lib.cfg.put("trSize", size); Lib.save() }
            TextButton({ sz(2) }) { Text("أ+", fontWeight = FontWeight.Bold) }
            TextButton({ sz(-2) }) { Text("أ-", fontWeight = FontWeight.Bold) }
        }
        val t = txt
        when {
            t != null -> SelectionContainer { Text(t, fontSize = size.sp, lineHeight = (size * 1.75f).sp, color = ink) }
            !Net.hasGem() -> Text("الترجمة محتاجة Gemini — اربط التطبيق الأول من «كتبي».", color = ink, fontSize = 16.sp)
            fail -> Column(Modifier.fillMaxWidth().padding(top = 40.dp), horizontalAlignment = Alignment.CenterHorizontally) {
                Text("⚠️ مقدرتش أترجم الصفحة دي.\nممكن النت، أو عدد الترجمات المجاني خلص لحد بعدين.", color = ink, fontSize = 16.sp, lineHeight = 26.sp, textAlign = TextAlign.Center)
                TextButton({ again++ }) { Text("جرّب تاني", fontWeight = FontWeight.Bold, fontSize = 16.sp) }
            }
            else -> Column(Modifier.fillMaxWidth().padding(top = 60.dp), horizontalAlignment = Alignment.CenterHorizontally) {
                CircularProgressIndicator(); Text("بترجم الصفحة…", Modifier.padding(top = 12.dp), color = mut, fontSize = 15.sp)
            }
        }
        Spacer(Modifier.height(40.dp))
    }
}
