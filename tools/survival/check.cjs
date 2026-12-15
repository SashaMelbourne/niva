// node tools/survival/check.cjs — replay three example weeks, check rules and assemble offline HTML.
const assert=require("node:assert/strict");
const fs=require("node:fs");
const path=require("node:path");
const b=require("./rules.js");
const {Routes,playWeek}=require("./routes.js");
const results=[];
function play(s,actions) {
  for(const key of actions.split(" ")) {
    const before=JSON.stringify(s);
    const out=b.step(s,key);
    assert(!out.error,key+" "+out.error);
    assert.equal(JSON.stringify(s),before);
    s=out.state;
  }
  return s;
}
function check(s) {
  assert.equal(s.cash,s.income-s.spent);
  for(const [k,v] of Object.entries(s)){
    if(typeof v==="number") assert(Number.isFinite(v)&&v>=0,k+" / "+v);
    assert(v!==null);
  }
  for(const key of ["hunger","hydration","energy","health","tires"]) assert(s[key]<=100);
  assert(s.water<=4 && s.kids<=2 && s.beds.length<=3 && s.hour>=7 && s.hour<=25);
}
for(const [name,route] of Object.entries(Routes)) {
  const {steps,final:s}=playWeek(b,route);
  steps.forEach(v=>check(v.state));
  assert.equal(s.day,8);
  assert.equal(s.rescues,0);
  assert.equal(s.coldNights,0);
  results.push({name,days:s.nights,orders:s.worked,earned:s.income,spent:s.spent,upgrades:s.improved,cash:s.cash,litres:s.fuel,tires:s.tires,beets:s.veggies});
}
const zero=b.initial();
assert(b.step(zero,"seal").error);
assert(b.step(zero,"drive").error);
assert.equal(play(zero,"mow seal heat").wood,1);
assert.equal(play(zero,"heat").wood,0);
assert.equal(play({...zero,day:4,wood:4},"heat").wood,1);
assert(b.step(play(zero,"mow"),"mow").error);
assert(b.step(play(zero,"shift"),"shift").error);
assert(b.step({...zero,hour:15},"shift").error);
assert.equal(play(zero,"shift fence").trust,1);
assert.equal(play({...zero,day:2,trust:2},"drive").fuel,2);
assert.equal(play({...zero,day:2,trust:2,tires:85},"drive").fuel,3);
assert.equal(play({...zero,day:2,trust:2,tires:85,rack:true},"drive").cash,820);
assert.equal(play(zero,"sow wait sleep").beds[0].left,2);
assert.equal(play(zero,"sow water wait sleep wait sleep pick sell").cash,210);
assert.equal(play({...zero,veggies:2},"sell sell").cash,305);
assert.equal(play({...zero,veggies:1},"heat cook stew").veggies,.75);
assert.equal(play(zero,"feed breed wait sleep wait sleep").kids,0);
assert.equal(play({...zero,hay:2},"feed breed wait sleep feed wait sleep").kids,1);
assert.equal(play(zero,"feed wait sleep wait sleep wait sleep").older,0);
const tough={...zero,energy:5,hunger:1,hydration:1,health:36,water:0,wood:0,grain:0,bread:0,fuel:0,tires:0};
const back=play(tough,"help fill drink rest shift loaf bread bread drink wait sleep wood heat grain porridge");
assert(back.health>0 && back.cash>0 && back.rescues===0 && back.fire && back.hunger>30);
const rescued=play({...tough,health:1},"shift");
assert.equal(rescued.rescues,1);
assert.equal(rescued.income,0);
assert.equal(rescued.day,2);
assert(!!b.step({...zero,hour:25},"wait").error);
// A reachable state always has at least one move and eventually a new morning.
let seed=74171, s=zero;
for(let i=0;i<5000;i++){
  const moves=b.menu(s).filter(a=>!a.lock);
  assert(moves.length);
  seed=(Math.imul(seed,1664525)+1013904223)>>>0;
  let next=moves[seed%moves.length];
  const p=play(s,next.id);
  assert(p.day>s.day||p.hour>s.hour);
  s=p; check(s);
}
console.table(results);
console.log("PASS. 5000 choices, "+s.nights+" nights. Distress scenario:",back.cash,back.health,back.energy);
const read=name=>fs.readFileSync(path.join(__dirname,name),"utf8");
const doc=read("index.html").replace(/<script src="([a-z]+\.js)"><\/script>/g,(_,src)=>"<script>\n"+read(src)+"\n</script>");
const out=path.resolve(__dirname,"../../build/Niva-Sandbox.html");
fs.mkdirSync(path.dirname(out),{recursive:true});
fs.writeFileSync(out,doc);
console.log(out);
