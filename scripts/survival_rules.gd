# Costs are in game minutes. finish_order is the only commit point for paid work.
extends "res://scripts/homestead.gd"

const WEATHER:=[["Облачно",4],["Дождь",3],["Прояснения",5],["Заморозок",-3],["Морось",2],["Ясно",6],["Туман",1]]
const SEASONS:=["Осень","Зима","Весна","Лето"]
const WHEELS:=["Левая передняя","Правая передняя","Левая задняя","Правая задняя"]
const DAILY:=["help","relaxed","shift","run","trusted","crate","bathed","dinner","catch","sawmill","snow","mechanic","fair","seedling"]
const ORDER:={
	# title, minutes, cost, income, description
	"heat":["Растопить печь",30,0,0,"Тепло до утра"],
	"porridge":["Сварить кашу",30,0,0,"Гречка, ½ л воды   ·   +38 еды, +8 воды"],
	"soup":["Свекольник на два раза",45,0,0,"¼ ящика, крупа, ½ л воды   ·   +44 еды, +14 воды"],
	"eggs":["Яичница",30,0,0,"Яйца из сумки   ·   +36 еды"],
	"tea":["Заварить чай",15,0,0,"Чай, ½ л воды   ·   +42 воды, +6 сил"],
	"fishmeal":["Уха",30,0,0,"Одна рыба, ½ л воды   ·   +46 еды, +18 воды"],
	"drink":["Выпить воды",15,0,0,"Из фляги, ½ л   ·   +35 воды"],
	"bread":["Ломоть хлеба",15,0,0,"+15 еды"],
	"stew":["Доесть суп",15,0,0,"+44 еды, +14 воды"],
	"milkdrink":["Выпить молока",15,0,0,"1 л   ·   +22 еды, +12 воды"],
	"preserves":["Открыть банку",15,0,0,"Запас из погреба   ·   +32 еды, +8 воды"],
	"fill":["Наполнить флягу и ведро",45,0,0,"Бесплатно   ·   2 л и ведро на 3 грядки"],
	"read":["Почитать дневник",60,0,0,"Раз в день   ·   +18 сил за час чтения"],
	"sit":["Посидеть за столом",60,0,0,"Час у окна"],
	"wait":["Провести время дома",60,0,0,"Обычный расход сил"],
	"sleep":["Спать до 07:00",0,0,0,""],
	"wood":["Наколоть дров",90,0,0,"+4 полена из одного чурбака"],
	"feed":["Покормить коз",30,0,0,"Сено или корм по 35 ₽"],
	"breed":["Свести пару",30,0,0,"Две сытые ночи до приплода"],
	"milk":["Подоить коз",30,0,0,"Молоко хранится до второго утра"],
	"sellmilk":["Сдать молоко",30,0,0,"Весь запас по 88 ₽ за литр"],
	"kid":["Продать козлёнка",60,0,430,"Взрослые козы остаются"],
	"grow":["Оставить дойную козу",60,0,0,"Вырастить козлёнка   ·   ещё 1 л молока в день"],
	"pen":["Расширить загон",150,890,0,"Четыре места и вторая дойная коза"],
	"mow":["Скосить траву",240,0,480,"У Зои   ·   веди триммер стрелками или A / D"],
	"fence":["Починить соседский забор",180,0,290,"Раз в неделю   ·   материалы соседа"],
	"help":["Помочь Зое на кухне",60,0,0,"Обед и питьё в трудный день   ·   +10 сил"],
	"shift":["Смена в сельпо",300,0,350,"Разложить продукты до 19:00"],
	"house":["Утеплить окна",120,240,0,"На одно полено меньше каждую ночь"],
	"pump":["Провести воду",180,1250,0,"Фляга и ведро полны по утрам"],
	"tank":["Поставить бак",120,790,0,"Кран орошает сразу все грядки"],
	"irrigate":["Открыть кран",15,0,0,"Полить все грядки из бака"],
	"greenhouse":["Укрыть огород",180,1800,0,"Теплица   ·   овощи растут и зимой"],
	"cellar":["Выкопать погреб",180,1100,0,"Банки с овощами и зимняя продажа"],
	"jar":["Сделать закрутки",60,0,0,"Один ящик   ·   4 банки"],
	"selljar":["Продать четыре банки",30,0,285,"Зимой выше спрос"],
	"mat":["Купить матрас",60,760,0,"После сна ещё +10 сил"],
	"radio":["Поставить радиолу",30,680,0,"T / N / B   ·   музыка дома"],
	"rug":["Постелить ковёр",30,360,0,"Узорный ковёр в доме"],
	"dinner":["Позвать соседей на ужин",120,0,0,"Две порции супа   ·   +1 день доверия, +10 здоровья"],
	"bath":["Построить баню",240,2200,0,"Отдых за одно полено"],
	"wash":["Сходить в баню",60,0,0,"Одно полено   ·   +12 здоровья, +14 сил"],
	"garage":["Утеплить гараж",240,2100,0,"Доступ к ремонту соседских машин"],
	"mechanic":["Перебрать карбюратор",180,0,510,"Гараж   ·   постоянный клиент"],
	"body":["Выправить кузов и фары",120,210,0,"Восстановить стёкла, кузов и свет"],
	"color":["Сменить цвет Нивы",90,460,0,"Выбрать следующую эмаль"],
	"plugs":["Заменить свечи",45,145,0,"Восстановить тягу"],
	"tires":["Заменить четыре шины",120,1280,0,"Новый комплект   ·   100%"],
	"wheel":["Заменить одну шину",30,320,0,""],
	"rack":["Поставить багажник",120,1650,0,"+180 ₽ за каждый рейс"],
	"trailer":["Купить прицеп",150,2350,0,"Крупные заказы и вывоз леса"],
	"hitch":["Прицепить тележку",15,0,0,"Вместимость выше, тяга ниже"],
	"fuel":["Канистра бензина",45,180,0,"3 л с собой   ·   60 ₽ за литр"],
	"pour":["Залить бензин",15,0,0,"Из канистры в бак"],
	"load":["Взять рейс в сельпо",105,0,0,"Загрузить товар у лавки"],
	"longhaul":["Летний сборный рейс",90,0,0,"Забрать товар у пасечника и отвезти в сельпо"],
	"honey":["Принять мёд у пасечника",45,0,0,"Следующая остановка у склада сельпо"],
	"unload":["Сдать груз Валентине",135,0,640,"Выплата зависит от состояния ящиков"],
	"tow":["Вызвать трактор",90,180,0,"Вернуть Ниву к дому № 7"],
	"debt":["Отработать буксировку",120,0,0,"Помочь трактористу у пилорамы"],
	"sawmill":["Помочь на пилораме",120,0,0,"Бесплатно забрать три чурбака"],
	"timber":["Загрузить прицеп",60,0,0,"Восемь чурбаков отвезти к дровнику"],
	"stack":["Разгрузить дрова",45,0,0,"+8 чурбаков в дровник"],
	"catch":["Порыбачить у мостков",120,0,0,"Две рыбы для ухи"],
	"snow":["Расчистить снег",120,0,315,"Зимняя расчистка у Зои"],
	"seedling":["Разнести рассаду",150,0,365,"Весенняя работа для соседей"],
	"fair":["Сдать урожай на ярмарку",60,0,520,"Два ящика свёклы   ·   по выходным"],
	"carrot":["Сдать ящик моркови",30,0,160,"Один ящик"],
	"beet":["Сдать ящик свёклы",30,0,210,"Первый ящик за день дороже"],
	"onion":["Сдать ящик лука",30,0,135,"Быстрый урожай за одну ночь"],
	"dig":["Вскопать",45,0,0,""],"sow":["Посадить",30,0,0,""],"water":["Полить",30,0,0,""],"pick":["Собрать",30,0,0,""]
}
const HEAVY:=["wood","dig","sow","pick","house","pump","tank","garage","bath","cellar","pen","greenhouse","mow","fence","snow","tires","wheel","body","rack","trailer","mechanic"]
const SHOP:=["shift","carrot","beet","onion","sellmilk","kid","selljar","fair","fuel"]
const CLIENT:=["mow","fence","load","unload","snow","mechanic","seedling"]
const CROPS:=["carrot","beet","onion"]
const FOOD:=["drink","bread","milkdrink","stew","preserves"]
const UPGRADES:=["pump","tank","greenhouse","cellar","pen","mat","radio","rug","bath","garage","rack","trailer"]
# Integers for counts. Water is in half-litres and the open beet crate in quarters.
var s:={
	"minute":420.0,"food":62.0,"water":66.0,"strength":75.0,"health":100.0,
	"flask":3,"bucket":3,"bread":1,"stew":0,"fish":0,"jars":0,"logs":5,"seeds":3,
	"growth":[0,0,0],"quarter":0,"pregnancy":0,"doe":false,"ages":[],"older":0,"yield_l":0,
	"fuel":6.0,"can":0.0,"wheels":[.72,.72,.72,.72],"paint":0,"attached":false,"timber":false,
	"cargo":0.0,"honey_stop":false,"quote":0,"owed":0,"blocked":0,"trust":0,"services":{},"flags":{},"built":{},
	"income":0,"spent":0,"rescues":0,"nights":0,"drives":0,"cold":0,"goal":7,"last":-1,"detour":false,"completed":{}
}
var wheel:=0
var mow_score:=0.
var result_text:=""
var restored:=false
var last_impact:=0.

