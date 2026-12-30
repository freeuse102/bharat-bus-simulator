extends Node
## Upgraded Studio AudioManager (Purani Haveli v2.0 architecture + Authentic Indian Bus Audio!):
## - 10 pooled AudioStreamPlayer voices for overlapping footsteps, impacts, chimes & valves
## - Looping compressed OGG Vorbis beds (Meta Oculus Audio Pack 1, CC BY 4.0)
## - Real recorded Oculus engine loop pitched to heavy 6-cylinder Indian diesel / Volvo turbo hum
## - Rich multi-harmonic Indian dual-tone air-pressure horn, musical brass fanfare, air brake & pneumatic doors
## - Cabin indoor vs outdoor muffling & dynamic rain/ambience fading!

var _sfx_cache: Dictionary = {}
var _step_streams: Dictionary = {}
var _sfx_pool: Array[AudioStreamPlayer] = []

var _engine_player: AudioStreamPlayer
var _engine_sub_player: AudioStreamPlayer
var _ambience_player: AudioStreamPlayer
var _rain_player: AudioStreamPlayer
var _cabin_player: AudioStreamPlayer

var _current_bus_type: String = ""
var _muted: bool = false
var _cabin_muffled: bool = false
var _rain_active: bool = true

var _engine_target_db: float = -80.0
var _rain_target_db: float = -18.0
var _amb_target_db: float = -22.0
var _cabin_target_db: float = -80.0

const POOL_SIZE := 10

const SINGLE_SOUNDS := {
	# Authentic Indian Highway Horns & Pneumatic Bus SFX
	"horn": "res://assets/audio/horn_indian.wav",
	"horn_musical": "res://assets/audio/horn_musical.wav",
	"horn_traffic": "res://assets/audio/horn_traffic.wav",
	"air_brake": "res://assets/audio/air_brake.wav",
	"door": "res://assets/audio/door_pneumatic.wav",
	"ticket": "res://assets/audio/ticket_ding.wav",
	"tick": "res://assets/audio/indicator_tick.wav",
	# Real Recorded Studio Audio (Oculus Audio Pack 1, CC BY 4.0)
	"amb_night": "res://assets/audio/sfx/amb_night.ogg",
	"amb_rain": "res://assets/audio/sfx/amb_rain.ogg",
	"amb_cabin": "res://assets/audio/sfx/amb_cabin.ogg",
	"engine_start": "res://assets/audio/sfx/engine_start.ogg",
	"engine_loop": "res://assets/audio/sfx/engine_loop.ogg",
	"door_open": "res://assets/audio/sfx/door_open.ogg",
	"door_close": "res://assets/audio/sfx/door_close.ogg",
	"switch_click": "res://assets/audio/sfx/switch_click.ogg",
	"impact_metal": "res://assets/audio/sfx/impact_metal.ogg",
	"impact_heavy": "res://assets/audio/sfx/impact_heavy.ogg",
	"coin_chime": "res://assets/audio/sfx/coin_chime.ogg",
	"air_whoosh": "res://assets/audio/sfx/air_whoosh.ogg",
	"trip_victory": "res://assets/audio/sfx/trip_victory.ogg",
}

const STEP_VARIANTS := {
	"concrete": [
		"res://assets/audio/sfx/step_concrete_1.ogg",
		"res://assets/audio/sfx/step_concrete_2.ogg",
	],
	"wood": [
		"res://assets/audio/sfx/step_wood_1.ogg",
		"res://assets/audio/sfx/step_wood_2.ogg",
	],
	"grass": [
		"res://assets/audio/sfx/step_grass_1.ogg",
	],
}


