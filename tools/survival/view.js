"use strict";
const game=Berezovka;
const $=id=>document.getElementById(id);
const rub=n=>n.toLocaleString("ru-RU")+" ₽";
const tabs={work:"Заработок",home:"Дом",yard:"Двор",shop:"Лавка",build:"Улучшения"};
const vitals={hunger:"Сытость",hydration:"Вода",energy:"Силы",health:"Здоровье"};
let state=game.initial(), historyLog=[], tab="work";
const many=(n,fn)=>Array.from({length:n},(_,i)=>fn(i)).join("");
const logs=n=>n+" "+(n%10===1 && n%100!==11?"полено":n%10>=2 && n%10<=4 && !(n%100>=12 && n%100<=14)?"полена":"поленьев");
const fmt=n=>n.toLocaleString("ru-RU",{maximumFractionDigits:2});
const nextSky=s=>game.sky({day:s.day+1});
const summary=(pairs)=>'<div class="data">'+pairs.map(([x,y])=>`<span>${x}</span><strong>${y}</strong>`).join("")+'</div>';

function landscape(s){
 const weather=game.sky(s), dusk=s.hour>=18, night=s.hour>=21;
 const top=night?"#23434b":dusk?"#c98957":weather.rain?"#889e9a":"#d6bd89";
 const base=night?"#8a938c":dusk?"#f7d597":"#eeddad";
 const pine=(x,y,k,col)=>`<g fill="${col}" transform="translate(${x},${y}) scale(${k})"><path d="M-1 0v-12h-17l10-17h-6l9-15h-5l10-25 11 25H6l9 15h-6l10 17H2V0z"/></g>`;
 const forest=(start,y,seed,col)=>many(49,i=>pine(start+i*21,y+7*Math.sin(i+seed),.37+.53*(1+Math.cos(i*37.31+seed))/2,col));
 const glow=s.fire?"#ffbb57":night?"#9eac9d":"#efe1ac";
 const cabin=(x,y,k)=>`<g transform="translate(${x},${y}) scale(${k})">
 <path fill="#243f39" d="M10 0v-61l41-31 81 37V0z"/><path fill="#81583a" d="M9 0v-61l40-30 41 30V0z"/>
 <path fill="#4a4940" d="M90-61h99V0H90z"/><path fill="#303f36" d="M126-78v-29h14v29zM123-105v-5h20v5z"/>
 ${s.fire?'<path d="M134-112c-16-9 12-11-3-17s-3-12 6-14" stroke="#f6eaca" stroke-width="8" opacity=".52" fill="none" stroke-linecap="round"/>':""}
 ${many(9,i=>`<path stroke="#283b30" stroke-width="1.25" opacity=".62" d="M9 ${-5-i*6}h181"/>`)}
 <path fill="#203932" d="M0-57l48-42h109l44 43H86L48-88 8-54z"/>
 <path fill="#486055" d="M54-94h101l36 33H91z"/><path d="M1-57l47-41 42 39h110" stroke="${weather.frost?"#edf3ea":"#ba9360"}" stroke-width="3" fill="none"/>
 <path fill="#223932" d="M39-74h18v15H39zM106-46h24V0h-24z"/>
 ${[21,56,145,169].map(a=>`<g transform="translate(${a},-44)"><rect width="17" height="27" fill="${glow}" stroke="#ccb996" stroke-width="3"/><path d="M0 10h17M8 0v26" stroke="#28413a" stroke-width="2"/></g>`).join("")}
 </g>`;
 return `<svg viewBox="0 0 1350 190" preserveAspectRatio="xMaxYMid slice" xmlns="http://www.w3.org/2000/svg"><defs>
 <linearGradient id="sky" x2="0" y2="1"><stop stop-color="${top}"/><stop offset="1" stop-color="${base}"/></linearGradient>
 <pattern id="rain" width="27" height="23" patternUnits="userSpaceOnUse"><path d="M19 3l-4 9m-8 3-3 6" stroke="#e1e9da" opacity=".32"/></pattern>
 </defs><rect width="1350" height="190" fill="url(#sky)"/>
 <circle cx="${night?1130:679+Math.min(s.hour-7,12)*17}" cy="${night?43:58-23*Math.sin((s.hour-7)/12*Math.PI)}" r="${night?16:31}" fill="#ffefbe" opacity="${weather.rain ? .28 : .85}"/>
 <path d="M311 116Q468 51 650 87T922 79T1168 64T1432 70V190H300Z" fill="#93997c"/>
 ${forest(370,117,6,"#6e836e")}<path fill="#708169" d="M365 103Q640 82 810 118T1350 92v100H365z"/>
 ${forest(388,133,4,"#426456")}
 <path d="M320 190v-57q210-33 470-2t564-23v87Z" fill="${weather.frost?"#a8b6a1":"#a9985d"}"/>
 <path d="M450 190q129-39 346-57t180 2q-141-3-230 55Z" fill="#c6a567"/>
 ${cabin(754,136,.52)}${pine(880,146,1.57,"#1e453b")}${cabin(916,153,1.13)}
 ${pine(1173,154,2.1,"#264639")}${pine(1227,151,1.84,"#365a4d")}
 <path fill="#35503d" d="M210 190v-41q290-13 420 23T970 157t390-16v60Z"/>
 <path fill="#1c3e33" d="M567 189v-21q126-29 244 6t346-8l200-11v53H567Z"/>
 <path d="M460-5Q578 77 704 32Q977 88 1274 9L1366 33M460 2Q578 89 704 39Q977 107 1274 16L1366 43" stroke="#304035" fill="none" stroke-width="1.25"/>
 <path d="M698 173l6-153m-17 10h34m555 169-2-208m-26 19h53" stroke="#213e35" stroke-width="5"/>
 <g transform="translate(771,176)">
 <path d="M-8 0v-20l35-6 14-27h64l10 26 3 26z" fill="#d3ccb1" stroke="#203930" stroke-width="3" stroke-linejoin="round"/>
 <path fill="#203930" d="M35-26l10-22h24v22zM73-26v-22h28l6 22zM-14-6h136v7H-14zM35-23h2v17h-2zM69-23h2v17h-2zM60-21h7v3h-7z"/>
 <path d="M-7-10h-34l34-9Z" fill="#f3d9a5" opacity=".45"/><path d="M-9-18h7v7h-7z" fill="#fff1b7"/>
 ${[18,94].map(n=>`<circle cx="${n}" r="12" fill="#192d29"/><circle cx="${n}" r="5" fill="#99886a"/>`).join("")}
 ${s.rack?'<path d="M35-61h80v6H35zM45-70h28v9H45z" fill="#243a2b"/>':""}</g>
 <path d="M923 177l455-21m-454 33 454-21" stroke="#162f29" stroke-width="4"/>
 ${many(30,i=>`<path d="M${930+i*16} ${166-i*.8}l1 34" stroke="#172f29" stroke-width="6"/>`)}
 ${weather.rain?'<rect width="1350" height="190" fill="url(#rain)"/>':""}
 </svg>`;
}