func season(n:=0) -> int:
	return floori((day+n-1)/14.)%4

func sky(n:=0) -> Array:
	var index:=posmod(day-1+n,7)
	var base: Array=WEATHER[index]
	match season(n):
		1:return ["Снег" if index in [1,3,4] else "Мороз",base[1]-12]
		2:return ["Ливень" if index in [2,3] else base[0],base[1]+4]
		3:return ["Ясно" if index==3 else base[0],base[1]+17]
	return base

func rain() -> bool:
	return sky()[0] in ["Дождь","Морось","Ливень"]

func frost() -> bool:
	return sky()[1]<0

func date_label() -> String:
	return "%s   ·   Год %d   /   День %d"%[SEASONS[season()],1+floori((day-1)/56.),1+(day-1)%14]

func clock(minutes:=-1.) -> String:
	var m:=floori(s.minute if minutes<0. else minutes)
	return "%02d:%02d"%[floori(m/60.)%24,m%60]

func built(id: String) -> bool:
	return s.built.has(id)

func done(id: String) -> bool:
	return s.flags.has(id)

func logs_needed() -> int:
	return 2+int(frost())-int(fixed)

func hay_needed() -> int:
	return 1+int(kids>0)+int(s.doe)

func nourish(a: float,b: float,c:=0.,hp:=0.) -> void:
	s.food=clampf(s.food+a,0.,100.)
	s.water=clampf(s.water+b,0.,100.)
	s.strength=clampf(s.strength+c,0.,100.)
	s.health=clampf(s.health+hp,0.,100.)
	energy=roundi(s.strength)

