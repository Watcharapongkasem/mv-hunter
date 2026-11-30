extends Node
## Autoload "Sfx": tiny synth that makes the same beeps as the web version's WebAudio oscillators.

const RATE := 22050
var mute = false
var _cache = {}
var _players: Array[AudioStreamPlayer] = []
var _next = 0

func _ready() -> void:
	for i in 10:
		var a = AudioStreamPlayer.new()
		add_child(a)
		_players.append(a)

## f: start Hz, d: seconds, type: sine/square/sawtooth/triangle, to: end Hz, v: volume
func play(f: float, d := .1, type := 'triangle', to := -1.0, v := .05) -> void:
	if mute:
		return
	if to < 0:
		to = f
	var key = '%d|%.2f|%s|%d|%.3f' % [f, d, type, to, v]
	var s: AudioStreamWAV = _cache.get(key)
	if s == null:
		var t0 = Time.get_ticks_usec()
		s = _make(f, d, type, max(30.0, to), v)
		W.perf_add('sfx_make', Time.get_ticks_usec() - t0)
		_cache[key] = s
	var p = _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = s
	p.play()

func _make(f: float, d: float, type: String, to: float, v: float) -> AudioStreamWAV:
	var n = int(d * RATE)
	var data = PackedByteArray()
	data.resize(n * 2)
	var phase = 0.0
	var vol: float = min(1.0, v * 6.0) # WebAudio gain of .05 is fairly loud
	for i in n:
		var k = i / float(n)
		var freq = f * pow(to / f, k) # exponential ramp, like exponentialRampToValueAtTime
		phase = fmod(phase + freq / RATE, 1.0)
		var w: float
		match type:
			'sine': w = sin(phase * TAU)
			'square': w = 1.0 if phase < .5 else -1.0
			'sawtooth': w = phase * 2 - 1
			_: w = 1 - 4 * absf(phase - .5)
		var g = vol * pow(.001 / max(vol, .002), k) if vol > .001 else 0.0 # exponential fade out
		if i < 40:
			g *= i / 40.0 # avoid a click
		data.encode_s16(i * 2, int(clamp(w * g, -1, 1) * 32000))
	var s = AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.stereo = false
	s.data = data
	return s
