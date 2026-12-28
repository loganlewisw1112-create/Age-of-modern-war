// short state of the live helpers: node tools/state.js [first seq]
const from=Number(process.argv[2]||0);
const L=require('fs').readFileSync(__dirname+'/../board.jsonl','utf8').trim().split('\n').slice(-1500).map(l=>{try{return JSON.parse(l)}catch{return null}}).filter(m=>m&&m.seq>from);
const live=Object.keys(JSON.parse(require('fs').readFileSync(__dirname+'/../meter-map.json','utf8')));
const s={};for(const m of L){if(m.type==='status'&&live.includes(m.from))(s[m.from]??={})[m.data.source==='meter'?'meter':'own']=m;}
for(const [k,v] of Object.entries(s))console.log(k,'| calls',v.meter?.data.calls_used,'tok',v.meter?.data.tokens_real,'|',v.own?.ts.slice(11,19),v.own?.data.next_action);
console.log('---');for(const m of L)if(m.from!=='orch'&&!['status','claim'].includes(m.type))console.log(m.seq,m.ts.slice(11,16),m.from,m.type,m.topic,JSON.stringify(m.data).slice(0,Number(process.argv[3]||350)));