# Clock and sleep forecast share the same integration, stopping at collapse.
func drain(state: Dictionary,minutes: float,heavy:=false,sleeping:=false) -> bool:
	while minutes>.00001:
		var step:=minf(minutes,15.)
		minutes-=step
		var t:=step/60.
		state.minute+=step
		state.food=maxf(0.,state.food-t*(1. if sleeping else (5. if heavy else 3.)))
		state.water=maxf(0.,state.water-t*(1.5 if sleeping else (6. if heavy else 4.)))
		if not sleeping:state.strength=maxf(0.,state.strength-t*(6. if heavy else 2.))
		if state.food<=0. or state.water<=0. or (not sleeping and state.strength<=0.):
			state.health=maxf(0.,state.health-4.*t)
			if state.health<=0.:return false
	return true

func overnight(state: Dictionary) -> bool:
	var sleep_time:=minf(480.,1860.-state.minute)
	if not drain(state,1860.-state.minute-sleep_time) or not drain(state,sleep_time,false,true):return false
	var hungry: bool=state.food<10. or state.water<10.
	var bonus:=10 if built("mat") else 0
	state.strength=clampf(state.strength+sleep_time/6.+bonus-(0 if fire else 30)-(20 if hungry else 0),0.,100.)
	if fire and not hungry and sleep_time>=420.:state.health=minf(100.,state.health+12)
	return true

func prediction() -> String:
	var sim:=s.duplicate()
	if not overnight(sim):return "Опасно   ·   до утра понадобится помощь соседей"
	return "%s   ·   утром силы %d, еда %d, вода %d"%["Тепло" if fire else "Холод −30",roundi(sim.strength),roundi(sim.food),roundi(sim.water)]