func _ready() -> void:
	for k in SINGLE_SOUNDS.keys():
		var path: String = SINGLE_SOUNDS[k]
		if ResourceLoader.exists(path):
			var st := load(path) as AudioStream
			if st != null:
				if k in ["amb_night", "amb_rain", "amb_cabin", "engine_loop"]:
					if st is AudioStreamOggVorbis:
						st.loop = true
				_sfx_cache[k] = st

	for cat in STEP_VARIANTS.keys():
		var arr: Array[AudioStream] = []
		for p in STEP_VARIANTS[cat]:
			if ResourceLoader.exists(p):
				var st := load(p) as AudioStream
				if st != null:
					arr.append(st)
		_step_streams[cat] = arr

	_engine_player = AudioStreamPlayer.new()
	_engine_sub_player = AudioStreamPlayer.new()
	_ambience_player = AudioStreamPlayer.new()
	_rain_player = AudioStreamPlayer.new()
	_cabin_player = AudioStreamPlayer.new()
	for lp in [_engine_player, _engine_sub_player, _ambience_player, _rain_player, _cabin_player]:
		lp.bus = "Master"
		lp.volume_db = -80.0
		add_child(lp)

	if _sfx_cache.has("amb_night"):
		_ambience_player.stream = _sfx_cache["amb_night"]
	if _sfx_cache.has("amb_rain"):
		_rain_player.stream = _sfx_cache["amb_rain"]
	if _sfx_cache.has("amb_cabin"):
		_cabin_player.stream = _sfx_cache["amb_cabin"]

	for _i in range(POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_sfx_pool.append(p)


func get_pool_size() -> int:
	return _sfx_pool.size()


func start_ambience(raining: bool = true) -> void:
	_rain_active = raining
	if _muted:
		return
	if _ambience_player.stream != null and not _ambience_player.playing:
		_ambience_player.play()
	if _rain_player.stream != null and not _rain_player.playing:
		_rain_player.play()
	if _cabin_player.stream != null and not _cabin_player.playing:
		_cabin_player.play()
	_update_bed_targets()


func set_rain_active(raining: bool) -> void:
	_rain_active = raining
	_update_bed_targets()


func set_cabin_muffle(inside_cabin: bool) -> void:
	_cabin_muffled = inside_cabin
	_update_bed_targets()


func _update_bed_targets() -> void:
	if _muted:
		_rain_target_db = -80.0
		_amb_target_db = -80.0
		_cabin_target_db = -80.0
		return
	_amb_target_db = -28.0 if _cabin_muffled else -20.0
	_rain_target_db = (-25.0 if _cabin_muffled else -14.5) if _rain_active else -80.0
	_cabin_target_db = -17.0 if _cabin_muffled else -80.0


func start_engine(bus_type: String) -> void:
	if _current_bus_type == bus_type and _engine_player.playing:
		return
	_current_bus_type = bus_type

	# Real recorded Oculus studio engine loop pitched deep for authentic diesel bus rumble!
	if _sfx_cache.has("engine_loop"):
		_engine_player.stream = _sfx_cache["engine_loop"]
		_engine_player.pitch_scale = 0.56 if bus_type == "volvo" else 0.46
	else:
		var wav_path := "res://assets/audio/engine_volvo.wav" if bus_type == "volvo" else "res://assets/audio/engine_diesel.wav"
		if ResourceLoader.exists(wav_path):
			var ws := load(wav_path) as AudioStreamWAV
			if ws != null:
				ws.loop_mode = AudioStreamWAV.LOOP_FORWARD
				ws.loop_begin = 0
				ws.loop_end = int(ws.get_length() * ws.mix_rate)
				_engine_player.stream = ws

	# Secondary low diesel growl bed blended underneath for heavy Tata/Leyland/Volvo body!
	var sub_path := "res://assets/audio/engine_volvo.wav" if bus_type == "volvo" else "res://assets/audio/engine_diesel.wav"
	if ResourceLoader.exists(sub_path):
		var sub_wav := load(sub_path) as AudioStreamWAV
		if sub_wav != null:
			sub_wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
			sub_wav.loop_begin = 0
			sub_wav.loop_end = int(sub_wav.get_length() * sub_wav.mix_rate)
			_engine_sub_player.stream = sub_wav

	_engine_target_db = -15.0 if bus_type == "volvo" else -12.0
	if not _muted:
		play_sfx("engine_start", -11.0, 0.72 if bus_type == "sarkari" else 0.86)
		if _engine_player.stream != null and not _engine_player.playing:
			_engine_player.play()
		if _engine_sub_player.stream != null and not _engine_sub_player.playing:
			_engine_sub_player.play()
	start_ambience(_rain_active)


func stop_engine() -> void:
	_engine_player.stop()
	_engine_sub_player.stop()
	_ambience_player.stop()
	_rain_player.stop()
	_cabin_player.stop()


func update_engine_pitch(speed_kmh: float, throttle: float) -> void:
	if _engine_player == null or not _engine_player.playing:
		return
	var gear_cycle := fmod(absf(speed_kmh), 22.0) / 22.0
	var is_volvo := (_current_bus_type == "volvo")
	var base_p := (0.54 if is_volvo else 0.44) + clampf(absf(speed_kmh) / 115.0, 0.0, 0.65) * 0.42 + gear_cycle * 0.16 + throttle * 0.15
	_engine_player.pitch_scale = lerpf(_engine_player.pitch_scale, clampf(base_p, 0.40, 1.32), 0.14)
	_engine_sub_player.pitch_scale = lerpf(_engine_sub_player.pitch_scale, clampf(0.72 + base_p * 0.55, 0.72, 1.65), 0.12)

	var muffle_db := -4.5 if _cabin_muffled else 0.0
	_engine_target_db = (-15.5 if is_volvo else -12.0) + throttle * 3.8 + muffle_db


func _process(delta: float) -> void:
	var k := minf(1.0, delta * 3.5)
	if _engine_player != null:
		_engine_player.volume_db = lerpf(_engine_player.volume_db, _engine_target_db if not _muted else -80.0, k)
	if _engine_sub_player != null:
		_engine_sub_player.volume_db = lerpf(_engine_sub_player.volume_db, (_engine_target_db - 6.0) if not _muted else -80.0, k)
	if _ambience_player != null:
		_ambience_player.volume_db = lerpf(_ambience_player.volume_db, _amb_target_db, k)
	if _rain_player != null:
		_rain_player.volume_db = lerpf(_rain_player.volume_db, _rain_target_db, k)
	if _cabin_player != null:
		_cabin_player.volume_db = lerpf(_cabin_player.volume_db, _cabin_target_db, k)


func play_step(surface: String = "concrete", volume_db: float = -15.0) -> void:
	if _muted:
		return
	var arr: Array = _step_streams.get(surface, _step_streams.get("concrete", []))
	if arr.is_empty():
		return
	var p := _get_free_player()
	p.stream = arr[randi() % arr.size()]
	p.volume_db = volume_db
	p.pitch_scale = randf_range(0.88, 1.12)
	p.play()


func play_impact(heavy: bool = true) -> void:
	if _muted:
		return
	play_sfx("impact_heavy" if heavy else "impact_metal", -2.5 if heavy else -5.0, randf_range(0.88, 1.12))
	play_sfx("impact_metal", -6.0, randf_range(0.90, 1.12))


func play_sfx(name_key: String, pitch: float = 1.0, volume_db: float = -999.0) -> void:
	# Back-compat: existing callers pass play_sfx("horn", pitch) OR play_sfx(key, vol_db, pitch)
	if _muted or not _sfx_cache.has(name_key):
		return
	var resolved_vol := volume_db
	var resolved_pitch := pitch
	if resolved_vol < -100.0:
		resolved_vol = -1.5 if ("horn" in name_key) else (-6.5 if name_key in ["door", "air_brake"] else -9.0)
	elif pitch < -0.5:
		# Caller passed (key, volume_db, pitch)
		resolved_vol = pitch
		resolved_pitch = volume_db
	var p := _get_free_player()
	p.stream = _sfx_cache[name_key]
	p.volume_db = resolved_vol
	p.pitch_scale = clampf(resolved_pitch, 0.45, 2.0)
	p.play()


func get_stream(name_key: String) -> AudioStream:
	return _sfx_cache.get(name_key)


func set_muted(val: bool) -> void:
	_muted = val
	_update_bed_targets()
	if _muted:
		stop_engine()
	elif _current_bus_type != "":
		start_engine(_current_bus_type)


func is_muted() -> bool:
	return _muted


func _get_free_player() -> AudioStreamPlayer:
	for p in _sfx_pool:
		if not p.playing:
			return p
	return _sfx_pool[0]
