import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:share_plus/share_plus.dart';
import '../core/ai.dart';
import '../core/js.dart';
import 'i18n.dart';
import 'theme.dart';
import 'dialogs.dart';

/// 🖼 صورة واقعية بالذكاء الاصطناعي — مجاني ومن غير مفاتيح:
/// Gemini (لو موجود في بنيان) بيحوّل الوصف العربي لوصف إنجليزي مفصّل، وبعدين Pollinations بيرسم الصورة.
class AiImgPage extends StatefulWidget {
  const AiImgPage({super.key});
  @override
  State<AiImgPage> createState() => _AiImgState();
}

class _AiImgState extends State<AiImgPage> {
  final ctl = TextEditingController();
  String ratio = 'sq'; bool busy = false; String msg = ''; Uint8List? img;
  static const _ratios = [['sq', '⬜ مربع (بوست)', 1080, 1080], ['st', '📱 طولي (ستوري)', 1080, 1920], ['wd', '🖥 عرضي', 1600, 900]];
  static const _ideas = ['استديو مفروش مودرن بإضاءة طبيعية', 'غرفة نوم مفروشة 1BHK ألوان هادية', 'صالة معيشة صغيرة مفروشة شيك', 'مطبخ مفتوح نضيف ومودرن', 'حمام مودرن رخام أبيض', 'واجهة فيلا في أبوظبي وقت الغروب'];

  Future<String> _toPrompt(String ar) async {
    const style = 'photorealistic real-estate photo, natural daylight, wide angle, sharp focus, high detail, clean and tidy, no people, no text, no watermark';
    final k = Ai.key();
    if (k.isNotEmpty) {
      for (final m in await Ai.models(lite: true)) {
        try {
          final r = await http.post(Uri.parse('https://generativelanguage.googleapis.com/v1beta/models/$m:generateContent?key=$k'), headers: {'Content-Type': 'application/json'},
              body: jsonEncode({'contents': [{'role': 'user', 'parts': [{'text': 'Turn this Arabic description into ONE detailed English prompt (max 60 words) for a photorealistic interior/real-estate photo in the UAE. Reply with the prompt only.\n\n$ar'}]}], 'generationConfig': {'temperature': 0.4}})).timeout(const Duration(seconds: 25));
          if (r.statusCode != 200) continue;
          final o = jsonDecode(utf8.decode(r.bodyBytes));
          final t = ((((o['candidates'] as List?)?.firstOrNull?['content']?['parts'] as List?) ?? []).where((p) => p is Map && p['thought'] != true).map((p) => str(p['text'])).join()).trim();
          if (t.isNotEmpty) return '$t, $style';
        } catch (_) {}
      }
    }
    return '$ar, $style';
  }

  Future<void> _gen() async {
    final t = ctl.text.trim();
    if (t.isEmpty) { toast(context, 'اكتب وصف الصورة الأول'); return; }
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() { busy = true; msg = '✍️ بجهّز الوصف…'; });
    try {
      final p = await _toPrompt(t);
      if (!mounted) return;
      setState(() => msg = '🎨 برسم الصورة… (ممكن تاخد دقيقة)');
      final R = _ratios.firstWhere((r) => r[0] == ratio);
      final u = Uri.parse('https://image.pollinations.ai/prompt/${Uri.encodeComponent(p)}?width=${R[2]}&height=${R[3]}&nologo=true&enhance=true&model=flux&seed=${math.Random().nextInt(1 << 30)}');
      Uint8List? b;
      for (var i = 0; i < 2 && b == null; i++) {
        try {
          final r = await http.get(u).timeout(const Duration(seconds: 120));
          if (r.statusCode == 200 && (r.headers['content-type'] ?? '').startsWith('image')) b = r.bodyBytes;
        } catch (_) {}
        if (b == null) await Future.delayed(const Duration(seconds: 8));
      }
      if (!mounted) return;
      setState(() { img = b ?? img; msg = b == null ? '⚠️ الخدمة مشغولة دلوقتي — جرّب تاني بعد دقيقة' : ''; });
    } finally { if (mounted) setState(() => busy = false); }
  }

  Future<void> _share() async {
    if (img == null) return;
    await Share.shareXFiles([XFile.fromData(img!, mimeType: 'image/jpeg', name: 'bunyan_ai_${DateTime.now().millisecondsSinceEpoch}.jpg')]);
  }

  @override
  Widget build(BuildContext context) => Directionality(textDirection: Tr.dir, child: Scaffold(
        appBar: AppBar(title: const Text('🖼 صورة بالذكاء الاصطناعي')),
        body: ListView(padding: const EdgeInsets.fromLTRB(12, 12, 12, 40), children: [
          TextField(controller: ctl, minLines: 2, maxLines: 4, decoration: const InputDecoration(labelText: 'اوصف الصورة اللي عايزها', hintText: 'مثال: استديو مفروش مودرن، سرير كبير، شباك وإضاءة طبيعية', border: OutlineInputBorder())),
          const SizedBox(height: 8),
          Wrap(spacing: 6, runSpacing: 6, children: [for (final x in _ideas) ActionChip(label: Text(x, style: const TextStyle(fontSize: 12)), onPressed: () => setState(() => ctl.text = x))]),
          const SizedBox(height: 10),
          Wrap(spacing: 6, children: [for (final r in _ratios) ChoiceChip(label: Text(r[1] as String), selected: ratio == r[0], onSelected: (_) => setState(() => ratio = r[0] as String))]),
          const SizedBox(height: 12),
          FilledButton.icon(onPressed: busy ? null : _gen, icon: busy ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.auto_awesome), label: Text(img == null ? 'ولّد الصورة' : 'ولّد صورة تانية')),
          if (msg.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text(msg, textAlign: TextAlign.center, style: const TextStyle(color: kMuted))),
          if (img != null) ...[
            const SizedBox(height: 12),
            ClipRRect(borderRadius: BorderRadius.circular(14), child: Image.memory(img!, fit: BoxFit.contain)),
            const SizedBox(height: 10),
            FilledButton.icon(onPressed: _share, icon: const Icon(Icons.send_rounded), label: const Text('ابعت / احفظ الصورة')),
          ],
          const SizedBox(height: 14),
          const Text('ℹ️ الصورة دي متولّدة ومش لوحدة حقيقية — استخدمها للبوستات العامة والخلفيات، ولما تعلن عن وحدة معينة استخدم صورها الحقيقية.', style: TextStyle(color: kMuted, fontSize: 12)),
        ]),
      ));
}
