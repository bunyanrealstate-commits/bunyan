// node run.js <bunyan-new.json> <YYYY-MM-DD> > d.json
process.env.TZ='Asia/Dubai';const fs=require('fs');
globalThis.self=globalThis;globalThis.BNY_IN=fs.readFileSync(process.argv[2],'utf8');globalThis.BNY_DAY=process.argv[3];
require('./data.js');
(function w(n){if(globalThis.BNY_OUT){process.stdout.write(globalThis.BNY_OUT);}else if(n>100){console.error('no output');process.exit(1);}else setTimeout(()=>w(n+1),50);})(0);