function track(before,a) {
 const result=game.step(before,a.id);
 if(result.error) return;
 historyLog.push({id:a.id,title:a.title,before,note:result.note,after:result.state});
 state=result.state;
 if(a.id==="sleep" || state.day!==before.day) tab="work";
 render();
}
function row(item){
 const diff=item.after.cash-item.before.cash;
 return `<div class="between ledger"><time>${game.clock(item.before.hour)}</time><span>${item.title}</span><b class="${diff<0?"price":""}">${diff?(diff>0?"+":"")+rub(diff):""}</b></div>`;
}
function changes(before,after) {
 return Object.entries(vitals).map(([k,name])=>{
   const d=Math.round(after[k])-Math.round(before[k]);
   if(!d)return "";
   return name+" "+(d>0?"+":"")+d;
 }).filter(Boolean).join(" · ");
}
function advice(s) {
 const a=game.road(s);
 if(s.hour>=23) return ["Пора домой",s.fire?"Чем позже ляжешь, тем меньше сил утром.":"Без огня потеряешь 30 сил за ночь."];
 if(s.hunger<15||s.hydration<15||s.energy<20||s.health<25) return ["Сначала передохни","Вода у колонки бесплатна. Если еды нет, Зоя накормит за помощь на кухне."];
 if(s.beds.some(b=>!b.left))return ["Свёкла поспела","Первый ящик сегодня стоит 210 ₽. Четверти хватает на кастрюлю супа."];
 if(s.hour>=16&&!s.fire)return ["Дом выстынет","Растопи печь до сна. Понадобится "+logs(game.fuelCost(s))+"."];
 if(s.older)return ["Не пропадать же добру","Вчерашнее молоко скиснет к утру. Выпей его или продай до 19:00."];
 if(s.beds.some(b=>b.left&&!b.wet))return ["Земля сухая","Грядки без полива за ночь не вырастут. Нужна одна мера из фляги."];
 if(nextSky(s).frost)return ["Завтра подморозит","Оставь на завтра ещё одно полено. На старых шинах придётся ехать в объезд."];
 if(s.trust>=2&&!s.run)return ["Заказ у Валентины",a.pay+" ₽ за рейс, "+a.litres+" л бензина. "+(a.detour?"На старых шинах придётся ехать в объезд.":"Дорога проходима.")];
 if(s.day===1&&!s.mown)return ["Первый заработок","За покос Зоя отдаст сено и 480 ₽. Завтра дождь, потом останется один сухой день."];
 if(!s.sealed) return ["Сквозняк из окна","За 240 ₽ можно утеплить дом и экономить полено при каждой растопке."];
 return ["Куда дальше?","Вода в доме экономит время, а багажник на Ниве приносит 180 ₽ с каждого рейса."];
}
function render(){
 const s=state, w=game.sky(s), next=nextSky(s), actions=game.menu(s);
 $("scene").innerHTML=landscape(s);
 $("day").textContent="День "+s.day+"    /    "+w.title+"   "+(w.temp>=0?"+":"")+w.temp+" °C";
 $("greet").textContent=game.clock(s.hour)+"  ·  "+(s.hour<12?"Утро":s.hour<17?"День":s.hour<22?"Вечер":"Ночь")+" в деревне";
 $("weather").textContent="Завтра "+next.title.toLowerCase()+", "+(next.temp>=0?"+":"")+next.temp+" °C. "+(s.fire?"В печи потрескивают дрова.":"Печь холодная. На ночь нужно "+logs(game.fuelCost(s))+".");
 $("stats").innerHTML=Object.entries(vitals).map(([key,title])=>`<div class="meter ${s[key]<25?"low":""}"><div class="between"><span>${title}</span><span>${Math.round(s[key])}</span></div><div class="bar"><i style="width:${s[key]}%"></i></div></div>`).join("");
 const line=(name,pairs)=>'<div class="micro">'+name+'</div>'+summary(pairs);
 const gear=[s.sealed?"утеплено":"сквозняк",s.pump?"кран":"колонка"];
 $("stores").innerHTML='<h3>В хозяйстве</h3>'+line("Дом · "+gear.join(" / "),[
 ["Питьевая вода",fmt(s.water/2)+" / 2 л"],["Крупа · хлеб",s.grain+" · "+s.bread],["Готовый суп",s.stew+" порц."],["Дрова",logs(s.wood)]])
 +line("Двор",[
 ["Грядки",s.beds.length+" / 3"],["Свёкла",fmt(s.veggies)+" ящ."],["Сено · молоко",s.hay+" · "+game.milk(s)+" л"],["Козы · козлята","2 · "+s.kids]])
 +line("Нива"+(s.rack?" · багажник":""),[["Бензин · шины",s.fuel+" л · "+s.tires+"%"]]);
 $("money").textContent=rub(s.cash);
 $("totals").innerHTML=summary([["Заработано",rub(s.income)],["Потрачено",rub(s.spent)],["Из них на улучшения",rub(s.improved)]]);
 const last=historyLog.at(-1);
 $("last").innerHTML=last?`<b>${last.note}</b><small>${changes(last.before,last.after)}</small>`:"<b>Дом № 7, Берёзовка</b><small>Денег нет. Есть Нива, пара коз и запас крупы. С чего начнёшь?</small>";
 const tip=advice(s);
 $("tip").innerHTML=`<b>${tip[0]}</b>${tip[1]}`;
 $("groups").innerHTML=Object.entries(tabs).map(([k,v])=>`<button data-tab="${k}" aria-pressed="${k===tab}">${v}</button>`).join("");
 let hint="";
 if(tab==="yard")hint=(s.fed?"Козы сыты":"Козы ждут корм")+" · Семена × "+s.seeds+(s.pregnancy?" · До приплода "+s.pregnancy+" ноч.":"")+
 (s.beds.length?"<br>"+s.beds.map((b,i)=>"№"+(i+1)+" "+(b.left?(b.wet?"влажно":"сухо")+" · "+b.left+" ноч.":"готово")).join("  /  "):"");
 if(tab==="work")hint=s.trust>=2?"Валентина доверяет тебе доставку.":"Дней помощи соседям   "+s.trust+" из 2. Затем откроются рейсы.";
 if(tab==="home")hint="Пить и есть можно и в пути. Для готовки нужна горячая печь.";
 if(tab==="shop")hint="Лавка открыта до 19:00. Время на дорогу учтено.";
 if(tab==="build")hint="Материалы и работа своими руками учтены в цене и времени.";
 $("options").innerHTML='<p class="sub" style="margin:0 6px 12px">'+hint+'</p>'+actions.filter(a=>a.group===tab&&!["wait","sleep"].includes(a.id)).map(a=>{
   const money=a.pay?"+ "+rub(a.pay):a.price?"− "+rub(a.price):"";
   const after=!a.lock?game.step(s,a.id).state:null;
   const title=a.lock||changes(s,after);
   return `<button class="choice" data-id="${a.id}" title="${title}" ${a.lock?"disabled":""}><span><b>${a.title}</b><small>${a.lock||a.info}</small></span><span class="meta"><b class="${a.price?"price":""}">${money}</b>${game.duration(a.hours)}</span><span class="arrow">${a.lock?"·":"›"}</span></button>`;
 }).join("");
 const sleep=game.step(s,"sleep");
 const sleepHint=sleep.error||("Спать до утра · силы "+Math.round(sleep.state.energy));
 $("quick").innerHTML=`<button data-id="sleep" class="primary" ${sleep.error?"disabled":""} title="${sleepHint}">${sleep.error?"Лечь с 17:00":sleepHint}</button><button class="ghost" data-id="wait" ${s.hour>=25?"disabled":""}>${s.hour<17?"Дождаться 17:00":"Пропустить "+game.duration(Math.min(1,25-s.hour))}</button>`;
 $("undo").disabled=!last;
 const today=historyLog.filter(i=>i.before.day===s.day);
 $("entries").innerHTML=today.slice(-6).reverse().map(row).join("")||'<p class="sub">Дела и расходы появятся здесь.</p>';
}
function show(title,html){
 $("dialogTitle").textContent=title;
 $("modal").innerHTML=html;
 $("dialog").showModal();
 $("dialog").scrollTop=0;
}
$("close").onclick=()=>$("dialog").close();
$("groups").onclick=e=>{if(e.target.dataset.tab){tab=e.target.dataset.tab;render();}};
function choose(e) {
 const key=e.target.closest('button')?.dataset.id;
 if(!key)return;
 const a=game.menu(state).find(item=>item.id===key);
 if(!a||a.lock)return;
 const out=game.step(state,key);
 if(out.state.rescues>state.rescues || (key==="sleep"&&(!state.fire||out.state.energy<55))) {
   show("Последствия хода",`<p>${out.note}</p><p>${changes(state,out.state)}</p><button class="primary" id="confirm">Всё равно продолжить</button> <button class="ghost" id="back">Вернуться</button>`);
   $("confirm").onclick=()=>{$("dialog").close();track(state,a);};
   $("back").onclick=()=>$("dialog").close();
 }else track(state,a);
}
$("options").onclick=choose; $("quick").onclick=choose;
$("undo").onclick=()=>{if(historyLog.length){state=historyLog.pop().before;render();}};
$("reset").onclick=()=>{
 show("Снова первое утро?","<p>Сбросится только этот пробный маршрут. Игра в Godot останется без изменений.</p><button class='primary' id='restart'>Начать сначала</button>");
 $("restart").onclick=()=>{state=game.initial();historyLog=[];tab="work";$("dialog").close();render();};
};
$("story").onclick=()=>{
 let text="";
 const days=[...new Set(historyLog.map(l=>l.before.day))];
 for(const d of days.reverse()) text+=`<h3>День ${d}</h3>`+historyLog.filter(l=>l.before.day===d).map(row).join("");
 show("Дневник",text||"<p>Выбери первое дело. Здесь появятся все твои решения.</p>");
};
$("rules").onclick=()=>show("Как прожить день",`<p>Нажми на дело, чтобы выполнить его. Время на дорогу и работу уже учтено. Любой ход можно отменить. Прототип хранит партию до перезагрузки страницы.</p>
<h3>Сначала самое важное</h3>
<ul><li>Сытость, вода, силы и здоровье измеряются от 0 до 100. За обычный час уходит 3, 4 и 2 пункта первых трёх запасов. Тяжёлый труд расходует 5, 6 и 6.</li>
<li>Воду у колонки набирают бесплатно. Одна порция — пол-литра. Каша расходует крупу и порцию воды. У печи можно готовить весь день.</li>
<li>Если какой-то запас иссяк, здоровье уходит по 4 пункта в час. При нуле соседи помогут, но день пропадёт. Если совсем туго, помоги Зое на кухне за еду.</li>
<li>С 17:00 можно лечь спать. До 23:00 персонаж отдыхает с обычным расходом, затем спит до 07:00. За каждый час сна возвращается 10 сил. Холодная ночь отнимает 30, сильный голод или жажда утром ещё 20.</li></ul>
<p>Загляни в «Улучшения». Утепление экономит дрова с первой же топки. Воду можно провести позже. Во дворе свёкла созреет после двух ночей с поливом. У сытой пары коз появится молоко. Для приплода сведи пару и корми её две ночи.</p>
<h3>Своя дорога</h3><p>Помоги деревне работой или продажей продуктов в два разных дня. Откроется доставка. Утром четвёртого дня ударит мороз. До него выгодно утеплить дом. Решать тебе, можно продолжать сколько угодно дней.</p>
<p>«Три пути» показывает три примера одной недели и позволяет перенять любое из решений.</p>`);
$("week").onclick=()=>{
 const sims=Object.entries(Routes).map(([name,week])=>({name,...playWeek(game,week)}));
 const max=Math.max(...sims.flatMap(sim=>sim.mornings.map(s=>s.cash)));
 const cards=sims.map(({name,mornings,final:f},i)=>`<div class="scenario"><h3>${name}</h3><strong>${rub(f.cash)}</strong><div class="spark">${mornings.map((s,k)=>`<i title="Вечер ${k+1} · ${rub(s.cash)}" style="height:${Math.max(3,100*s.cash/max)}%"></i>`).join("")}</div>${summary([["Приход",rub(f.income)],["Расход",rub(f.spent)],["Шины",f.tires+"%"],["На заказах",f.worked+" ч"]])}<div class="small">${f.pump?"Вода в доме":"Багажник на Ниве"} · ${f.fuel} л бензина · ${fmt(f.veggies)} ящ. свёклы</div><button data-plan="${i}" class="ghost">Дела по дням</button></div>`).join("");
 show("Три пути за семь дней",`<p>Одинаковые погода и запасы на старте. Столбцы показывают деньги по вечерам. Это примеры, занятия можно сочетать как угодно. Время на заказах включает смены, калым и рейсы.</p><section class="week">${cards}</section><div id="breakdown"></div>`);
 $("modal").onclick=e=>{
   const i=e.target.dataset.plan;
   if(i===undefined||!$("breakdown"))return;
   const sim=sims[i];
   $("breakdown").innerHTML="<h3>"+sim.name+"</h3>"+sim.mornings.map((s,j)=>`<details><summary>День ${j+1} · остаток ${rub(s.cash)}</summary>${sim.steps.filter(it=>it.day===j+1).map(it=>`<div class="between ledger"><time>${game.clock(it.hour)}</time><span>${it.action}</span><b>${rub(it.state.cash)}</b></div>`).join("")}</details>`).join("");
   $("breakdown").scrollIntoView({block:"start"});
 };
};
render();