func growth_tick() -> void:
	var winter:=season(-1)==1 and not built("greenhouse")
	for bed in garden.beds:
		var i: int=bed.index
		if bed.stage==Bed.WET and not winter:
			s.growth[i]=maxi(0,s.growth[i]-1)
			if s.growth[i]==0:bed.stage=Bed.RIPE
			else:
				bed.stage=Bed.SOWN
				bed.remaining=Bed.TIMES[bed.crop]*.5
		if bed.stage==Bed.SOWN and rain():bed.stage=Bed.WET
		bed.refresh()

func dawn(rescue:=false) -> void:
	var start_minute: float=s.minute
	if not rescue:rescue=not overnight(s)
	trade.advance(1860.-start_minute)
	if not fire:s.cold+=1
	var events: Array[String]=[]
	if rescue:
		s.rescues+=1
		s.health=32.
		s.strength=38.
		s.food=38.
		s.water=45.
		events.append("Соседи отвезли домой. Работа прервана")
	else:events.append(("Тёплая ночь" if fire else "Холодная ночь")+"   ·   силы %d"%roundi(s.strength))
	if s.older>0:events.append("Скисло %d л"%s.older)
	milk-=s.older
	s.older=milk
	s.yield_l=0
	if fed:
		s.yield_l=1+int(s.doe)
		for i in s.ages.size():s.ages[i]+=1
		if s.pregnancy>0:
			s.pregnancy-=1
			if s.pregnancy==0:
				s.ages.append(0)
				kids+=1
				events.append("Родился козлёнок")
	if s.cargo>0.:
		s.cargo=0.
		s.honey_stop=false
		s.blocked=day+1
		events.append("Заказ сорван")
	day+=1
	s.minute=420.
	s.nights+=1
	s.flags.clear()
	fire=0
	fed=false
	expecting=s.pregnancy>0
	if (day-1)%7==0:
		fenced=false
		if season() in [0,3]:mown=false
	if built("pump"):
		s.flask=4
		s.bucket=3
	growth_tick()
	energy=roundi(s.strength)
	if rescue:rescue_home()
	result_text="   ·   ".join(events)

func rescue_home() -> void:
	pass # Provided by the world controller.

func carried_index(item: int) -> Vector2i:
	for i in stock.slots.size():
		if stock.carried[i] and stock.slots[i].has(item):return Vector2i(i,stock.slots[i].find(item))
	return Vector2i(-1,-1)

func has_vegetables() -> bool:
	return garden.stores[0]+garden.stores[1]+garden.stores[2]>0

func at_vehicle(i: int,radius:=10.) -> bool:
	return car.parked and car.position.distance_to(location(i))<radius

