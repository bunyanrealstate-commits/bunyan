# Bunyan Furnished — release rules

Before every publish/push of `rental-tracker.html`:

1. `python3 tools/sync.py rental-tracker.html` (writes docs/index.html, docs/c, docs/h)
2. `node tools/check.js /home/claude/bunyan-data2/book.json` — full-app regression check:
   syntax of all scripts, the 3 builds boot clean, every tab renders in every group with the real data,
   accounting self-test, key numbers (cash/profit/rent/equity per group) unchanged vs `tools/baseline.json`,
   language switch doesn't hang, no stray UI.
   - Must print `ALL GOOD`. Fix anything red before releasing. Gate on it for real:
     `node tools/check.js <book.json> | tee /tmp/chk.log; grep -q 'ALL GOOD' /tmp/chk.log && git commit ...`
   - Key numbers are computed on the baseline's own day (Date is frozen), so they only change when code or data change.
   - If a number change is intended (an accounting rule changed on purpose), re-run with `ACCEPT=1` and say so in the commit.
   - New data in book.json => a new baseline is saved automatically.
3. Commit + push main, publish the artifact, open it.

## Every fix teaches the monitor
When you fix a bug or a complaint, add it as a rule in the `monrules` script (rental-tracker.html):
`{id, area, t:'<what happened, in Egyptian Arabic>', check(){return [findings]}, fix(){...; return '<what was done>'} }` (fix:null if it can only be reported).
If the rule has a fix, add a case to `bnyRulesSelfTest` that breaks it on purpose. `tools/check.js` fails if any rule doesn't catch+fix its case.

## بنيان الجديد (bunyan_app): قاعدة المكسب
أي رقم مكسب/ربح للاستديو أو المجموعة = `Engine.furnFirst`: الإيجار بيرجّع الأول إيجار الشركة والمصاريف وتمن الفرش **كله**، والمكسب بيبدأ بعده. ممنوع تقسيم الفرش على شهور العقد في أي خانة مكسب.
- مستخدمة في: rcvP / rcvPUnits / projU / annW / مقارنة الاستديوهات / الربح الشهري / المساعد.
- استثناء مقصود: «الربح المحاسبي (موزع على الشهور)» accr وصافي الحقوق fpos.
- الاختبار: `dart run tool/furn_first_test.dart [bunyan-new.json]`.
- projU مابقاش مطابق لبنيان القديم في parity.dart (متقصود).
