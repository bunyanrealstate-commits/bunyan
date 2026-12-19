#!/usr/bin/env python3
"""مصاريف البيت (لوحده، مالوش علاقة ببنيان): بيحفظ رسايل الربط المتشفرة من ntfy.sh
في docs/masarefy/sync عشان ماتضيعش بعد 12 ساعة. مابيقدرش يقرا أي حاجة منها."""
import json, os, re, urllib.request
NTFY = "https://ntfy.sh/"
REG = "masreg-6w6z34ch2y42rocu"
D = "docs/masarefy/sync"
TOPIC_RE = re.compile(r"^mas[a-z2-7]{21}$")
MAX_TOPICS, MAX_MSG = 200, 6000

def poll(topic):
    req = urllib.request.Request(f"{NTFY}{topic}/json?poll=1&since=all", headers={"User-Agent": "masareef-sync"})
    with urllib.request.urlopen(req, timeout=30) as r:
        for line in r.read().decode("utf-8", "replace").splitlines():
            try:
                o = json.loads(line)
            except Exception:
                continue
            if o.get("event") == "message" and isinstance(o.get("id"), str) and isinstance(o.get("message"), str):
                yield o

os.makedirs(D, exist_ok=True)
tp = os.path.join(D, "_topics.json")
topics = json.load(open(tp)) if os.path.exists(tp) else []
for o in poll(REG):
    t = o["message"].strip()
    if TOPIC_RE.match(t) and t not in topics and len(topics) < MAX_TOPICS:
        topics.append(t)
json.dump(topics, open(tp, "w"))
for t in topics:
    f = os.path.join(D, t + ".json")
    arr = json.load(open(f)) if os.path.exists(f) else []
    have = {m["id"] for m in arr}
    new = [{"id": o["id"], "t": o.get("time", 0), "m": o["message"]} for o in poll(t) if o["id"] not in have and len(o["message"]) <= MAX_MSG]
    if new:
        arr.extend(new)
        json.dump(arr, open(f, "w"), separators=(",", ":"))
        print(t, "+", len(new))
