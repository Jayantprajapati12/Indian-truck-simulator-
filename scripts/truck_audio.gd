extends Node
class_name TruckAudio

const HORN_CATALOG := [
	{"id":"indian_classic","name":"Indian Classic Truck","price":0,"frequencies":[392.0,494.0,587.0]},
	{"id":"punjabi_dual","name":"Punjabi Dual Tone","price":0,"frequencies":[370.0,466.0]},
	{"id":"desi_air","name":"Desi Air Blast","price":0,"frequencies":[147.0,220.0,294.0]},
	{"id":"temple_bell","name":"Temple Bell Style","price":0,"frequencies":[523.0,659.0,784.0]},
	{"id":"highway_melody","name":"Highway Melody","price":0,"frequencies":[440.0,554.0,659.0,880.0]},
	{"id":"rajasthani","name":"Rajasthani Echo","price":2500,"frequencies":[330.0,440.0,554.0]},
	{"id":"haryana","name":"Haryana Road King","price":3000,"frequencies":[349.0,440.0,523.0]},
	{"id":"madhya_pradesh","name":"Malwa Express","price":3500,"frequencies":[392.0,523.0,698.0]},
	{"id":"maharashtra","name":"Deccan Horn","price":4000,"frequencies":[294.0,392.0,494.0]},
	{"id":"gujarat","name":"Gujarat Cargo","price":4500,"frequencies":[370.0,494.0,622.0]},
	{"id":"south_india","name":"South India Air","price":5000,"frequencies":[196.0,247.0,294.0]},
	{"id":"bengal","name":"Bengal Melody","price":5500,"frequencies":[440.0,523.0,659.0]},
	{"id":"assam","name":"Assam Valley","price":6000,"frequencies":[262.0,330.0,392.0]},
	{"id":"himachal","name":"Himalayan Echo","price":6500,"frequencies":[349.0,523.0,698.0]},
	{"id":"uttarakhand","name":"Mountain Air","price":7000,"frequencies":[220.0,330.0,440.0]},
	{"id":"express","name":"Express Double Blast","price":7500,"frequencies":[311.0,415.0,622.0]},
	{"id":"heavy_duty","name":"Heavy Duty Bass","price":8500,"frequencies":[110.0,165.0,220.0]},
	{"id":"royal","name":"Royal Convoy","price":9500,"frequencies":[392.0,587.0,784.0]},
	{"id":"festival","name":"Festival Melody","price":10500,"frequencies":[494.0,622.0,740.0]},
	{"id":"long_route","name":"Long Route Horn","price":11500,"frequencies":[196.0,294.0,392.0]},
	{"id":"turbo","name":"Turbo Air Horn","price":13000,"frequencies":[123.0,185.0,247.0]},
	{"id":"premium_dual","name":"Premium Dual Air","price":15000,"frequencies":[165.0,220.0,330.0]},
	{"id":"signature","name":"Signature Indian","price":18000,"frequencies":[349.0,466.0,698.0,932.0]},
	{"id":"legend","name":"Highway Legend","price":22000,"frequencies":[262.0,392.0,587.0,784.0]},
	{"id":"maharaja","name":"Maharaja Convoy","price":28000,"frequencies":[147.0,196.0,294.0,392.0]}
]

var engine_player: AudioStreamPlayer
var horn_player: AudioStreamPlayer
var horn_players: Array[AudioStreamPlayer] = []
var horn_ids: Array[String] = []
var horn_mode := 0
var brake_player: AudioStreamPlayer
var gear_player: AudioStreamPlayer
var _engine_running := true

static func get_horn_catalog() -> Array[Dictionary]:
	var catalog: Array[Dictionary] = []
	for item in HORN_CATALOG:
		catalog.append(item.duplicate(true))
	return catalog

func _ready() -> void:
	engine_player = _make_player("DieselEngine", _make_loop(110.0, 0.42, 3), -13.0)
	for item in HORN_CATALOG:
		var horn_id := str(item.id)
		var frequencies: Array = item.frequencies
		var horn := _make_player("Horn_" + horn_id, _make_indian_horn(frequencies), -5.0)
		horn_players.append(horn)
		horn_ids.append(horn_id)
		add_child(horn)
	brake_player = _make_player("AirBrake", _make_noise_burst(0.22), -10.0)
	gear_player = _make_player("GearShift", _make_shift_sound(), -9.0)
	add_child(engine_player)
	add_child(brake_player)
	add_child(gear_player)
	engine_player.play()
	set_horn_by_id(Career.selected_horn_id)

static func sanitize_audio_frequency(value: float) -> float:
	return clampf(value, 40.0, 1800.0) if is_finite(value) else 220.0

static func sanitize_audio_duration(value: float) -> float:
	return clampf(value, 0.02, 10.0) if is_finite(value) else 0.18

