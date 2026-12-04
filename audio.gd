extends Node
# Original music and engine sound, synthesised at start-up (no audio files).

const RATE := 22050

var engine: AudioStreamPlayer
var music: AudioStreamPlayer

func _ready() -> void:
	engine = _player(_engine_wave(), -12.0)
	music = _player(_music_wave(), -14.0)

func _player(stream: AudioStream, db: float) -> AudioStreamPlayer:
	var p = AudioStreamPlayer.new()
	p.stream = stream
	p.volume_db = db
	add_child(p)
	return p

func _wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var data = PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 30000.0))
	var s = AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.data = data
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_end = samples.size()
	return s

func _engine_wave() -> AudioStreamWAV:
	var out = PackedFloat32Array()
	out.resize(RATE)
	for i in RATE:
		var t = float(i) / RATE
		var a = fmod(t * 70.0, 1.0) * 2.0 - 1.0
		var b = sin(TAU * 35.0 * t)
		out[i] = a * 0.35 + b * 0.35
	return _wav(out)

func _music_wave() -> AudioStreamWAV:
	var beat := 0.4  # 150 BPM
	var bass = [55.0, 55.0, 65.41, 49.0]
	var lead = [440.0, 523.25, 659.25, 523.25, 587.33, 659.25, 783.99, 659.25]
	var total = int(beat * 16 * RATE)
	var out = PackedFloat32Array()
	out.resize(total)
	var rng = RandomNumberGenerator.new()
	rng.seed = 7
	for i in total:
		var t = float(i) / RATE
		var b = fmod(t, beat)
		var half = fmod(t, beat / 2.0)
		var kick = sin(TAU * (50.0 * b + 8.0 * (1.0 - exp(-b * 30.0)))) * exp(-b * 12.0)
		var hat = rng.randf_range(-1.0, 1.0) * exp(-half * 60.0)
		var low = signf(sin(TAU * bass[int(t / (beat * 4)) % 4] * t)) * exp(-half * 6.0)
		var high = sin(TAU * lead[int(t / (beat / 2.0)) % 8] * t) * exp(-half * 10.0)
		out[i] = kick * 0.5 + hat * 0.08 + low * 0.18 + high * 0.14
	return _wav(out)

func set_enabled(on: bool) -> void:
	AudioServer.set_bus_mute(0, not on)

func update(speed: float, racing: bool) -> void:
	if not music.playing:
		music.play()
	if racing:
		engine.pitch_scale = 0.7 + fmod(speed, 22.0) / 30.0 + speed / 80.0
		if not engine.playing:
			engine.play()
	elif engine.playing:
		engine.stop()
