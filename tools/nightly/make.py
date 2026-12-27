import json,sys,base64,html,datetime as D
import os
from playwright.sync_api import sync_playwright
HERE=os.path.dirname(os.path.abspath(__file__))
d=json.load(open(sys.argv[1],encoding='utf8'));out=sys.argv[2];E=lambda s:html.escape(str(s).strip())
f=lambda x:(f'{x:,.2f}'.rstrip('0').rstrip('.') if abs(x-round(x))>.004 else f'{round(x):,}').replace('-','−')
M='يناير فبراير مارس أبريل مايو يونيو يوليو أغسطس سبتمبر أكتوبر نوفمبر ديسمبر'.split();W='الاثنين الثلاثاء الأربعاء الخميس الجمعة السبت الأحد'.split()
P=D.date.fromisoformat
def dt(s,y=0):
    if not s: return '—'
    x=P(s); return f'{x.day} {M[x.month-1]}'+(f' {x.year}' if y else '')
def B(w):
    o=''
    for s,r in (('arabic','U+600-6FF,U+200C-200F'),('latin','U+0-24F,U+2010-2044,U+2212')):
        b=base64.b64encode(open(f'{HERE}/fonts/ibm-plex-sans-arabic-{s}-{w}-normal.woff2','rb').read()).decode()
        o+=f'@font-face{{font-family:P;font-weight:{w};src:url(data:font/woff2;base64,{b});unicode-range:{r}}}'
    return o
C=[('#1f5fa8','#e6effa'),('#1b7a43','#e4f4ea'),('#7a3f9d','#f3e9f8'),('#b45f06','#fbeedd')]
t=P(d['day']);G=d['G'];C=[C[i%len(C)] for i in range(len(G))];last=(t+D.timedelta(35))
css='<style>'+B(500)+B(700)+'''@page{size:A4;margin:12mm 12mm 14mm}*{box-sizing:border-box;-webkit-print-color-adjust:exact}body{margin:0;font:500 11pt/1.4 P;color:#17302b}h1{font-size:20pt;margin:0}.sub{color:#4d625b;margin:0 0 10px}.tot{background:#17302b;color:#fff;border-radius:10px;padding:10px 16px;display:flex;justify-content:space-between;align-items:center;margin-bottom:9px}.tot b{font-size:21pt}.g4{display:grid;grid-template-columns:repeat(4,1fr);gap:8px;margin-bottom:12px}.b{background:var(--l);border:1.5px solid var(--c);border-radius:9px;padding:7px 10px}.b span{display:block;font-size:10pt;color:var(--c);font-weight:700}.b b{font-size:15pt}
.s{border:1.5px solid var(--c);border-radius:9px;overflow:hidden;margin-bottom:12px;break-inside:avoid}.s h2{margin:0;background:var(--c);color:#fff;font-size:12.5pt;padding:5px 12px;display:flex;justify-content:space-between}table{width:100%;border-collapse:collapse}td,th{padding:5px 12px;text-align:right;border-top:1px solid #dfe6e3;vertical-align:top}th{background:var(--l);font-size:10pt;border:0}td.n,th.n{text-align:left;white-space:nowrap;font-weight:700}bdi.x{direction:ltr;unicode-bidi:isolate}.in{color:#1b7a43}.out{color:#b3261e}.sum td{background:var(--l);font-weight:700}p.l{margin:0;padding:6px 12px;border-top:1px solid #dfe6e3}h2+p.l{border:0}.d{white-space:nowrap}.ct{table-layout:fixed}.ct td,.ct th{padding:4px 9px}.ct tbody.k td{padding:2px 9px}.k td{padding:2px 9px}.k .chx{}.ct tr.ch td{border:0;padding:0 9px 1px}.ch i{font-style:normal;font-size:10pt;display:inline-block;background:#eceff0;border-radius:6px;padding:1px 8px;margin:0 0 3px 6px}.ch i.ok{background:#d5efdf;color:#14602f}.k{break-inside:avoid}.pb{break-before:page}.ev{break-inside:auto}.ev tr{break-inside:avoid}.ev td,.ev th{padding:2.5px 12px}</style>'''
num=lambda x,c='':f'<bdi class="x {c}">{f(x)}</bdi>'
sg=lambda x:num(x,'in' if x>0 else 'out') if x<=0 else f'<bdi class="x in">+{f(x)}</bdi>'
def S(t_,c,l,b,r=''): return f'<div class=s style="--c:{c};--l:{l}"><h2><span>{t_}</span><span>{r}</span></h2>{b}</div>'
h=f'<h1>حسابات بنيان</h1><p class=sub>{W[t.weekday()]} {dt(d["day"],1)}، المبالغ بالدرهم</p>'
h+=f'<div class=tot><span>الرصيد في كل المجموعات</span><b>{num(sum(g["cash"] for g in G))}</b></div><div class=g4>'
for g,(c,l) in zip(G,C): h+=f'<div class=b style="--c:{c};--l:{l}"><span>{E(g["n"])}</span><b>{num(g["cash"])}</b></div>'
h+='</div>'
h+=S('اللي اتعمل النهارده','#17617a','#e3f1f5',''.join(f'<p class=l>{E(x)}</p>' for x in d['H']) or '<p class=l>مفيش حركات النهارده</p>')
w=[]
for g in G:
    c=g['cash'];lo=(0,None);by={}
    for e in g['ev']: by[e['d']]=by.get(e['d'],0)+e['a']
    fst=None
    for k in sorted(by):
        c+=by[k]
        if c<-.5:
            fst=fst or k
            if c<lo[0]: lo=(c,k)
    if fst: w.append(f'<b>{E(g["n"])}:</b> الرصيد مش هيكفي من يوم {dt(fst)}. أكبر عجز {f(-lo[0])} يوم {dt(lo[1])}.')
