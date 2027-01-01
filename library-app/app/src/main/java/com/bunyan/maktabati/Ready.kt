package com.bunyan.maktabati

import org.json.JSONArray
import org.json.JSONObject

/** 📚 قوايم جاهزة — تتعرض في «اكتشف» وتقدر تضيفها كلها بدوسة */
object Ready {
    private fun b(t: String, a: String, cat: String, why: String) = JSONObject().put("t", t).put("a", a).put("cat", cat).put("why", why)

    val bukhari: List<JSONObject> = listOf(
        b("صحيح البخاري (الجامع المسند الصحيح)", "محمد بن إسماعيل البخاري", "حديث", "أصح كتاب بعد القرآن — أحاديث النبي ﷺ مرتبة على الأبواب"),
        b("الأدب المفرد", "محمد بن إسماعيل البخاري", "أخلاق", "أحاديث النبي ﷺ في الأخلاق وبر الوالدين والتعامل مع الناس — سهل وقصير الأبواب"),
        b("التاريخ الكبير", "محمد بن إسماعيل البخاري", "رجال", "تراجم رواة الحديث"),
        b("التاريخ الأوسط", "محمد بن إسماعيل البخاري", "رجال", "تراجم الرواة مرتبة على السنين"),
        b("الضعفاء الصغير", "محمد بن إسماعيل البخاري", "رجال", "الرواة الضعفاء"),
        b("الكنى", "محمد بن إسماعيل البخاري", "رجال", "الرواة المعروفين بكناهم"),
        b("خلق أفعال العباد", "محمد بن إسماعيل البخاري", "عقيدة", "رد على الجهمية في مسائل العقيدة"),
        b("جزء رفع اليدين في الصلاة", "محمد بن إسماعيل البخاري", "فقه", "أحاديث رفع اليدين في الصلاة"),
        b("جزء القراءة خلف الإمام", "محمد بن إسماعيل البخاري", "فقه", "حكم قراءة الفاتحة خلف الإمام"),
        // اختصارات وشروح تسهّل قراية الصحيح
        b("مختصر صحيح البخاري", "محمد ناصر الدين الألباني", "اختصار", "الصحيح من غير تكرار ولا أسانيد — أسهل طريقة تقرا البخاري"),
        b("التجريد الصريح لأحاديث الجامع الصحيح", "الزبيدي", "اختصار", "مختصر مشهور لصحيح البخاري"),
        b("فتح الباري شرح صحيح البخاري", "ابن حجر العسقلاني", "شرح", "أشهر وأعظم شرح للبخاري"),
        b("عمدة القاري شرح صحيح البخاري", "بدر الدين العيني", "شرح", "شرح كبير للبخاري"),
        b("إرشاد الساري لشرح صحيح البخاري", "القسطلاني", "شرح", "شرح متوسط"),
        b("شرح الأدب المفرد (رش البرد)", "محمد لقمان السلفي", "شرح", "شرح سهل للأدب المفرد"),
    )

    val lists: List<Pair<String, () -> List<JSONObject>>> = listOf(
        "📗 كتب الإمام البخاري" to { bukhari },
        "🤝 فهم الناس" to { JSONArray(PEOPLE_LIST).let { a -> (0 until a.length()).map { a.getJSONObject(it) } } },
    )

