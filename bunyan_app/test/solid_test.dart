// 🖨 العقد المطبوع: صفحة صورة من غير أي خط، والخلفية بيضا
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as im;
import 'package:bunyan/core/solid.dart';

void main() {
  test('العقد بيطلع صورة من غير خطوط', () async {
    const w = 248, h = 351; final s = Uint8List(w * h * 4); // شفاف كله
    for (var y = 100; y < 140; y++) { for (var x = 50; x < 200; x++) { s[(y * w + x) * 4 + 3] = 255; } } // مستطيل أسود
    final j = rawToJpg((s, w, h)); final i = im.decodeJpg(j)!;
    expect(i.getPixel(10, 10).luminance > 245, true); expect(i.getPixel(120, 120).luminance < 15, true);
    final pdf = await jpgsPdf([j, j]); final t = latin1.decode(pdf);
    expect(t.contains('/FontFile'), false); expect(t.contains('/DCTDecode'), true);
    expect(RegExp(r'/Type\s*/Page[^s]').allMatches(t).length, 2);
  });
}