func quote(id: String) -> Dictionary:
	var a: Array=ORDER[id]
	var q:={"id":id,"label":a[0],"mins":a[1],"cost":a[2],"pay":a[3],"note":a[4],"lock":""}
	var deadline:=1140 if id in SHOP else (1080 if id in CLIENT else 1500)
	if id in UPGRADES and built(id):q.lock="Уже установлено"
	if id in ["soup","porridge","tea","eggs","fishmeal","jar","dinner"]:
		if not fire:q.lock="Сначала растопи печь"
		elif id in ["soup","porridge","tea","fishmeal"] and not s.flask:q.lock="Наполни флягу"
		elif id in ["soup","porridge"] and not meals:q.lock="Нужна гречка из сельпо"
	if id=="shift" and s.owed>0:q.note="Из оплаты удержат 180 ₽ за трактор"
	if id in DAILY and done(id):q.lock="Сегодня уже сделано"
	match id:
		"heat":
			q.note="До утра   ·   поленьев %d из %d"%[logs_needed(),wood]
			if fire:q.lock="В доме уже тепло"
			elif wood<logs_needed():q.lock="Наколи дров во дворе"
		"drink":
			if not s.flask:q.lock="Фляга пуста. Ищи колонку в J"
			elif s.water>90.:q.lock="Пить пока не хочется"
		"bread":
			if not s.bread:q.lock="Купи батон в сельпо"
		"stew":
			if not s.stew:q.lock="Суп закончился"
		"preserves":
			if not s.jars:q.lock="Нет закруток"
		"milkdrink","sellmilk":
			if milk<=0:q.lock="Сначала подои коз"
			if id=="sellmilk":q.pay=milk*88
			if milk==1:q.note+="   ·   последний литр"
		"fill":
			if d.home.inside:
				q.mins=15
				if not built("pump"):q.lock="Сначала проведи воду или иди к колонке"
			if s.flask==4 and s.bucket==3:q.lock="Фляга и ведро полны"
		"soup":
			if garden.stores[1]==0 and not s.quarter:q.lock="Нужна четверть ящика свёклы"
		"fishmeal":
			if not s.fish:q.lock="Рыбу можно поймать у пруда"
		"tea","eggs":
			if carried_index(11 if id=="tea" else 10).x<0:q.lock="Возьми ингредиенты с собой"
		"dinner":
			if s.stew<2:q.lock="Оставь две порции супа для гостей"
		"read":
			if done("relaxed"):q.note="Сегодня уже читал   ·   без прибавки сил"
		"wait":q.mins=maxi(1,ceili(1020.-s.minute)) if s.minute<1020. else mini(60,floori(1500.-s.minute))
		"sleep":
			q.note=prediction()
			if s.minute<1020.:q.lock="С 17:00   ·   до вечера можно отдохнуть за столом"
		"wood":
			if not s.logs:q.lock="Чурбаки на пилораме   ·   см. J"
		"feed":
			q.cost=maxi(0,hay_needed()-hay)*35
			q.note="Сена нужно %d   ·   запас %d"%[hay_needed(),hay]
			if fed:q.lock="Козы уже сыты"
		"milk":
			if not s.yield_l:q.lock="Накорми коз и дождись утра"
			else:q.note="Сегодня %d л   ·   хранить две ночи"%s.yield_l
		"breed":
			if s.pregnancy:q.lock="Осталось сытых ночей — %d"%s.pregnancy
			elif kids>=(4 if built("pen") else 2):q.lock="В загоне нет места"
			elif not fed:q.lock="Сначала покорми коз"
		"kid":
			if not kids:q.lock="Пока нет козлят"
		"grow":
			if s.doe:q.lock="Уже есть вторая дойная коза"
			elif not built("pen"):q.lock="Сначала расширь загон"
			elif not kids or s.ages[0]<4:q.lock="Козлёнку нужны 4 сытые ночи"
		"mow":
			if mown:q.lock="Лужайка скошена"
			elif not (season()==3 or (season()==0 and (day-1)%14<3)):q.lock="Покос летом и до первого заморозка"
			elif rain():q.lock="В дождь трава слишком сырая"
		"fence":
			if fenced:q.lock="Следующий заказ на новой неделе"
		"help":
			if stock.rubles>=45 and s.food>=15 and s.water>=15 and s.strength>=20:q.lock="Зоя помогает, когда тяжело"
		"house":
			if fixed:q.lock="Уже утеплено"
		"tank":
			if not built("pump"):q.lock="Сначала проведи воду"
		"irrigate":
			if not built("tank"):q.lock="Нужен бак"
			elif not garden.beds.any(func(b):return b.stage==Bed.SOWN):q.lock="Сухих посадок нет"
		"jar":
			if has_vegetables():
				for i in [2,0,1]:
					if garden.stores[i]>0:
						q.note=Bed.NAMES[i]+"   ·   1 ящик на 4 банки"
						break
			if not built("cellar"):q.lock="Нужен погреб"
			elif not has_vegetables():q.lock="Нужен ящик овощей"
		"selljar":
			if season()!=1:q.pay=175
			if s.jars<4:q.lock="Нужно четыре банки"
		"wash":
			if not built("bath"):q.lock="Нужна баня"
			elif not wood:q.lock="Нужно одно полено"
		"mechanic":
			if not built("garage"):q.lock="Нужен тёплый гараж"
			elif s.trust<4:q.lock="Помоги соседям в четыре разных дня"
		"body":
			q.note="Вмятины %d   ·   фары %d/2"%[car.damage.dents,2-int(car.damage.broken.x+car.damage.broken.y)]
			if repainted and not car.damage.dents and not car.damage.marks:q.lock="Кузов цел"
		"plugs":
			q.note="Ресурс %d%%   ·   восстановить тягу"%roundi(car.ignition*100)
			if car.ignition>=.999:q.lock="Свечи новые"
		"tires":
			if car.tread>=.999:q.lock="Шины новые"
		"wheel":
			q.label=WHEELS[wheel]+" шина"
			q.note="Протектор %d%%   ·   1 — 4 выбрать колесо"%roundi(s.wheels[wheel]*100)
			if s.wheels[wheel]>=.999:q.lock="Новая   ·   1 — 4 выбрать колесо"
		"hitch":
			if not built("trailer"):q.lock="Купи прицеп"
			if s.attached:q.label="Отцепить тележку"
			if s.timber or s.cargo>0.:q.lock="Сначала сдай груз"
		"fuel":
			if s.can+3.> (12. if carried_index(14).x>=0 else 6.):q.lock="Перелей бензин в бак"
		"pour":
			q.note="Канистра %.1f л   ·   бак %.1f / 42 л"%[s.can,s.fuel]
			if s.can<=0.:q.lock="Купи бензин у лавки или на складе"
			elif s.fuel>=42.:q.lock="Бак полон"
		"load","longhaul":
			var pay:=640+420*int(id=="longhaul")+180*int(built("rack"))+260*int(s.attached)+90*int(season()==1)
			q.note="Выгрузить к 18:00   ·   до %d ₽   ·   бак %.1f л"%[pay,s.fuel]
			q.freight=pay
			deadline=840 if id=="longhaul" else 900
			if id=="longhaul" and season()!=3:q.lock="Летом заезжай за мёдом"
			elif id=="longhaul" and s.drives<2:q.lock="Пасечник ждёт после двух рейсов"
			elif id=="longhaul" and s.fuel<6.:q.lock="На дальний рейс нужно не меньше 6 л"
			elif done("run") or s.cargo>0.:q.lock="Один рейс в день"
			elif s.blocked==day:q.lock="После срыва сначала помоги соседям"
			elif s.trust<2:q.lock="Помоги деревне в два разных дня"
			elif s.timber:q.lock="Разгрузи прицеп"
			elif car.tread<.2:q.lock="Протектор ниже 20%"
			elif s.fuel<3.:q.lock="Для рейса нужно от 3 л бензина"
			elif not at_vehicle(4):q.lock="Подгони Ниву к лавке"
		"honey":
			deadline=900
			if not s.honey_stop or not s.cargo:q.lock="Возьми летний рейс у овощной лавки"
			elif not at_vehicle(18):q.lock="Подгони Ниву к пасеке"
		"unload":
			q.pay=roundi(s.quote*s.cargo)
			q.note="Груз %d%%   ·   до 18:00"%roundi(s.cargo*100)
			if s.cargo<=0.:q.lock="Рейсы от овощной лавки у дома № 7"
			elif s.honey_stop:q.lock="Сначала забери мёд на пасеке"
			elif not at_vehicle(14):q.lock="Подгони Ниву к складу"
		"tow":
			if stock.rubles<180:
				q.cost=0
				q.note="В долг   ·   отработай на пилораме"
			if s.cargo>0.:q.note+="   ·   потеря заказа"
		"debt":
			if not s.owed:q.lock="Долгов нет"
		"timber":
			if s.timber or s.cargo>0.:q.lock="Сначала разгрузись"
			elif not s.attached or not at_vehicle(15):q.lock="Нужна Нива с прицепом у пилорамы"
		"stack":
			if not s.timber or not at_vehicle(10,14.):q.lock="Подгони прицеп с пилорамы"
		"catch":
			if season()==1:q.lock="Пруд замёрз"
		"snow":
			if season()!=1:q.lock="Зимняя работа"
		"seedling":
			if season()!=2:q.lock="Весенняя работа"
		"fair":
			if season()!=0 or day%7 not in [6,0]:q.lock="Суббота и воскресенье осенью"
			elif garden.stores[1]<2:q.lock="Нужно два ящика свёклы"
		"carrot","beet","onion":
			if garden.stores[CROPS.find(id)]<1:q.lock="Нужен целый ящик"
			if id=="beet" and done("crate"):q.pay=95
		"dig","sow","water":
			if season()==1 and not built("greenhouse"):q.lock="Для зимних посадок нужна теплица"
			if id=="sow" and not s.seeds:q.cost=25
			if id=="water":
				if not s.bucket and not built("tank"):q.lock="Набери ведро воды у колонки"
				if built("tank"):q.mins=15
	if q.lock.is_empty():
		if stock.rubles<q.cost:q.lock="Не хватает %d ₽"%(q.cost-stock.rubles)
		elif s.minute+q.mins>deadline:q.lock="Закончить до "+clock(deadline)
		elif id in HEAVY and (s.food<15 or s.water<15 or s.strength<20 or s.health<25):
			q.lock="Нужны еда 15, вода 15, силы 20, здоровье 25"
	return q