static func audio_sample_to_int16(value: float) -> int:
	var safe_value := clampf(value, -1.0, 1.0) if is_finite(value) else 0.0
	return int(round(safe_value * 32767.0))

func update_engine(rpm: float, throttle: float, running: bool) -> void:
	_engine_running = running
	var safe_rpm := clampf(rpm, 0.0, 6000.0) if is_finite(rpm) else 0.0
	var safe_throttle := clampf(throttle, 0.0, 1.0) if is_finite(throttle) else 0.0
	engine_player.stream_paused = not running
	engine_player.pitch_scale = clampf(0.62 + safe_rpm / 4200.0, 0.62, 1.85)
	engine_player.volume_db = lerpf(-23.0, -9.0, safe_throttle) if running else -80.0

func set_horn_by_id(horn_id: String) -> bool:
	var index := horn_ids.find(horn_id)
	if index < 0:
		return false
	if not Career.equipped_horn_ids.has(horn_id):
		return false
	if horn_mode >= 0 and horn_mode < horn_players.size() and horn_mode != index:
		horn_players[horn_mode].stop()
	horn_mode = index
	Career.select_horn(horn_id)
	return true

func play_horn() -> void:
	if horn_mode < 0 or horn_mode >= horn_players.size():
		return
	var selected := horn_players[horn_mode]
	if not selected.playing:
		selected.play()

func stop_horn() -> void:
	if horn_mode >= 0 and horn_mode < horn_players.size():
		horn_players[horn_mode].stop()

func cycle_horn() -> String:
	var next_slot := posmod(Career.active_horn_slot + 1, 5)
	for _attempt in range(5):
		if Career.set_active_horn_slot(next_slot):
			set_horn_by_id(Career.selected_horn_id)
			return get_horn_mode_name()
		next_slot = posmod(next_slot + 1, 5)
	return get_horn_mode_name()

func get_horn_mode_name() -> String:
	return str(HORN_CATALOG[horn_mode].name)

static func get_horn_mode_name_for_index(index: int) -> String:
	return str(HORN_CATALOG[posmod(index, HORN_CATALOG.size())].name)

func _make_indian_horn(frequencies: Array) -> AudioStreamWAV:
	var duration := 1.15
	var safe_frequencies: Array[float] = []
	for value in frequencies:
		if safe_frequencies.size() >= 8:
			break
		var frequency := float(value)
		safe_frequencies.append(sanitize_audio_frequency(frequency))
	if safe_frequencies.is_empty():
		safe_frequencies.append(220.0)
	return _make_pcm(duration, func(t: float) -> float:
		var note_count := safe_frequencies.size()
		var note_span := duration / float(note_count)
		var note_index := mini(note_count - 1, int(t / note_span))
		var local_t := fposmod(t, note_span)
		var frequency := safe_frequencies[note_index]
		var pulse := 0.72 + 0.28 * sin(TAU * 5.0 * t)
		var envelope := minf(1.0, local_t * 24.0) * minf(1.0, (note_span - local_t) * 9.0)
		var fundamental := sin(TAU * frequency * t) * 0.24
		var second := sin(TAU * frequency * 2.0 * t) * 0.09
		var third := sin(TAU * frequency * 3.0 * t) * 0.035
		return (fundamental + second + third) * envelope * pulse
	, true)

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
	var safe_frequency := sanitize_audio_frequency(frequency)
	var safe_harmonics := clampi(harmonics, 1, 8)
	return _make_pcm(duration, func(t: float) -> float:
		var sample := 0.0
		for h in range(1, safe_harmonics + 1):
			sample += sin(TAU * safe_frequency * float(h) * t) / float(h)
		return sample * 0.20
	, true)

func _make_noise_burst(duration: float) -> AudioStreamWAV:
	return _make_pcm(duration, func(t: float) -> float:
		var envelope := pow(maxf(0.0, 1.0 - t / duration), 1.8)
		return sin(TAU * 73.0 * t) * 0.10 * envelope
	, false)

func _make_pcm(duration: float, sampler: Callable, looping: bool) -> AudioStreamWAV:
	const SAMPLE_RATE := 22050
	var safe_duration := sanitize_audio_duration(duration)
	var sample_count := clampi(int(round(safe_duration * SAMPLE_RATE)), 1, SAMPLE_RATE * 10)
	var bytes := PackedByteArray()
	bytes.resize(sample_count * 2)
	for i in range(sample_count):
		var t := float(i) / float(SAMPLE_RATE)
		var value := float(sampler.call(t))
		bytes.encode_s16(i * 2, audio_sample_to_int16(value))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.stereo = false
	stream.data = bytes
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD if looping else AudioStreamWAV.LOOP_DISABLED
	return stream
