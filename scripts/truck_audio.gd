extends Node
class_name TruckAudio

var engine_player: AudioStreamPlayer
var horn_player: AudioStreamPlayer
var horn_players: Array[AudioStreamPlayer] = []
var horn_mode := 0
var brake_player: AudioStreamPlayer
var gear_player: AudioStreamPlayer
var _engine_running := true

func _ready() -> void:
	engine_player = _make_player("DieselEngine", _make_loop(110.0, 0.42, 3), -13.0)
	horn_player = _make_player("TruckHornSingleTone", _make_tone(392.0, 0.8, 2), -5.0)
	var dual_horn := _make_player("TruckHornDualTone", _make_dual_horn(0.95), -5.0)
	var air_horn := _make_player("TruckAirHorn", _make_air_horn(1.15), -4.0)
	horn_players = [horn_player, dual_horn, air_horn]
	brake_player = _make_player("AirBrake", _make_noise_burst(0.22), -10.0)
	gear_player = _make_player("GearShift", _make_shift_sound(), -9.0)
	add_child(engine_player)
	for horn in horn_players:
		add_child(horn)
	add_child(brake_player)
	add_child(gear_player)
	engine_player.play()

func update_engine(rpm: float, throttle: float, running: bool) -> void:
	_engine_running = running
	engine_player.stream_paused = not running
	engine_player.pitch_scale = clampf(0.62 + rpm / 4200.0, 0.62, 1.85)
	engine_player.volume_db = lerpf(-23.0, -9.0, clampf(throttle, 0.0, 1.0)) if running else -80.0

func play_horn() -> void:
	var selected := horn_players[horn_mode]
	if not selected.playing:
		selected.play()

func cycle_horn() -> String:
	horn_mode = (horn_mode + 1) % horn_players.size()
	return get_horn_mode_name()

func get_horn_mode_name() -> String:
	return get_horn_mode_name_for_index(horn_mode)

static func get_horn_mode_name_for_index(index: int) -> String:
	var names := ["Single-tone", "Dual-tone", "Air-horn"]
	return names[posmod(index, names.size())]

func _make_dual_horn(duration: float) -> AudioStreamWAV:
	return _make_pcm(duration, func(t: float) -> float:
		var envelope := minf(1.0, t * 24.0) * minf(1.0, (duration - t) * 4.0)
		return (sin(TAU * 370.0 * t) * 0.22 + sin(TAU * 466.0 * t) * 0.20) * envelope
	, false)

func _make_air_horn(duration: float) -> AudioStreamWAV:
	return _make_pcm(duration, func(t: float) -> float:
		var envelope := minf(1.0, t * 18.0) * minf(1.0, (duration - t) * 3.0)
		var fundamental := sin(TAU * 147.0 * t) * 0.30
		var overtone := sin(TAU * 220.0 * t) * 0.16
		var rasp := sin(TAU * 440.0 * t) * 0.045
		return (fundamental + overtone + rasp) * envelope
	, false)

func play_air_brake() -> void:
	brake_player.play()

func play_gear_shift() -> void:
	gear_player.play()

func _make_shift_sound() -> AudioStreamWAV:
	return _make_pcm(0.18, func(t: float) -> float:
		var envelope := exp(-t * 19.0)
		var clunk := sin(TAU * 92.0 * t) * 0.48
		var metallic := sin(TAU * 610.0 * t) * 0.12
		return (clunk + metallic) * envelope
	, false)

func _make_player(player_name: String, stream: AudioStreamWAV, volume: float) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.name = player_name
	player.stream = stream
	player.volume_db = volume
	return player

func _make_loop(frequency: float, duration: float, harmonics: int) -> AudioStreamWAV:
	return _make_pcm(duration, func(t: float) -> float:
		var sample := 0.0
		for h in range(1, harmonics + 1):
			sample += sin(TAU * frequency * float(h) * t) / float(h)
		return sample * 0.20
	, true)

func _make_tone(frequency: float, duration: float, harmonics: int) -> AudioStreamWAV:
	return _make_pcm(duration, func(t: float) -> float:
		var envelope := minf(1.0, t * 30.0) * minf(1.0, (duration - t) * 5.0)
		var sample := sin(TAU * frequency * t)
		for h in range(2, harmonics + 1):
			sample += sin(TAU * frequency * float(h) * t) * 0.28
		return sample * 0.28 * envelope
	, false)

func _make_noise_burst(duration: float) -> AudioStreamWAV:
	return _make_pcm(duration, func(t: float) -> float:
		var envelope := pow(maxf(0.0, 1.0 - t / duration), 1.8)
		return sin(TAU * 73.0 * t) * 0.10 * envelope
	, false)

func _make_pcm(duration: float, sampler: Callable, looping: bool) -> AudioStreamWAV:
	const SAMPLE_RATE := 22050
	var sample_count := maxi(1, int(duration * SAMPLE_RATE))
	var bytes := PackedByteArray()
	bytes.resize(sample_count * 2)
	for i in range(sample_count):
		var t := float(i) / float(SAMPLE_RATE)
		var value := clampf(float(sampler.call(t)), -1.0, 1.0)
		bytes.encode_s16(i * 2, int(value * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.stereo = false
	stream.data = bytes
	if looping:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = sample_count
	return stream