func spend(minutes: float,heavy:=false) -> bool:
	var start_minute: float=s.minute
	var ok:=drain(s,minutes,heavy)
	trade.advance(s.minute-start_minute)
	energy=roundi(s.strength)
	if not ok:dawn(true)
	return ok

func trust(id: String) -> void:
	s.services[id]=s.services.get(id,0)+1
	if s.blocked==day and id in ["shift","fence","snow","mow","mechanic"]:s.blocked=0
	if not done("trusted"):
		s.trust+=1
		s.flags.trusted=true
		if s.trust==2:result_text+="   ·   Валентина ждёт груз из лавки!"

func finish_order(q: Dictionary) -> void:
	var id: String=q.id
	if not q.lock.is_empty():
		result_text=q.lock
		return
	if id=="sleep":
		dawn()
		return
	if not spend(q.mins,id in HEAVY):return
	var pay: int=q.pay
	if id=="shift" and s.owed>0:
		pay-=180
		s.owed-=1
	stock.rubles+=pay-q.cost
	s.income+=pay
	s.spent+=q.cost
	if id in DAILY:s.flags[id]=true
	if id in UPGRADES:s.built[id]=true
	s.completed[id]=true
	result_text=q.label
	if q.cost:result_text+="   −%d ₽"%q.cost
	if pay:result_text+="   +%d ₽"%pay
	match id:
		"heat":
			wood-=logs_needed()
			fire=1
			result_text="В доме тепло до утра"
		"porridge","soup","tea","fishmeal","eggs":
			if id!="eggs":s.flask-=1
			if id in ["porridge","soup"]:meals-=1
			if id in ["tea","eggs"]:
				var at:=carried_index(10 if id=="eggs" else 11)
				stock.slots[at.x][at.y]=-1
			match id:
				"porridge":nourish(38,8)
				"soup":
					if not s.quarter:
						garden.stores[1]-=1
						s.quarter=4
					s.quarter-=1
					s.stew+=1
					nourish(44,14)
				"tea":nourish(0,42,6)
				"fishmeal":
					s.fish-=1
					nourish(46,18)
				"eggs":nourish(36,0)
		"drink":
			s.flask-=1
			nourish(0,35)
		"bread":
			s.bread-=1
			nourish(15,0)
		"stew":
			s.stew-=1
			nourish(44,14)
		"preserves":
			s.jars-=1
			nourish(32,8)
		"milkdrink":
			s.older=maxi(0,s.older-1)
			milk-=1
			nourish(22,12)
		"sellmilk":
			s.older=0
			milk=0
		"fill","pump":
			s.flask=4
			s.bucket=3
		"read":
			if not done("relaxed"):
				nourish(0,0,18)
				s.flags.relaxed=true
		"wood":
			s.logs-=1
			wood+=4
			result_text="Дрова сложены   ·   +4 полена"
		"feed":
			hay=maxi(0,hay-hay_needed())
			fed=true
		"breed":
			s.pregnancy=2
			expecting=true
		"milk":
			milk+=s.yield_l
			s.yield_l=0
		"kid","grow":
			kids-=1
			if id=="grow":
				s.ages.pop_front()
				s.doe=true
			else:s.ages.pop_back()
		"mow":
			mown=true
			var bales:=2+int(mow_score>.72)
			hay+=bales
			result_text="Зоя заплатила 480 ₽   ·   сено × %d"%bales
		"fence":fenced=true
		"help":nourish(42,35,10)
		"house":fixed=true
		"irrigate":irrigate()
		"jar":
			for i in [2,0,1]:
				if garden.stores[i]>0:
					garden.stores[i]-=1
					break
			s.jars+=4
		"selljar":s.jars-=4
		"dinner":
			s.stew-=2
			nourish(44,14,0,10)
		"wash":
			wood-=1
			nourish(0,0,14,12)
		"body":
			car.damage.restore_body()
			repainted=true
			car.enamel.set_shader_parameter("repainted",true)
		"color":s.paint=(s.paint+1)%4
		"plugs":car.ignition=1.
		"tires":s.wheels.fill(1.)
		"wheel":s.wheels[wheel]=1.
		"hitch":s.attached=not s.attached
		"fuel":s.can+=3.
		"pour":
			var litres:=minf(s.can,42.-s.fuel)
			s.fuel+=litres
			s.can-=litres
		"load","longhaul":
			s.cargo=1.
			s.honey_stop=id=="longhaul"
			s.quote=q.freight
			s.flags.run=true
			s.detour=(rain() or frost()) and car.tread<.8
			s.goal=18 if s.honey_stop else 14
			result_text="Заедь на пасеку до 15:00" if s.honey_stop else "Ящики загружены   ·   выгрузи у сельпо до 18:00"
		"honey":
			s.honey_stop=false
			s.goal=14
			result_text="Мёд загружен   ·   успей в сельпо до 18:00"
		"unload":
			s.cargo=0.
			s.drives+=1
		"tow":
			if s.cargo>0.:s.blocked=day+1
			s.cargo=0.
			s.honey_stop=false
			if not q.cost:s.owed+=1
			return_car()
		"debt":s.owed-=1
		"sawmill":s.logs+=3
		"timber":s.timber=true
		"stack":
			s.timber=false
			s.logs+=8
		"catch":s.fish+=2
		"fair":garden.stores[1]-=2
		"carrot","beet","onion":
			garden.stores[CROPS.find(id)]-=1
			if id=="beet":s.flags.crate=true
		"sow":s.seeds=maxi(0,s.seeds-1)
		"water":
			if built("tank"):irrigate()
			else:s.bucket-=1
	if q.pay>0 or id in ["dinner","debt"]:trust(id)
	if id in FOOD or id in ["soup","porridge","eggs","help","fishmeal","tea"]:
		result_text="Сытость %d   ·   вода %d   ·   силы %d"%[roundi(s.food),roundi(s.water),energy]

