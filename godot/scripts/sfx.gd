extends Node
## Autoload "Sfx": tiny synth that makes the same beeps as the web version's WebAudio oscillators.

## Sound files are optional: drop them in res://audio/ (see audio/README.md) and they are used
## instead of the synth beeps; without a file the game falls back to the beep.

const RATE := 22050
const SFX_DIR := 'res://audio/sfx/'
const BGM_DIR := 'res://audio/bgm/'
const EXTS := ['.ogg', '.mp3', '.wav']
const BGM_DB := -10.0 # music sits under the effects
const FADE := 1.2 # seconds to crossfade between tracks

var mute = false:
	set(v):
		mute = v
		_apply_mute()
var _cache = {}
var _files = {} # name -> AudioStream or null (not found), so a missing file is only looked up once
var _players: Array[AudioStreamPlayer] = []
var _next = 0
var _music: Array[AudioStreamPlayer] = []
var _track = ''
var _want = ''
var _cur = 0 # which of the two music players is the audible one

func _ready() -> void:
	for i in 10:
		var a = AudioStreamPlayer.new()
		add_child(a)
		_players.append(a)
	for i in 2:
		var m = AudioStreamPlayer.new()
		m.volume_db = -80.0
		add_child(m)
		_music.append(m)

# ---------- files ----------
func _find(dir: String, name: String) -> AudioStream:
	var key = dir + name
	if _files.has(key):
		return _files[key]
	var s: AudioStream = null
	for e in EXTS:
		var p = dir + name + e
		if ResourceLoader.exists(p):
			s = load(p)
			break
	_files[key] = s
	return s

## A named sound effect. The name goes from specific to general: 'skill2_sword' tries
## skill2_sword.ogg, then skill2.ogg; with neither it plays the beep (f, d, type, to, v).
func cue(name: String, f: float, d := .1, type := 'triangle', to := -1.0, v := .05) -> void:
	if mute:
		return
	var n = name
	while true:
		var s = _find(SFX_DIR, n)
		if s != null:
			_play_stream(s)
			return
		var cut = n.rfind('_')
		if cut < 0:
			break
		n = n.substr(0, cut)
	play(f, d, type, to, v)

func _play_stream(s: AudioStream) -> void:
	var p = _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = s
	p.play()

# ---------- music ----------
## Which track should play now; '' for silence. Safe to call every frame.
func music(track: String) -> void:
	_want = track
	if track == _track:
		return
	_track = track
	_switch()

func _switch() -> void:
	var old = _music[_cur]
	var s: AudioStream = null
	if _track != '' and not mute:
		s = _find(BGM_DIR, _track)
	if s == null:
		_fade(old, -80.0, true)
		return
	if old.playing and old.stream == s:
		return
	if 'loop' in s:
		s.loop = true
	_cur = 1 - _cur
	var nw = _music[_cur]
	nw.stream = s
	nw.volume_db = -80.0
	nw.play()
	_fade(nw, BGM_DB, false)
	_fade(old, -80.0, true)

func _fade(p: AudioStreamPlayer, db: float, stop_after: bool) -> void:
	var tw = create_tween()
	tw.tween_property(p, 'volume_db', db, FADE)
	if stop_after:
		tw.tween_callback(func(): if p.volume_db <= -79.0: p.stop())

func _apply_mute() -> void:
	if _music.is_empty():
		return
	_switch() # mute -> fades everything out, unmute -> starts the wanted track again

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

## Every sound the game plays (collected from the Sfx.play calls). Making a sound takes a
## while in GDScript, which caused a hitch the first time each one played on the web, so
## they are made in the background a few ms per frame instead (see main.gd).
const WARM_LIST = [
	[80, 1.2, 'sawtooth', 45, 0.12],
	[500, 1.2, 'triangle', 1500, 0.12],
	[500, 1, 'triangle', 1500, 0.12],
	[1200, 0.8, 'sawtooth', 80, 0.1],
	[200, 0.8, 'sawtooth', 50, 0.1],
	[400, 0.7, 'triangle', 1300, 0.12],
	[600, 0.6, 'sine', 1300, 0.1],
	[180, 0.6, 'sawtooth', 50, 0.14],
	[600, 0.6, 'sine', 1200, 0.1],
	[500, 0.6, 'triangle', 1600, 0.14],
	[350, 0.6, 'sine', 900, 0.1],
	[700, 0.6, 'sine', 1500, 0.1],
	[120, 0.6, 'sawtooth', 420, 0.12],
	[1200, 0.58, 'triangle', 2100, 0.08],
	[90, 0.5, 'sawtooth', 40, 0.12],
	[1500, 0.5, 'sine', 300, 0.1],
	[1000, 0.48, 'triangle', 1750, 0.08],
	[180, 0.45, 'sawtooth', 700, 0.09],
	[800, 0.38, 'triangle', 1400, 0.08],
	[600, 0.3, 'square', 1200, 0.07],
	[700, 0.3, 'triangle', 200, 0.09],
	[250, 0.3, 'sawtooth', 800, 0.06],
	[500, 0.3, 'sine', 1000, 0.07],
	[600, 0.28, 'triangle', 1050, 0.08],
	[900, 0.2, 'square', 150, 0.07],
	[600, 0.2, 'triangle', 1200, 0.08],
	[400, 0.18, 'triangle', 700, 0.08],
	[1400, 0.09, 'square', 500, 0.08],
	[820, 0.08, 'square', 200, 0.05],
	[580, 0.08, 'square', 200, 0.05],
	[1140, 0.08, 'square', 200, 0.05],
	[900, 0.08, 'square', 200, 0.05],
	[900, 0.08, 'sine', 1300, 0.04],
	[1060, 0.08, 'square', 200, 0.05],
	[980, 0.08, 'square', 200, 0.05],
	[660, 0.08, 'square', 200, 0.05],
	[740, 0.08, 'square', 200, 0.05],
	[420, 0.06, 'square', 180, 0.025],
	[300, 0.06, 'square', 140, 0.025],
	[700, 0.04, 'sine', 900, 0.02],
]
var _warm_i = 0

func warm_step(budget_us: int) -> void:
	var t0 = Time.get_ticks_usec()
	while _warm_i < WARM_LIST.size() and Time.get_ticks_usec() - t0 < budget_us:
		var c = WARM_LIST[_warm_i]
		_warm_i += 1
		var key = '%d|%.2f|%s|%d|%.3f' % [c[0], c[1], c[2], c[3], c[4]]
		if not _cache.has(key):
			_cache[key] = _make(c[0], c[1], c[2], max(30.0, c[3]), c[4])