for g in G:
    for u in g['us']:
        if u['nr'] and P(u['nr'])<=t: w.append(f'<b>{E(u["n"])}:</b> إيجار {E(u["t"])} ({f(u["na"])}) ميعاده {dt(u["nr"])} ولسه ماتسجلش إنه وصل.')
        if u['pd'] and P(u['pd'])<=t: w.append(f'<b>{E(u["n"])}:</b> دفعة الشركة ({f(u["pa"])}) ميعادها {dt(u["pd"])} ولسه ماتسجلتش.')
        if u['end'] and P(u['end'])<=t+D.timedelta(45): w.append(f'<b>{E(u["n"])}:</b> عقد {E(u["t"])} بيخلص {dt(u["end"])}.')
v=[E(u['n'].split(' (')[0]) for g in G for u in g['us'] if not u['t']]
if v: w.append('<b>لسه ماتأجرش:</b> '+' و'.join(v)+'.')
h+=S('خد بالك','#b3261e','#fbe9e7',''.join(f'<p class=l>{x}</p>' for x in w) or '<p class=l>كله تمام، مفيش حاجة محتاجاك</p>')
ev=sorted([(e['d'],g['n'],e) for g in G for e in g['ev']],key=lambda x:x[0])
r=''.join(f'<tr><td class=d>{dt(a)}</td><td>{E(e["l"])}</td><td class=d>{E(n)}</td><td class=n>{sg(e["a"])}</td></tr>' for a,n,e in ev)
i=sum(e['a'] for _,_,e in ev if e['a']>0);o=sum(e['a'] for _,_,e in ev if e['a']<0)
h+=S(f'اللي جاي لحد {dt(last.isoformat())}','#3d4a47','#eceff0',f'<table><thead><tr><th>اليوم<th>الحركة<th>المجموعة<th class=n>المبلغ</tr></thead>{r}<tr class=sum><td colspan=3>هيدخل<td class=n>{sg(i)}</tr><tr class=sum><td colspan=3>هيخرج<td class=n>{sg(o)}</tr></table>').replace('<div class=s','<div class="s ev"')
h+='<h1 class=pb>كل مجموعة لوحدها</h1><p class=sub>الربح بيتحسب بعد ما فلوس الفرش والمصاريف ترجع الأول</p>'
for g,(c,l) in zip(G,C):
    r=''.join(f'<tr><td>{E(u["n"].split(" (")[0])}</td><td>{E(u["t"]) or "<b class=out>فاضي</b>"}</td><td class=d>'+(f'{num(u["na"])}، {dt(u["nr"])}' if u['nr'] else '—')+f'</td><td class=d>'+(f'{num(u["pa"])}، {dt(u["pd"])}' if u['pd'] else '—')+f'</td><td class=d>{dt(u["end"],1)}</td></tr>' for u in g['us'])
    h+=S(E(g['n']),c,l,f'<table><tr><th>الاستديو<th>المستأجر<th>الإيجار الجاي<th>دفعة الشركة الجاية<th>عقده بيخلص</tr>{r}</table><table><tr class=sum><td>إيجارات دخلت من الأول: {num(g["rev"])}</td><td>الربح لحد دلوقتي: {num(g["profit"],"out" if g["profit"]<0 else "in")}</td></tr></table>',f'الرصيد {num(g["cash"])}')