    /** 💼 تسويق وتجارة: ia/iaff = ملف مباشر، web = صفحة الكتاب (بتطلب تسجيل دخول)، wf = بداية اسم الملف اللي بينزل منها */
    val biz: List<JSONObject> = listOf(
        b("التسويق: مقدمة قصيرة جدًّا", "كينيث لو مونييه-فيتزهيو", "تسويق", "أساسيات التسويق في كتاب صغير").put("web", "https://www.safahat.org/books/51749353/").put("wf", "51749353"),
        b("أخلاقيات التاجر المسلم", "عاصم نبيل بدر غالب", "تجارة", "ضوابط البيع والشراء في الشرع — بحث قصير").put("ia", "alukah").put("iaff", JSONArray().put("https://www.alukah.net/Books/Files/Book_10803/BookFile/tageer.pdf")).put("iav", 1),
        b("إغواء العقل الباطن", "روبرت هيث", "تسويق", "إزاي الإعلانات بتأثر في الناس").put("web", "https://www.safahat.org/books/27926268/").put("wf", "27926268"),
        b("أسرار التعلق بالعلامات التجارية", "تيم هالوران", "تسويق", "ليه الناس بتتمسك بماركة معينة").put("web", "https://www.safahat.org/books/80696186/").put("wf", "80696186"),
        b("المحاسبة لغير المحاسبين", "عبدالله بن عبدالملك الصبان", "محاسبة", "دورة تدريبية في أساسيات المحاسبة").put("ia", "training-00016").put("iaff", JSONArray().put("Training-00016.pdf")).put("iav", 1),
    )
    /** 💼 دفعة تانية: السوق النهارده + الإدارة */
    val biz2: List<JSONObject> = listOf(
        b("متجر إلكتروني بالذكاء الاصطناعي", "هشام رمضان", "سوق", "البيع أونلاين والإعلانات خطوة بخطوة").put("ia", "matjar-iliktruni-hisham-ramadan"),
        b("الإدارة بالقيم", "محمد بن فوزي الغامدي", "إدارة", "الإدارة بالقيم ومن منظور إسلامي — 59 صفحة").put("ia", "alukah").put("iaff", JSONArray().put("https://www.alukah.net/Books/Files/Book_12592/BookFile/aliidarat_bialqaym.pdf")).put("iav", 1),
        b("الجمهور: التسويق في عالم رقمي", "جيفري كيه رورز", "سوق", "إزاي تكبّر جمهورك على النت").put("web", "https://www.safahat.org/books/95393170/").put("wf", "95393170"),
        b("القيادة: مقدمة قصيرة جدًّا", "كيث جرينت", "إدارة", "يعني إيه قيادة وإزاي تتعلمها").put("web", "https://www.safahat.org/books/74757291/").put("wf", "74757291"),
        b("العقل والقلب والشجاعة", "ديفيد دوتليتش وآخرون", "إدارة", "3 صفات للمدير الناجح").put("web", "https://www.safahat.org/books/74969797/").put("wf", "74969797"),
    )
    /** 💼 دفعة تالتة: مال وأعمال وتسويق — عربي وإنجليزي (lg=en بيتفتح مترجم، wk = كلمة في اسم الملف، big = كبير مينزلش لوحده) */
    private fun ostx(t: String, slug: String, wk: String, cat: String, why: String) = b(t, "OpenStax", cat, why).put("web", "https://openstax.org/details/books/$slug").put("wk", wk).put("lg", "en")
    val biz3: List<JSONObject> = listOf(
        b("The Art of Money Getting (فن جمع المال)", "P. T. Barnum", "مال", "قواعد قصيرة في كسب المال وحفظه").put("ia", "p-t-barnum_the-art-of-money-getting").put("iaff", JSONArray().put("p-t-barnum_the-art-of-money-getting.pdf")).put("iav", 1).put("lg", "en"),
        b("Scientific Advertising (الإعلان العلمي)", "Claude C. Hopkins", "تسويق", "أساس الإعلانات اللي بتبيع").put("ia", "scientific-advertising").put("lg", "en"),
        b("التجارة والأسواق: نصائح وأحكام", "د. أمين بن عبدالله الشقاوي", "تجارة", "نصايح وأحكام التجارة والسوق").put("ia", "alukah").put("iaff", JSONArray().put("https://www.alukah.net/Books/Files/Book_4672/BookFile/nasaeh.pdf")).put("iav", 1),
        b("خطأ في السعر", "سارة ماكسويل", "مال", "إزاي تسعّر صح والزبون يحس إن السعر عادل").put("web", "https://www.safahat.org/books/36463024/").put("wf", "36463024"),
        b("ريادة الأعمال: مقدمة قصيرة جدًّا", "بول ويستهيد ومايك رايت", "أعمال", "صاحب المشروع بيفكر وبيتعلم إزاي").put("web", "https://www.safahat.org/books/93141694/").put("wf", "93141694"),
        b("Introduction to Business (مقدمة في الأعمال)", "OpenStax", "أعمال", "مرجع كبير في كل أقسام الشغل").put("ia", "IntroductionToBusiness_201906").put("lg", "en").put("big", 1),
        ostx("Principles of Marketing (مبادئ التسويق)", "principles-marketing", "marketing", "تسويق", "مرجع كامل في التسويق"),
        ostx("Principles of Management (مبادئ الإدارة)", "principles-management", "management", "إدارة", "مرجع كامل في الإدارة"),
        ostx("Principles of Finance (مبادئ المالية)", "principles-finance", "finance", "مال", "مرجع كامل في المالية"),
        ostx("Entrepreneurship (ريادة الأعمال)", "entrepreneurship", "entrepreneurship", "أعمال", "تبدأ مشروع وتكبّره"),
    )
    /** 🔢 ترتيب القراية لقسم «الإدارة» (بداية اسم كل كتاب): الأسهل والأنفع الأول، والمراجع الكبيرة في الآخر */
    private val ORDER = listOf("Scientific Advertising", "التسويق: مقدمة", "The Art of Money Getting", "متجر إلكتروني", "المحاسبة لغير",
        "خطأ في السعر", "إغواء العقل", "الإدارة بالقيم", "العقل والقلب", "ريادة الأعمال: مقدمة", "أخلاقيات التاجر", "التجارة والأسواق",
        "أسرار التعلق", "الجمهور:", "القيادة: مقدمة", "Introduction to Business", "Principles of Marketing", "Principles of Management",
        "Principles of Finance", "Entrepreneurship")
    fun order() {
        val ids = ArrayList<String>()
        ORDER.forEachIndexed { i, k -> Lib.books.firstOrNull { it.optString("grp") == "الإدارة" && it.optString("t").startsWith(k) }?.let { it.put("ord", i + 1); ids.add(it.optString("id")) } }
        Lib.queue = ArrayList(ids + Lib.queue.filter { it !in ids })
    }

