extends Node
## Centralized audio manager for Indian diesel/Volvo engine loops, dual-tone & musical horns, air brakes, doors, chimes, and 3D traffic horns.

var _engine_player: AudioStreamPlayer
var _sfx_players: Dictionary = {}
var _current_bus_type: String = ""
var _sfx_streams: Dictionary = {}
var _muted: bool = false

func _ready() -> void:
	_engine_player = AudioStreamPlayer.new()
	_engine_player.volume_db = -10.0
	_engine_player.bus = "Master"
	add_child(_engine_player)

	var map := {
		"horn": "res://assets/audio/horn_indian.wav",
		"horn_musical": "res://assets/audio/horn_musical.wav",
		"horn_traffic": "res://assets/audio/horn_traffic.wav",
		"air_brake": "res://assets/audio/air_brake.wav",
		"door": "res://assets/audio/door_pneumatic.wav",
		"ticket": "res://assets/audio/ticket_ding.wav",
		"tick": "res://assets/audio/indicator_tick.wav",
	}
	for k in map:
		var path: String = map[k]
		if ResourceLoader.exists(path):
			var st := load(path) as AudioStream
			_sfx_streams[k] = st
			var p := AudioStreamPlayer.new()
			p.stream = st
			p.volume_db = -3.5 if ("horn" in k) else -7.0
			add_child(p)
			_sfx_players[k] = p

func start_engine(bus_type: String) -> void:
	if _current_bus_type == bus_type and _engine_player.playing:
		return
	_current_bus_type = bus_type
	var path := "res://assets/audio/engine_volvo.wav" if bus_type == "volvo" else "res://assets/audio/engine_diesel.wav"
	if not ResourceLoader.exists(path):
		return
	var stream := load(path) as AudioStreamWAV
	if stream != null:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = int(stream.get_length() * stream.mix_rate)
		_engine_player.stream = stream
		_engine_player.volume_db = -14.0 if bus_type == "volvo" else -10.5
		if not _muted:
			_engine_player.play()

func stop_engine() -> void:
	if _engine_player != null:
		_engine_player.stop()

func update_engine_pitch(speed_kmh: float, throttle: float) -> void:
	if _engine_player == null or not _engine_player.playing:
		return
	var gear_cycle := fmod(absf(speed_kmh), 24.0) / 24.0
	var base := 0.78 + clampf(absf(speed_kmh) / 110.0, 0.0, 0.72) * 0.55 + gear_cycle * 0.25 + throttle * 0.22
	_engine_player.pitch_scale = lerpf(_engine_player.pitch_scale, clampf(base, 0.72, 1.85), 0.14)
	_engine_player.volume_db = lerpf(_engine_player.volume_db, (-12.5 if _current_bus_type == "volvo" else -9.5) + throttle * 3.2, 0.1)

func play_sfx(name_key: String, pitch: float = 1.0) -> void:
	if _muted:
		return
	if _sfx_players.has(name_key):
		var p: AudioStreamPlayer = _sfx_players[name_key]
		p.pitch_scale = pitch
		p.play()

func get_stream(name_key: String) -> AudioStream:
	return _sfx_streams.get(name_key)

func set_muted(val: bool) -> void:
	_muted = val
	if _muted:
		_engine_player.stop()
	elif _current_bus_type != "":
		start_engine(_current_bus_type)

func is_muted() -> bool:
	return _muted
