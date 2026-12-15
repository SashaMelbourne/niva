extends Node

# The live station is opt-in. The in-memory MP3 window never goes to disk.
const HOST:="retro90.hostingradio.ru"
const DIRECTORY:="user://radio"
const WINDOW:=96000
var player:=AudioStreamPlayer.new()
var driver
var index:=-1
var tracks:=["Ретро FM 90-е","Последняя электричка","Огни за рекой"]
var paths:=["","res://assets/sounds/platform.ogg","res://assets/sounds/lights.ogg"]
var client:=HTTPClient.new()
var buffer:=PackedByteArray()
var frames:=PackedVector2Array()
var requested:=false
var quiet:=0.
var status:=""
var gain:=-10.
var received:=0

func setup(person) -> void:
	driver=person
	add_child(player)
	player.finished.connect(next)
	if DisplayServer.get_name()=="headless":return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIRECTORY))
	for file in DirAccess.get_files_at(DIRECTORY):
		if file.get_extension().to_lower() in ["mp3","ogg","wav"]:
			paths.append(DIRECTORY.path_join(file))
			tracks.append(file.get_basename())

func control(k: int) -> void:
	if k==KEY_T:
		if index<0:tune(0)
		else:off()
	elif k==KEY_N:next()
	else:
		gain=-19. if gain> -9. else gain+4.
		player.volume_db=gain
		driver.life.say("Громкость магнитолы    %d%%"%roundi(db_to_linear(gain)*200.))

func next() -> void:
	tune((index+1)%paths.size())

func off() -> void:
	index=-1
	client.close()
	buffer.clear()
	frames.clear()
	player.stop()
	player.stream=null
	status=""

func tune(i: int) -> void:
	off()
	index=i
	player.volume_db=gain
	if i==0:
		quiet=0.
		received=0
		requested=false
		status="Подключение…"
		if client.connect_to_host(HOST,443,TLSOptions.client())!=OK:fallback()
		return
	var path: String=paths[i]
	if path.begins_with("res:"):player.stream=load(path)
	else:
		match path.get_extension().to_lower():
			"mp3":player.stream=AudioStreamMP3.load_from_file(path)
			"ogg":player.stream=AudioStreamOggVorbis.load_from_file(path)
			"wav":player.stream=AudioStreamWAV.load_from_file(path)
	if not player.stream:
		off()
		driver.life.say("Не удалось прочитать запись")
		return
	status="КАССЕТА   /   %02d"%i
	player.play()

func fallback() -> void:
	tune(1)
	driver.life.say("Нет связи с радио. Включена кассета")

func _process(dt: float) -> void:
	if index<0:return
	if driver.state!=driver.DRIVING and not (driver.life.survival and driver.home.inside and driver.life.s.radio):
		off()
		return
	if index!=0:return
	quiet+=dt
	if quiet>10. or client.poll()!=OK:
		fallback()
		return
	match client.get_status():
		HTTPClient.STATUS_CONNECTED:
			if requested or client.request(HTTPClient.METHOD_GET,"/retro90-128.mp3",["Accept: audio/mpeg"])!=OK:
				fallback()
				return
			requested=true
		HTTPClient.STATUS_BODY:
			if client.get_response_code()!=200:
				fallback()
				return
			var data:=client.read_response_body_chunk()
			if not data.is_empty():
				buffer.append_array(data)
				received+=data.size()
				quiet=0.
		HTTPClient.STATUS_CONNECTING,HTTPClient.STATUS_RESOLVING,HTTPClient.STATUS_REQUESTING:pass
		_:
			fallback()
			return
	if buffer.size()>WINDOW*4:buffer=buffer.slice(-WINDOW*2)
	if frames.is_empty() and buffer.size()>=WINDOW:
		_decode()
	if not frames.is_empty() and player.playing:
		var sink:=player.get_stream_playback() as AudioStreamGeneratorPlayback
		if not sink:return
		var amount:=mini(frames.size(),sink.get_frames_available())
		if amount>0 and sink.push_buffer(frames.slice(0,amount)):
			frames=frames.slice(amount)
			status="ПРЯМОЙ ЭФИР"

func _decode() -> void:
	# MPEG-1 Layer III. Split only on a complete frame boundary.
	var start:=0
	var end:=0
	while start+4<buffer.size():
		if _size(start)>0 and _size(start+_size(start))>0:break
		start+=1
	end=start
	while end<WINDOW:
		var length:=_size(end)
		if length==0 or end+length>buffer.size():break
		end+=length
	if end<=start+4096:
		buffer.clear()
		return
	var audio:=AudioStreamMP3.load_from_buffer(buffer.slice(start,end))
	buffer=buffer.slice(end)
	if not audio:
		fallback()
		return
	var stream:=audio.instantiate_playback()
	stream.start()
	var rate:=AudioServer.get_mix_rate()
	frames=stream.mix_audio(1.,roundi(audio.get_length()*rate))
	stream.stop()
	if frames.is_empty():
		fallback()
		return
	if not player.playing:
		var bus:=AudioStreamGenerator.new()
		bus.mix_rate=rate
		bus.buffer_length=1.6
		player.stream=bus
		player.play()

func _size(at: int) -> int:
	if at+4>buffer.size() or buffer[at]!=255 or (buffer[at+1]&254)!=250:return 0
	var rate: int=[44100,48000,32000,0][(buffer[at+2]>>2)&3]
	var kbps: int=[0,32,40,48,56,64,80,96,112,128,160,192,224,256,320,0][buffer[at+2]>>4]
	if rate==0 or kbps==0:return 0
	return floori(144000.*kbps/rate)+((buffer[at+2]>>1)&1)

func _exit_tree() -> void:
	off()
