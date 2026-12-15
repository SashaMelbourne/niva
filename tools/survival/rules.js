// The paper prototype has its own state. It never loads a Godot save.
const Berezovka = (() => {
  const forecast = [
    { title: "Облачно", temp: 4 }, { title: "Дождь", temp: 3, rain: true },
    { title: "Прояснения", temp: 5 }, { title: "Заморозок", temp: -3, frost: true },
    { title: "Морось", temp: 2, rain: true }, { title: "Ясно", temp: 6 },
    { title: "Туман", temp: 1 }
  ];
  const weekday = s => (s.day-1)%7;
  const sky = s => forecast[weekday(s)];
  const clamp = n => Math.max(0, Math.min(100,n));
  const pad = n => String(n).padStart(2,"0");
  const clock = t => pad(Math.floor(t)%24)+":"+pad(Math.round((t%1)*60));
  const duration = t => [Math.floor(t) ? Math.floor(t)+" ч" : "", t%1 ? t%1*60+" мин" : ""].filter(Boolean).join(" ");
  const copy = s => JSON.parse(JSON.stringify(s));
  const fuelCost = s => 2 + Number(!!sky(s).frost) - Number(s.sealed);
  const road = s => {
    const detour = (sky(s).rain || sky(s).frost) && s.tires<80;
    return {hours:detour?6.5:5, litres:detour?4:3, pay:s.rack?820:640, detour};
  };
  const milk = s => s.fresh+s.older;
  const eatMilk = s => { if (s.older) s.older--; else s.fresh--; };
  const hayNeed = s => s.kids>0 ? 2 : 1;
  const feedPrice = s => Math.max(0,hayNeed(s)-s.hay)*35;
  const initial = () => ({
    day:1, hour:7, cash:0, hunger:62, hydration:66, energy:75, health:100,
    water:3, grain:2, bread:1, stew:0, wood:2, fire:false, sealed:false, pump:false,
    hay:1, fed:false, pregnancy:0, kids:0, fresh:0, older:0,
    veggies:0, crateSold:false, seeds:3, beds:[], fuel:6, tires:72, rack:false,
    shift:false, mown:false, fence:false, run:false, help:false, relaxed:false,
    trust:0, trusted:false, income:0, spent:0, rescues:0, nights:0, firewood:0,
    harvest:0, drives:0, coldNights:0, worked:0, improved:0
  });

  function tick(s, hours, hard=false, asleep=false) {
    for(let i=0; i<hours*4; i++) {
      s.hour+=.25;
      s.hunger=clamp(s.hunger-(asleep?1:hard?5:3)/4);
      s.hydration=clamp(s.hydration-(asleep?1.5:hard?6:4)/4);
      if(!asleep) s.energy=clamp(s.energy-(hard?6:2)/4);
      if(!s.hunger || !s.hydration || (!s.energy && !asleep)) s.health=clamp(s.health-1);
      if(!s.health) return false;
    }
    return true;
  }

  function dawn(s,rescue=false) {
    const events=[];
    const slept=Math.min(8,31-s.hour);
    if(!rescue) rescue = !tick(s,31-s.hour-slept) || !tick(s,slept,false,true);
    if(!s.fire) s.coldNights++;
    if(rescue) {
      s.rescues++;
      s.health=32; s.energy=38; s.hunger=38; s.hydration=45;
      events.push("Соседи помогли добраться домой. День потерян, имущество осталось");
    } else {
      const hungry=s.hunger<10 || s.hydration<10;
      s.energy=clamp(s.energy+10*slept-(!s.fire?30:0)-(hungry?20:0));
      if(s.fire && !hungry && slept>=7) s.health=clamp(s.health+12);
      events.push((s.fire?"Тепло":"Холодная ночь")+", сон "+duration(slept)+", силы "+Math.round(s.energy));
    }
    if(s.older) events.push("Вчерашнее молоко скисло");
    s.older=s.fresh; s.fresh=0;
    if(s.fed) {
      s.fresh++;
      events.push("Удой 1 л");
      if(s.pregnancy && --s.pregnancy===0) {
        s.kids++; events.push("Родился козлёнок");
      }
    }
    for(const bed of s.beds) {
      if(bed.wet && bed.left>0 && --bed.left===0) events.push("Свёкла поспела");
      bed.wet=false;
    }
    s.day++; s.hour=7; s.nights++;
    for(const flag of ["fed","fire","shift","run","help","relaxed","trusted","crateSold"]) s[flag]=false;
    if(!weekday(s)) s.fence=false;
    if(sky(s).rain) for(const bed of s.beds) bed.wet=bed.left>0;
    if(s.pump) s.water=4;
    return events.join(" · ");
  }

  // Price and travel are included in the quote. All checks precede any mutation.
  function menu(s) {
    const list=[];
    function add(id,group,title,hours,info,apply,opts={}) {
      const {price=0, pay=0, hard=false, need="", end=25, service=false, upgrade=false}=opts;
      const weak=hard && (s.hunger<15 || s.hydration<15 || s.energy<20 || s.health<25);
      const late=s.hour+hours>end;
      const lock=need || (s.cash<price ? "Не хватает "+(price-s.cash)+" ₽" :
        late ? (end===25?"Пора спать":"Закончить до "+clock(end)) :
        weak ? "Для тяжёлой работы нужны еда 15, вода 15, силы 20 и здоровье 25" : "");
      list.push({id,group,title,hours,info,apply,price,pay,hard,service,upgrade,lock});
    }
    const meal=(food,water=0)=>p=>{
      p.hunger=clamp(p.hunger+food); p.hydration=clamp(p.hydration+water);
    };
    add("drink","home","Выпить воды",.25,"Пол-литра · +35 воды",p=>{
      p.water--; meal(0,35)(p);
    },{need:!s.water?"Набери воды":s.hydration>90?"Пить пока не хочется":""});
    add("fill","home",s.pump?"Вода из крана":"Сходить к колонке",s.pump ? .25 : .75,
      "Наполнить флягу до 2 л бесплатно",p=>p.water=4,{need:s.water===4?"Фляга полная":""});
    add("bread","home","Съесть ломоть хлеба",.25,"+15 к сытости",p=>{
      p.bread--; meal(15)(p);
    },{need:!s.bread?"Хлеба нет":""});
    add("heat","home","Растопить печь",.5,"До утра · дрова × "+fuelCost(s)+" · можно готовить",p=>{
      p.fire=true; p.wood-=fuelCost(p); p.firewood+=fuelCost(p);
    },{need:s.fire?"Печь уже топится":s.wood<fuelCost(s)?"Наколи дров во дворе":""});
    const kitchen=!s.fire?"Сначала растопи печь":!s.grain?"Нужна гречка":!s.water?"Набери воды":"";
    add("porridge","home","Сварить и съесть кашу",.5,"Крупа и ½ л воды · +38 сытости, +8 воды",p=>{
      p.grain--; p.water--; meal(38,8)(p);
    },{need:kitchen});
    add("cook","home","Сварить суп на два раза",.75,"¼ ящика, крупа и ½ л воды · одна порция сразу",p=>{
      p.grain--; p.water--; p.veggies-=.25; p.stew++; meal(44,14)(p);
    },{need:kitchen || (!s.veggies?"Нужен ящик свёклы":s.stew?"Доешь вчерашний суп":"")});
    if(s.stew) add("stew","home","Доесть суп",.25,"+44 сытости, +14 воды",p=>{p.stew--;meal(44,14)(p);});
    if(milk(s)) add("drinkMilk","home","Выпить молока",.25,"1 л · +22 сытости, +12 воды",p=>{eatMilk(p);meal(22,12)(p);});
    add("rest","home","Почитать у окна",1,"Раз в день · +18 сил после отдыха",p=>p.energy=clamp(p.energy+18),
      {need:s.relaxed?"Сегодня уже отдыхал":""});
    add("wood","yard","Наколоть дров",1.5,"Четыре полена из запаса чурбаков",p=>p.wood+=4,{hard:true});
    const seedPrice=s.seeds?0:25;
    add("sow","yard","Засеять грядку",1.25,"Свёкла · две политые ночи до сбора",p=>{
      if(p.seeds) p.seeds--; p.beds.push({left:2,wet:!!sky(p).rain});
    },{hard:true,price:seedPrice,need:s.beds.length===3?"Все три грядки заняты":""});
    add("water","yard","Полить все грядки",.5,"Одна мера воды · дождь поливает бесплатно",p=>{
      p.water--; for(const b of p.beds) b.wet=b.left>0;
    },{need:!s.beds.some(b=>!b.wet && b.left)?"Нет сухих посевов":!s.water?"Набери воды":""});
    const ripe=s.beds.filter(b=>!b.left).length;
    add("pick","yard","Собрать свёклу",.5* Math.max(1,ripe),"По ящику с каждой спелой грядки",p=>{
      p.veggies+=ripe; p.harvest+=ripe; p.beds=p.beds.filter(b=>b.left);
    },{need:!ripe?"Ничего не созрело":"",hard:true});
    add("feed","yard","Покормить коз",.5,"Сено × "+hayNeed(s)+" · недостающее купим по 35 ₽",p=>{
      p.hay=Math.max(0,p.hay-hayNeed(p)); p.fed=true;
    },{price:feedPrice(s),need:s.fed?"Козы уже сыты":""});
    add("breed","yard","Свести пару",.5,"Две сытые ночи до приплода",p=>p.pregnancy=2,
      {need:s.pregnancy?"Осталось сытых ночей — "+s.pregnancy:s.kids>=2?"В загоне тесно":!s.fed?"Сначала покорми коз":""});
    add("mow","work","Скосить траву у Зои",4,"Два тюка сена · до первого заморозка",p=>{
      p.hay+=2;p.mown=true;
    },{pay:480,hard:true,service:true,end:18,need:s.mown?"Участок скошен":s.day>3?"Сезон покоса окончен":sky(s).rain?"В дождь косить нельзя":""});
    add("fence","work","Починить соседский забор",3,"Один заказ на неделе · доски у хозяина",p=>p.fence=true,
      {pay:290,service:true,hard:true,end:18,need:s.fence?"Следующий заказ на новой неделе":""});
    add("shift","work","Смена в сельпо",5,"Выложить товар · одна смена в день",p=>p.shift=true,
      {pay:350,service:true,end:19,need:s.shift?"Смена закрыта":""});
    const trip=road(s);
    add("drive","work","Отвезти заказ на Ниве",trip.hours,(trip.detour?"Объезд":"Короткий путь")+" · "+trip.litres+" л · −8 п. шин",p=>{
      p.fuel-=trip.litres; p.tires-=8; p.run=true; p.drives++;
    },{pay:trip.pay,service:true,end:18,need:s.run?"Рейс уже выполнен":s.trust<2?"Помоги деревне в два разных дня":s.tires<20?"Нужны новые шины":s.fuel<trip.litres?"Заправься в лавке":""});
    add("help","work","Помочь Зое на кухне",1,"Взамен обед и питьё · даже без денег",p=>{
      p.help=true; meal(42,35)(p); p.energy=clamp(p.energy+10);
    },{need:s.help?"Сегодня уже помогал":s.cash>=45 && s.hunger>=15 && s.hydration>=15 && s.energy>=20?"На случай нужды":""});
    const store={end:19};
    add("grain","shop","Гречка",.5,"Три порции для каши или супа",p=>p.grain+=3,{price:96,...store});
    add("loaf","shop","Батон",.5,"Два перекуса · не нужна печь",p=>p.bread+=2,{price:45,...store});
    add("fuel","shop","Бензин в канистре",.75,"Три литра по 60 ₽ · можно принести пешком",p=>p.fuel+=3,{price:180,...store});
    add("sell","shop","Сдать ящик свёклы",.5,s.crateSold?"Сегодня только оптовая цена":"Первый ящик за день по полной цене",p=>{p.veggies--;p.crateSold=true;},
      {pay:s.crateSold?95:210,service:true,need:s.veggies<1?"Нужен целый ящик": "",...store});
    add("milk","shop","Продать молоко",.5,"Сдать весь запас · 88 ₽ за литр",p=>{p.fresh=0;p.older=0;},
      {pay:88*milk(s),service:true,need:!milk(s)?"Нет молока": "",...store});
    add("kid","shop","Продать козлёнка",1,"Оставить взрослую пару",p=>p.kids--,
      {pay:430,service:true,need:!s.kids?"Пока нет козлят":"",...store});
    add("seal","build","Утеплить окна",2,"На одно полено меньше каждую топку",p=>p.sealed=true,
      {price:240,hard:true,upgrade:true,need:s.sealed?"Окна утеплены":""});
    add("pump","build","Провести воду",3,"Полная фляга по утрам · набор за 15 минут",p=>{p.pump=true;p.water=4;},
      {price:1250,hard:true,upgrade:true,need:s.pump?"Вода проведена":""});
    add("tires","build","Сменить комплект шин",2,"Четыре шины по 320 ₽ · протектор 100",p=>p.tires=100,
      {price:1280,hard:true,upgrade:true,need:s.tires===100?"Шины новые":""});
    add("rack","build","Поставить багажник",2,"Больше груза · +180 ₽ за рейс",p=>p.rack=true,
      {price:1650,hard:true,upgrade:true,need:s.rack?"Багажник установлен":""});
    add("sleep","home","Спать до семи утра",0,"Сон до 8 часов. Оставшееся время пройдёт за отдыхом",()=>{},
      {need:s.hour<17?"Ложиться можно с 17:00":""});
    add("wait","home","Провести время дома",s.hour<17?17-s.hour:Math.min(1,25-s.hour),
      s.hour<17?"Отдых до 17:00 · обычный расход сил":"Без работы · обычный расход сил",()=>{},
      {need:s.hour>=25?"Пора спать":""});
    return list;
  }
  function step(input,id) {
    const a=menu(input).find(v=>v.id===id);
    if(!a || a.lock) return {state:input,error:a?.lock||"Нет такого действия"};
    const s=copy(input);
    let note=a.title;
    if(id==="sleep") note=dawn(s);
    else if(!tick(s,a.hours,a.hard)) note=dawn(s,true);
    else {
      s.cash+=a.pay-a.price; s.income+=a.pay; s.spent+=a.price;
      a.apply(s);
      if(a.service && !s.trusted) {
        s.trust++;s.trusted=true;
        if(s.trust===2) note+=" · Теперь доступны рейсы";
      }
      if(a.pay && a.group==="work") s.worked+=a.hours;
      if(a.upgrade) s.improved+=a.price;
      if(id==="rest") s.relaxed=true;
    }
    return {state:s,note};
  }
  return {initial,menu,step,sky,road,milk,clock,duration,fuelCost};
})();
if(typeof module!=="undefined") module.exports=Berezovka;
