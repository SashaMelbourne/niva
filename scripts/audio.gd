extends Node

var motor: AudioStreamPlayer
var wind: AudioStreamPlayer
var gravel: AudioStreamPlayer
var mud: AudioStreamPlayer
var creak: AudioStreamPlayer
var impact: AudioStreamPlayer
var scrape: AudioStreamPlayer
var foley: Dictionary={}
var birds: AudioStreamPlayer
var yard: AudioStreamPlayer
var cooldown:=1.
var next_call:=11.
var rng:=RandomNumberGenerator.new()

func track(file: String,db: float,loop:=true) -> AudioStreamPlayer:
	var player:=AudioStreamPlayer.new()
	var sample:=load("res://assets/sounds/"+file+".wav") as AudioStreamWAV
	if loop:
		sample.loop_mode=AudioStreamWAV.LOOP_FORWARD
		sample.loop_begin=0
		sample.loop_end=roundi(sample.get_length()*sample.mix_rate)
	player.stream=sample
	player.volume_db=db
	add_child(player)
	if loop:player.play()
	return player

func _ready() -> void:
	motor=track("motor",-20.)
	wind=track("wind",-24.)
	gravel=track("wheels",-70.)
	mud=track("clay",-70.)
	creak=track("spring",-22.,false)
	impact=track("impact",-10.,false)
	scrape=track("scrape",-75.)
	foley["open"]=track("open",-18.,false)
	foley["close"]=track("close",-13.,false)
	foley["step"]=track("step",-20.,false)
	foley["dig"]=track("step",-14.,false)
	foley["rustle"]=track("step",-23.,false)
	foley["splash"]=track("splash",-18.,false)
	for id in ["metal","chop","hammer","swish"]:foley[id]=track(id,-12.,false)
	birds=track("crow",-32.,false)
	yard=track("yard",-29.,false)

func play_action(event: String) -> void:
	var player:=foley[event] as AudioStreamPlayer
	player.pitch_scale=rng.randf_range(.89,1.14) if event in ["step","splash"] else rng.randf_range(.96,1.03)
	if event=="dig":player.pitch_scale=.64
	if event=="rustle":player.pitch_scale=1.35
	player.play()

func mix_car(car,delta: float,indoors:=false) -> void:
	wind.volume_db=move_toward(wind.volume_db,-42. if indoors else -24.,delta*28.)
	yard.volume_db=-42. if indoors else -29.
	birds.volume_db=-45. if indoors else -32.
	var v:=absf(car.speed)
	if car.damage.sound_hit>0.:
		impact.volume_linear=.66*car.damage.sound_hit
		impact.pitch_scale=1.16-.24*car.damage.sound_hit
		impact.play()
		car.damage.sound_hit=0.
	scrape.volume_linear=.32*car.damage.sound_rub
	scrape.pitch_scale=clampf(.66+v*.061,.62,1.66)
	motor.pitch_scale=clampf(car.rpm/1200.,.55,3.8)
	var level:=lerpf(-20.,-11.,absf(car.drive)) if car.motor_on else -75.
	motor.volume_db=move_toward(motor.volume_db,level,delta*89.)
	gravel.pitch_scale=clampf(.61+v*.061,.6,1.52)
	gravel.volume_linear=clampf(v*.046,0.,.28)*(1.-car.mud*.71)*(1.-.61*car.grass_contact)
	mud.volume_linear=minf(.46,(car.mud+car.wet+.16*car.grass_contact)*(.04*v+.027*car.slip))
	mud.pitch_scale=clampf(.76+v*.064,.68,1.77)
	cooldown-=delta
	if cooldown<0 and car.bump>.012 and v>1.82:
		creak.pitch_scale=rng.randf_range(.62,1.19)
		creak.play()
		cooldown=rng.randf_range(.93,3.8)
	next_call-=delta
	if next_call<=0.:
		var visitor:=birds if rng.randf()<.65 else yard
		visitor.pitch_scale=rng.randf_range(.72,1.06)
		visitor.play()
		next_call=rng.randf_range(16.,38.)


func silence() -> void:
	for player in get_children():
		if player is AudioStreamPlayer:
			player.stop()
			player.stream=null

func _exit_tree() -> void:
	silence()
