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
## Effects and music sit a little below full scale so stacked sounds do not clip.
const SFX_DB := -4.0
const MUSIC_DB := -12.0

var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _streams := {}
var _music: AudioStreamPlayer
var _want_music := false
## Names actually played, newest last; tests read it.
var played: Array[StringName] = []
## Set from the operator menu; music() stays silent while it is off.
var music_enabled := true:
	set(value):
		music_enabled = value
		if not value and _music != null:
			_music.stop()


func _ready() -> void:
	for i in POOL:
		var p := AudioStreamPlayer.new()
		p.volume_db = SFX_DB
		add_child(p)
		_players.append(p)
	_music = AudioStreamPlayer.new()
	_music.volume_db = MUSIC_DB
	# The file does not loop by itself: if a hitch lets it run past the loop
	# end (a frame longer than the tail), pick the loop up again.
	_music.finished.connect(func() -> void:
		if _want_music and music_enabled:
			_music.play(LOOP_START))
	add_child(_music)


## Plays an effect by file name (without extension), optionally pitched.
func play(sfx: StringName, pitch := 1.0, volume_db := 0.0) -> void:
	played.append(sfx)
	if played.size() > 32:
		played.pop_front()
	var stream := _stream(sfx)
	if stream == null or _players.is_empty():
		return
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = stream
	p.pitch_scale = clampf(pitch, 0.5, 2.0)
	p.volume_db = SFX_DB + volume_db
	p.play()


func music(on: bool) -> void:
	if _music == null:
		return
	_want_music = on
	if not on or not music_enabled:
		_music.stop()
		return
	if _music.playing:
		return
	if _music.stream == null and ResourceLoader.exists(MUSIC_PATH):
		_music.stream = load(MUSIC_PATH)
	if _music.stream != null:
		_music.play()


func _process(_delta: float) -> void:
	if _music != null and _music.playing:
		var pos := _music.get_playback_position()
		if pos >= LOOP_END:
			_music.seek(LOOP_START + (pos - LOOP_END))


func _stream(sfx: StringName) -> AudioStream:
	if not _streams.has(sfx):
		var path := SFX_DIR + String(sfx) + ".wav"
		_streams[sfx] = load(path) if ResourceLoader.exists(path) else null
	return _streams[sfx]
