class_name Sound
extends Node
## Sound effects and music. One small pool of players for effects so sounds
## can overlap, one player for the music loop. Missing files are skipped, so
## the game runs silently without assets (and in tests).

const SFX_DIR := "res://assets/audio/sfx/"
const MUSIC_PATH := "res://assets/audio/music/gameplay.mp3"
const POOL := 8
## Loop points of the gameplay theme (from PixelLab make_music_loop): the
## intro plays once, then 45.627-123.707 s repeats. The audio after the loop
## end matches the audio after the loop start, so jumping back is seamless.
const LOOP_START := 45.627
const LOOP_END := 123.707
## Effects and music sit a little below full scale; a combo still stacks to
## 1.7 times full scale, so a limiter on the Master bus holds the peaks.
const SFX_DB := -4.0
const MUSIC_DB := -12.0
## How long the charge sound takes to die away once the charge is over.
const CHARGE_FADE := 0.06

var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _streams := {}
var _charge: AudioStreamPlayer
var _charge_fade := 0.0
var _music: AudioStreamPlayer
var _want_music := false
## Names actually played, newest last; tests read it.
var played: Array[StringName] = []
## How many effects were asked for since the start (`played` keeps the last 32).
var played_count := 0
## Video takes: every effect played, as [frame, name, pitch, volume_db], so
## tools/record_take.sh can mix the take's sound without an audio device.
var event_log: Array = []
var log_events := false
## The frame number written into event_log; Main sets it for takes.
var clock: Callable = Engine.get_process_frames
## True while the operator menu is open: the music holds where it is (the
## menu's own blips still play).
var hushed := false:
	set(value):
		hushed = value
		if _music != null:
			_music.stream_paused = value
## Set from the operator menu; music() stays silent while it is off. Turned
## back on during a run, the run gets its music back.
var music_enabled := true:
	set(value):
		var was := music_enabled
		music_enabled = value
		if _music == null or value == was:
			return
		if value:
			music(_want_music)
		else:
			_music.stop()


func _ready() -> void:
	_limit_master()
	for i in POOL:
		_players.append(_effect_player())
	_charge = _effect_player()
	_music = AudioStreamPlayer.new()
	_music.volume_db = MUSIC_DB
	# The file does not loop by itself: if a hitch lets it run past the loop
	# end (a frame longer than the tail), pick the loop up again.
	_music.finished.connect(func() -> void:
		if _want_music and music_enabled:
			_music.play(LOOP_START))
	add_child(_music)
	# The browser decodes the whole track before it can play it, which takes over
	# half a second: do that while loading, not on the first press.
	if OS.has_feature("web") and _load_music():
		AudioServer.register_stream_as_sample(_music.stream)


func _effect_player() -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.volume_db = SFX_DB
	add_child(p)
	return p


## Without it a big combo with music crackles on loud speakers. Effects do not
## run in the browser build: web/shell.src.html rounds the peaks off there.
static func _limit_master() -> void:
	var bus := AudioServer.get_bus_index(&"Master")
	for i in AudioServer.get_bus_effect_count(bus):
		if AudioServer.get_bus_effect(bus, i) is AudioEffectHardLimiter:
			return
	var limiter := AudioEffectHardLimiter.new()
	limiter.ceiling_db = -1.0
	AudioServer.add_bus_effect(bus, limiter)


## Plays an effect by file name (without extension), optionally pitched.
func play(sfx: StringName, pitch := 1.0, volume_db := 0.0) -> void:
	played.append(sfx)
	played_count += 1
	if log_events:
		event_log.append([clock.call(), String(sfx), pitch, volume_db])
	if played.size() > 32:
		played.pop_front()
	var stream := _stream(sfx)
	if stream == null or _players.is_empty():
		return
	var p := _charge if sfx == &"charge" else _free_player()
	if p == _charge:
		_charge_fade = 0.0
	p.stream = stream
	p.pitch_scale = clampf(pitch, 0.5, 2.0)
	p.volume_db = SFX_DB + volume_db
	p.play()


## The next free player in the pool; only when all are busy is one cut off.
func _free_player() -> AudioStreamPlayer:
	var at := _next
	for i in POOL:
		if not _players[(_next + i) % POOL].playing:
			at = (_next + i) % POOL
			break
	_next = (at + 1) % POOL
	return _players[at]


## The charge is over (let go, bumped or popped): its sound dies away at once.
func stop_charge() -> void:
	if _charge != null and _charge.playing and _charge_fade <= 0.0:
		_charge_fade = CHARGE_FADE


func _load_music() -> bool:
	if _music.stream == null and ResourceLoader.exists(MUSIC_PATH):
		_music.stream = load(MUSIC_PATH)
	return _music.stream != null


func music(on: bool) -> void:
	if _music == null:
		return
	_want_music = on
	if not on or not music_enabled:
		_music.stop()
		return
	if _music.playing:
		return
	if _load_music():
		_music.play()
		_music.stream_paused = hushed


## True while the music player is really running, not stopped or held.
func music_playing() -> bool:
	return _music != null and _music.playing and not _music.stream_paused


func _process(delta: float) -> void:
	if _charge_fade > 0.0:
		_charge_fade -= delta
		if _charge_fade <= 0.0:
			_charge.stop()
		else:
			_charge.volume_db = SFX_DB + linear_to_db(_charge_fade / CHARGE_FADE)
	if _music != null and _music.playing:
		var pos := _music.get_playback_position()
		if pos >= LOOP_END:
			_music.seek(LOOP_START + (pos - LOOP_END))


func _stream(sfx: StringName) -> AudioStream:
	if not _streams.has(sfx):
		var path := SFX_DIR + String(sfx) + ".wav"
		_streams[sfx] = load(path) if ResourceLoader.exists(path) else null
	return _streams[sfx]