func return_car() -> void:
	pass

func irrigate() -> void:
	for bed in garden.beds:
		if bed.stage==Bed.SOWN:
			bed.stage=Bed.WET
			bed.refresh()

func plot_order(bed) -> String:
	return ["dig","sow","water","","pick"][bed.stage]

func plot_prompt(bed) -> String:
	if bed.stage==Bed.WET:return "%s   ·   полито   ·   ночей %d"%[Bed.NAMES[bed.crop],s.growth[bed.index]]
	var q:=quote(plot_order(bed))
	if q.lock!="":return q.lock
	var line: String=q.label
	if bed.stage==Bed.DUG:line+=" "+Bed.NAMES[garden.crop]+("   −25 ₽" if q.cost else "")
	if bed.stage==Bed.SOWN and built("tank"):line="Полить из бака"
	return "E   %s   ·   до %s"%[line,clock(s.minute+q.mins)]

func can_garden(bed) -> bool:
	var why: String=quote(plot_order(bed)).lock
	if why!="":say(why)
	return why==""

func finish_plot(bed) -> void:
	var id:=plot_order(bed)
	var q:=quote(id)
	var today:=day
	finish_order(q)
	if day==today and q.lock=="":
		if id=="pick":
			garden.stores[bed.crop]+=1
			result_text=Bed.NAMES[bed.crop]+"   ·   +1 ящик"
		if id!="water" or not built("tank"):bed.advance(garden.crop)
		if id=="sow":
			s.growth[bed.index]=1 if bed.crop==2 else 2
			bed.remaining=Bed.TIMES[bed.crop]
			if rain():bed.stage=Bed.WET
		if id=="water" and s.growth[bed.index]==1 and bed.crop!=2:bed.remaining=Bed.TIMES[bed.crop]*.5
	bed.refresh()
	publish()

func publish() -> void:
	say(result_text)
	trade.save()