    /** نسخ OpenStax الرسمية (رخصة مفتوحة) على أرشيف الإنترنت */
    private val DIRECT = mapOf(
        "Principles of Management" to ("PrinciplesofManagement" to "PrinciplesofManagement-OP_ulIS5L6.pdf"),
        "Principles of Finance" to ("principles-of-finance-2nd-edition" to "Principles of Finance - 2nd Edition.pdf"),
        "Entrepreneurship (" to ("openstax-entrepreneurship" to "Entrepreneurship-WEB_qNSArxT.pdf"))
    fun direct() {
        for (b in Lib.books) for ((k, v) in DIRECT) if (b.optString("t").startsWith(k) && b.optString("web").isNotEmpty()) {
            b.put("ia", v.first).put("iaff", JSONArray().put(v.second)).put("iav", 1); b.remove("web"); b.remove("wk")
        }
    }
    fun addBiz(l: List<JSONObject> = biz): List<JSONObject> {
        val have = Lib.books.map { it.optString("t").trim() }.toHashSet()
        return l.asReversed().filter { have.add(it.optString("t")) }.map { r ->
            Lib.addLocal(r.optString("t"), r.optString("a")) { n -> for (k in listOf("ia", "iaff", "iav", "web", "wf", "wk", "lg", "big")) if (r.has(k)) n.put(k, r.get(k)) }
        }
    }

    /** يضيف كل كتب القايمة لـ«عايز أقراه» (اللي مش عندك بس) */
    fun addAll(list: List<JSONObject>): Int {
        val have = Lib.books.map { it.optString("t").trim() }.toHashSet()
        var n = 0
        list.asReversed().forEach { r -> if (have.add(r.optString("t").trim())) { Lib.addLocal(r.optString("t"), r.optString("a")) {}; n++ } }
        Lib.ver++; return n
    }
}
