import 'dart:convert';import 'dart:js_interop';
import '../../bunyan_app/lib/core/js.dart';import '../../bunyan_app/lib/core/engine.dart';
// أرقام تقرير «حسابات بنيان» الليلي — نفس محرك التطبيق. بعد أي تعديل: dart compile js -O1 -o data.js data.dart (وبيتعمل لوحده مع كل نسخة)
@JS('BNY_IN') external JSString get _in;
@JS('BNY_DAY') external JSString get _dayS;
@JS('BNY_OUT') external set _out(JSString v);

void main(){final day=DateTime.parse(_dayS.toDart);fixedToday=DateTime(day.year,day.month,day.day,23,30);
final S=jsonDecode(_in.toDart) as Map<String,dynamic>;final t=iso(day);final lim=day.add(const Duration(days:36));
final G=[];for(final g in objs(S['groups'])){final e=Engine(S,WS:str(g['id']));final r=e.rcvP();
 final ev=[for(final x in e.cashEv()) if((x['d'] as DateTime).isBefore(lim)) {'d':iso(x['d'] as DateTime),'a':x['a'],'l':str(x['l'])}];
 final us=[];for(final u in e.SU()){Map? c;for(final L in objs(u['leases'])){if(str(L['start']).compareTo(t)<=0&&str(L['end']).compareTo(t)>=0)c=L;}
  String nr='';num na=0;if(c!=null){final L=c.cast<String,dynamic>();final got=Engine.rcv(L);final m=lst(L['sch']).isNotEmpty?lst(L['sch']).length:n(L['months']).ceil();for(var i=0;i<m;i++){if(!got.contains(i)){nr=iso(Engine.payD(L,i));na=Engine.la(L,i);break;}}}
  final p=objs(u['inst']).where((i)=>i['p']!=true).toList()..sort((x,y)=>str(x['d']).compareTo(str(y['d'])));
  final rh=objs(u['renHist']);final cs=rh.isEmpty?str(u['start']):str(rh.last['start']);final cm=rh.isEmpty?n0(u['cm']):n0(rh.last['cm']);
  final ce=iso(addM(DateTime.parse(cs),cm).subtract(const Duration(days:1)));
  final ci=[for(final i in objs(u['inst'])) if(rh.isEmpty||str(i['d']).compareTo(cs)>=0) {'d':i['d'],'a':i['a'],'p':i['p']==true}]..sort((x,y)=>str(x['d']).compareTo(str(y['d'])));
  Map ten={};if(c!=null){final L=c.cast<String,dynamic>();final sc=objs(L['sch']);final got=Engine.rcv(L);final tm=sc.isNotEmpty?sc.length:n(L['months']).ceil();var ta=0.0,tg=0.0;for(var i=0;i<tm;i++){final v=Engine.la(L,i).toDouble();ta+=v;if(got.contains(i))tg+=v;}
   final dp=e.depOf(L);ten={'s':L['start'],'e':L['end'],'k':got.length,'m':tm,'ta':ta,'tg':tg,'da':dp==null||truthy(dp['r'])?0:dp['a'],'dm':dp==null?'':dp['mode'],'sch':sc.length<=6?[for(var i=0;i<sc.length;i++) [iso(Engine.payD(L,i)),Engine.la(L,i)]]:[]};}
  us.add({'co':u['company'],'cs':cs,'ce':ce,'cm':cm,'ci':ci,'fut':u['onb']=='future'&&rh.isEmpty,'ten':ten,'n':u['name'],'t':c==null?'':str(c['tenant']),'r':c==null?0:c['rent'],'end':c==null?'':str(c['end']),'nr':nr,'na':na,'pd':p.isEmpty?'':p.first['d'],'pa':p.isEmpty?0:p.first['a']});}
 G.add({'n':g['name'],'cash':e.cashNow(),'rev':r['rev'],'profit':r['profit'],'ev':ev,'us':us});}
final H=[for(final h in objs(S['hist'])) if(DateTime.fromMillisecondsSinceEpoch(n(h['t']).toInt(),isUtc:true).add(const Duration(hours:4)).toIso8601String().startsWith(t)) h['d']].reversed.toList();
_out=jsonEncode({'day':t,'G':G,'H':H}).toJS;}
