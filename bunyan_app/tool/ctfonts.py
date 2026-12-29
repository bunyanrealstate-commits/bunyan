# خطوط العقد الجديد (شكل 2): العناوين El Messiri، الكلام Noto Sans Arabic، الأرقام والإنجليزي Lato — كلها OFL.
# مكتبة pdf بترسم العربي بالأشكال الجاهزة (FE80–FEFC)، والخطوط دي مافيهاش الأشكال دي في cmap، فبنعملها هنا بـ HarfBuzz.
# python3 tool/ctfonts.py <مجلد الـ woff2 من @fontsource> assets/fonts   (pip: fonttools brotli uharfbuzz)
import sys, glob, io, unicodedata as U
import uharfbuzz as hb
from fontTools.ttLib import TTFont
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.pens.transformPen import TransformPen
from fontTools.pens.recordingPen import DecomposingRecordingPen
src, out = sys.argv[1], sys.argv[2]
Z = '\u200d'
def ttf(name):
    f = TTFont(glob.glob(f'{src}/**/{name}.woff2', recursive=True)[0]); f.flavor = None
    b = io.BytesIO(); f.save(b); return f, b.getvalue()
def draw(gs, g, pen):
    r = DecomposingRecordingPen(gs); gs[g].draw(r); r.replay(pen)
def forms():
    yield from ((c, chr(c), '') for c in range(0x600, 0x700))
    for c in list(range(0xFB50, 0xFC00)) + list(range(0xFC5E, 0xFC64)) + list(range(0xFDF0, 0xFDFD)) + list(range(0xFE70, 0xFEFD)):
        d = U.decomposition(chr(c)).split()
        if not d: continue
        tag, s = d[0], ''.join(chr(int(x, 16)) for x in d[1:]).replace(' ', '').replace('\u0640', '')
        if s: yield c, s, tag
def build(ar, lats, name, style, path):
    f, raw = ttf(ar); gs = f.getGlyphSet(); order = f.getGlyphOrder(); k = 1000 / f['head'].unitsPerEm
    font = hb.Font(hb.Face(raw)); cm = f.getBestCmap(); G, adv, cmap = {}, {}, {}
    p = TTGlyphPen(None); G['.notdef'] = p.glyph(); adv['.notdef'] = 500
    for cp, s, tag in forms():
        if any(ord(x) not in cm for x in s): continue
        lead = '' if U.combining(s[0]) or tag in ('<medial>', '<final>') else 'ا'  # الهاء لوحدها HarfBuzz بيكتبها «هـ»، فبنشكّلها بعد ألف
        t = lead + (Z if tag in ('<medial>', '<final>') else '') + s + (Z if tag in ('<medial>', '<initial>') else '')
        b = hb.Buffer(); b.add_str(t); b.direction = 'rtl'; b.script = 'Arab'; b.language = 'ar'
        b.flags = hb.BufferFlags.REMOVE_DEFAULT_IGNORABLES
        hb.shape(font, b); x = 0; p = TTGlyphPen(None)
        for i, q in zip(b.glyph_infos, b.glyph_positions):
            if lead and i.cluster == 0: continue
            g = order[i.codepoint]
            if g != '.notdef': draw(gs, g, TransformPen(p, (k, 0, 0, k, (x + q.x_offset) * k, q.y_offset * k)))
            x += q.x_advance
        n = f'uni{cp:04X}'; G[n] = p.glyph(); adv[n] = 0 if U.combining(s[0]) else round(x * k); cmap[cp] = n
    for l in lats:
        lf, _ = ttf(l); ls = lf.getGlyphSet(); lk = 1000 / lf['head'].unitsPerEm
        for cp, g in lf.getBestCmap().items():
            if cp in cmap: continue
            n = f'u{cp:05X}'; p = TTGlyphPen(None); draw(ls, g, TransformPen(p, (lk, 0, 0, lk, 0, 0))); G[n] = p.glyph(); adv[n] = round(ls[g].width * lk); cmap[cp] = n
    # مكتبة pdf (3.11) بترص الكلام العربي بعرض الحبر مش بعرض الحرف، فالمسافات بتطلع مش متساوية: بنوسّع مربع كل حرف لعرضه
    for n, g in G.items():
        g.recalcBounds(None)
        if not g.numberOfContours: continue
        g.xMin = min(g.xMin, 0); g.xMax = max(g.xMax, adv[n])
    fb = FontBuilder(1000, isTTF=True); fb.font.recalcBBoxes = False; o = ['.notdef'] + [g for g in G if g != '.notdef']
    fb.setupGlyphOrder(o); fb.setupCharacterMap(cmap); fb.setupGlyf(G, calcGlyphBounds=False)
    fb.setupHorizontalMetrics({g: (adv[g], getattr(G[g], 'xMin', 0) or 0) for g in o})
    a, d = 1000, -400  # ارتفاع سطر هادي (الأصلي 2.1 وبيفتح السطور عن بعض)
    fb.setupHorizontalHeader(ascent=a, descent=d); fb.setupNameTable({'familyName': name, 'styleName': style, 'psName': f'{name}-{style}'})
    fb.setupOS2(sTypoAscender=a, sTypoDescender=d, usWinAscent=max(a, 0), usWinDescent=max(-d, 0)); fb.setupPost()
    B = [g for g in G.values() if g.numberOfContours]; h = fb.font['head']; h.xMin, h.yMin, h.xMax, h.yMax = min(g.xMin for g in B), min(g.yMin for g in B), max(g.xMax for g in B), max(g.yMax for g in B)
    fb.save(path)
    print(path, len(cmap), a, d, 'missing FE80-FEFC:', [hex(c) for c in range(0xFE80, 0xFEFD) if c not in cmap])
for w, lw in ((400, 400), (600, 700), (700, 700)):
    build(f'noto-sans-arabic-arabic-{w}-normal', [f'lato-latin-{lw}-normal', f'lato-latin-ext-{lw}-normal'], 'BunyanCt', str(w), f'{out}/ct-{w}.ttf')
build('el-messiri-arabic-700-normal', ['el-messiri-latin-700-normal'], 'BunyanCtHead', '700', f'{out}/ct-head.ttf')