sh=lambda u:E(u['n'].split(' (')[0])
def chips(ci):
    if len(ci)>4 and len({i['a'] for i in ci})==1:
        k=sum(i['p'] for i in ci);nx=next((i for i in ci if not i['p']),None)
        return f'<i class="{"ok" if k else ""}">كل شهر {f(ci[0]["a"])}، اتدفع {k} من {len(ci)}</i>'+(f'<i>الجاية {dt(nx["d"])}</i>' if nx else '')
    return ''.join(f'<i class="{"ok" if i["p"] else ""}">{"✓ " if i["p"] else ""}{f(i["a"])}، {dt(i["d"],1)}</i>' for i in ci)
fut=any(u['fut'] for g in G for u in g['us'])
h+='<h1 class=pb>عقودي مع الشركات</h1><p class=sub>الأخضر اتدفع، والرمادي لسه'+('. اللي جنبه * اتسجل في البرنامج بعد ما بدأ، فمش باين فيه اللي اتدفع قبل كده' if fut else '')+'</p>'
for g,(c,l) in zip(G,C):
    r=''
    for u in g['us']:
        T=sum(i['a'] for i in u['ci']);p=sum(i['a'] for i in u['ci'] if i['p'])
        r+=f'<tbody class=k><tr><td><b>{sh(u)}{" *" if u["fut"] else ""}</b></td><td><bdi>{E(u["co"])}</bdi></td><td class=d>{dt(u["cs"],1)}</td><td class=d>{dt(u["ce"],1)}</td><td class=n>{num(T)}</td><td class=n>{num(T-p)}</td></tr><tr class=ch><td colspan=6>{chips(u["ci"])}</td></tr></tbody>'
    h+=S(E(g['n']),c,l,f'<table class=ct><colgroup><col style="width:25%"><col style="width:15%"><col style="width:18%"><col style="width:18%"><col style="width:12%"><col style="width:12%"></colgroup><thead><tr><th>الاستديو<th>الشركة<th>من<th>لحد<th class=n>المبلغ<th class=n>باقي عليا</tr></thead>{r}</table>')
h+='<h1 class=pb>عقود المستأجرين</h1><p class=sub>العقود الشغالة بس، واللي خلص عقده بيتشال لوحده</p>'
for g,(c,l) in zip(G,C):
    r=''
    for u in g['us']:
        x=u['ten']
        if not x: r+=f'<tr><td><b>{sh(u)}</b></td><td colspan=5><b class=out>فاضي، مفيش مستأجر</b></td></tr>';continue
        da=f'{num(x["da"])} {"شيك" if x["dm"]=="chq" else "كاش"}' if x['da'] else 'مش متسجل'
        r+=f'<tr><td><b>{sh(u)}</b><br><bdi>{E(u["t"])}</bdi></td><td class=d>{dt(x["s"],1)}<br>لحد {dt(x["e"],1)}</td><td class=n>{num(u["r"])}</td><td class=d>{num(x["tg"])}<br>{x["k"]} من {x["m"]} دفعات</td><td class=n>{num(x["ta"]-x["tg"])}</td><td class=d>{da}</td></tr>'
    h+=S(E(g['n']),c,l,f'<table class=ct><colgroup><col style="width:29%"><col style="width:20%"><col style="width:11%"><col style="width:14%"><col style="width:11%"><col style="width:15%"></colgroup><thead><tr><th>الاستديو والمستأجر<th>العقد<th class=n>في الشهر<th>دفع<th class=n>باقي عليه<th>التأمين</tr></thead>{r}</table>')
PAGE=(f'<!doctype html><html dir=rtl lang=ar><meta charset=utf-8><title>حسابات بنيان {d["day"]}</title>{css}<body>{h}</body></html>')
with sync_playwright() as p:
    x=p.chromium.launch();g=x.new_page();g.set_content(PAGE);g.wait_for_timeout(300)
    # كل قسم في صفحة: لو نسخة المتصفح مختلفة وطلع أكتر من 4 صفحات نصغّر سنة بسيطة
    import re
    for sc in (1,.97,.94,.91):
        g.evaluate('z=>document.body.style.zoom=z',sc)
        g.pdf(path=out,prefer_css_page_size=True,print_background=True)
        if len(re.findall(rb'/Type\s*/Page\b',open(out,'rb').read()))<=4: break
