import os,json,base64,urllib.request,urllib.error,time
K=os.environ['G'];os.makedirs('out',exist_ok=True)
jobs=json.load(open('jobs.json'))
def call(model,img,prompt):
    b={"contents":[{"parts":[{"text":prompt},{"inline_data":{"mime_type":"image/jpeg" if img.endswith('jpg') else "image/png","data":base64.b64encode(open(img,'rb').read()).decode()}}]}],"generationConfig":{"responseModalities":["TEXT","IMAGE"]}}
    r=urllib.request.Request(f"https://generativelanguage.googleapis.com/v1beta/models/{model}:generateContent?key={K}",data=json.dumps(b).encode(),headers={'Content-Type':'application/json'})
    return json.load(urllib.request.urlopen(r,timeout=180))
models=["gemini-2.5-flash-image","gemini-2.5-flash-image-preview","gemini-2.0-flash-preview-image-generation"]
log=[]
for j in jobs:
    src=j['src'] if os.path.exists(j['src']) else 'out/'+j['src']
    if not os.path.exists(src): log.append(f"{j['out']} skip no src"); continue
    ok=False
    for m in models:
        try:
            d=call(m,src,j['p'])
            for p in d['candidates'][0]['content']['parts']:
                x=p.get('inlineData') or p.get('inline_data')
                if x: open('out/'+j['out'],'wb').write(base64.b64decode(x['data'])); ok=True; break
            if ok: log.append(f"{j['out']} ok {m}"); break
            log.append(f"{j['out']} noimg {m} {str(d)[:300]}")
        except urllib.error.HTTPError as e: log.append(f"{j['out']} {m} HTTP {e.code} {e.read()[:300]}")
        except Exception as e: log.append(f"{j['out']} {m} ERR {e}")
    time.sleep(7)
open('out/log.txt','w').write('\n'.join(log));print('\n'.join(log))
