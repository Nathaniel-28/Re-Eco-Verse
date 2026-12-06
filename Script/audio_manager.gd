extends Node

const SFX_FILES: Dictionary = {
	"click": "click",
	"pickup": "pickup",
	"success": "success",
	"error": "error",
	"alarm_clock": "alarm_clock",
	"page_flip": "page_flip",
	"plant_seed": "plant_seed",
	"water_pour": "water_pour",
	"craft_tool": "craft_tool",
	"countdown_beep": "countdown_beep",
	"storm_rain": "storm_rain",
	"victory_fanfare": "victory_fanfare"
}

# Per-sound volume trim (dB) so no single sound jumps out or overpowers the mix
const SFX_VOLUME_TRIM_DB: Dictionary = {
	"click": -8.0,
	"page_flip": -5.0,
	"pickup": -5.0,
	"plant_seed": -3.0,
	"water_pour": -2.0,
	"success": -4.5,
	"error": -4.0,
	"craft_tool": -7.5,
	"alarm_clock": -6.0,
	"countdown_beep": -4.0,
	"storm_rain": -6.5,
	"victory_fanfare": -5.5
}

const BGM_FILES: Dictionary = {
	"menu": "menu",
	"overworld": "overworld",
	"boss": "boss"
}

const EXTENSIONS: Array[String] = [".wav", ".ogg", ".mp3"]

var _project_audio_map: Dictionary = {}
var _loaded_streams: Dictionary = {}
var _sfx_pool: Array[AudioStreamPlayer] = []
var _active_players_by_name: Dictionary = {}
var _ambience_player: AudioStreamPlayer
var _bgm_player: AudioStreamPlayer
var _current_bgm: String = ""

const POOL_SIZE: int = 8

func _ready() -> void:
	_setup_cohesive_audio_buses()
	
	for i in range(POOL_SIZE):
		var player := AudioStreamPlayer.new()
		player.name = "SFXPlayer_" + str(i)
		player.bus = "GameSFX"
		add_child(player)
		_sfx_pool.append(player)
		
	_ambience_player = AudioStreamPlayer.new()
	_ambience_player.name = "AmbiencePlayer"
	_ambience_player.bus = "GameSFX"
	_ambience_player.volume_db = -6.5
	add_child(_ambience_player)
	
	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.name = "BGMPlayer"
	_bgm_player.bus = "GameBGM"
	_bgm_player.volume_db = -12.0
	add_child(_bgm_player)
	
	_scan_all_audio_files_in_project("res://")
	_preload_all_sfx()

# Creates a cohesive 16-bit warm Low-Pass Filter + Compressor so all sounds vibe together in the same acoustic space
func _setup_cohesive_audio_buses() -> void:
	if AudioServer.get_bus_index("GameSFX") == -1:
		var sfx_idx: int = AudioServer.bus_count
		AudioServer.add_bus(sfx_idx)
		AudioServer.set_bus_name(sfx_idx, "GameSFX")
		AudioServer.set_bus_send(sfx_idx, "Master")
		
		var lpf := AudioEffectLowPassFilter.new()
		lpf.cutoff_hz = 5200.0
		lpf.resonance = 0.35
		AudioServer.add_bus_effect(sfx_idx, lpf)
		
		var comp := AudioEffectCompressor.new()
		comp.threshold = -14.0
		comp.ratio = 3.5
		comp.attack_us = 2000.0
		comp.release_ms = 120.0
		AudioServer.add_bus_effect(sfx_idx, comp)
		
	if AudioServer.get_bus_index("GameBGM") == -1:
		var bgm_idx: int = AudioServer.bus_count
		AudioServer.add_bus(bgm_idx)
		AudioServer.set_bus_name(bgm_idx, "GameBGM")
		AudioServer.set_bus_send(bgm_idx, "Master")
		
		var bgm_lpf := AudioEffectLowPassFilter.new()
		bgm_lpf.cutoff_hz = 2800.0
		bgm_lpf.resonance = 0.25
		AudioServer.add_bus_effect(bgm_idx, bgm_lpf)

func _scan_all_audio_files_in_project(dir_path: String) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	dir.list_dir_begin()
	var file_name: String = dir.get_next()
	while file_name != "":
		if file_name != "." and file_name != ".." and not file_name.begins_with("."):
			var full_path: String = dir_path.path_join(file_name)
			if dir.current_is_dir():
				_scan_all_audio_files_in_project(full_path)
			else:
				var lower_name: String = file_name.to_lower()
				if lower_name.ends_with(".import"):
					lower_name = lower_name.trim_suffix(".import")
					full_path = full_path.trim_suffix(".import")
				for ext in EXTENSIONS:
					if lower_name.ends_with(ext):
						var base_key: String = lower_name.get_basename().replace(" ", "_").replace("-", "_")
						if not _project_audio_map.has(base_key):
							_project_audio_map[base_key] = full_path
		file_name = dir.get_next()

func _preload_all_sfx() -> void:
	for sfx_id in SFX_FILES.keys():
		var stream: AudioStream = _find_and_load_stream(SFX_FILES[sfx_id])
		if stream != null:
			_loaded_streams[sfx_id] = stream

func _find_and_load_stream(base_name: String) -> AudioStream:
	var clean_key: String = base_name.to_lower().replace(" ", "_").replace("-", "_")
	if _project_audio_map.has(clean_key):
		var path: String = _project_audio_map[clean_key]
		if ResourceLoader.exists(path):
			var res = load(path)
			if res is AudioStream:
				return res
	var aliases: Dictionary = {
		"water_pour": ["water", "pour", "watering"],
		"plant_seed": ["plant", "seed", "dig"],
		"craft_tool": ["craft", "workbench"],
		"page_flip": ["page", "flip", "book"],
		"countdown_beep": ["countdown", "timer"],
		"victory_fanfare": ["victory", "fanfare", "win"],
		"storm_rain": ["rain", "storm"],
		"alarm_clock": ["alarm", "clock"]
	}
	var search_terms: Array = aliases.get(clean_key, [clean_key])
	for term in search_terms:
		for k in _project_audio_map.keys():
			if str(term) in str(k):
				var p: String = _project_audio_map[k]
				if ResourceLoader.exists(p):
					var r = load(p)
					if r is AudioStream:
						return r
	return null

func play_bgm(bgm_name: String = "overworld", volume_db: float = -12.0) -> void:
	# During the Boss Mini-Game, let the monsoon rain ambience lead so BGM doesn't clash with the countdown & rain!
	if bgm_name == "boss":
		stop_bgm()
		return
	if _current_bgm == bgm_name and is_instance_valid(_bgm_player) and _bgm_player.playing:
		return
	_current_bgm = bgm_name
	
	var stream: AudioStream = _find_and_load_stream(BGM_FILES.get(bgm_name, bgm_name))
	if stream == null:
		stream = _build_warm_16bit_bgm_loop(bgm_name)
	else:
		_enable_stream_loop(stream)
		
	_bgm_player.stream = stream
	_bgm_player.volume_db = volume_db
	_bgm_player.play()

func stop_bgm() -> void:
	_current_bgm = ""
	if is_instance_valid(_bgm_player) and _bgm_player.playing:
		_bgm_player.stop()

func _duck_bgm_temporarily(duck_seconds: float) -> void:
	if not is_instance_valid(_bgm_player) or not _bgm_player.playing:
		return
	var orig_vol: float = -12.0
	_bgm_player.volume_db = -26.0
	get_tree().create_timer(duck_seconds).timeout.connect(func():
		if is_instance_valid(_bgm_player):
			var tw = create_tween()
			tw.tween_property(_bgm_player, "volume_db", orig_vol, 0.6)
	)

func play_sfx(sfx_name: String, extra_volume_db: float = 0.0) -> void:
	var stream: AudioStream = _loaded_streams.get(sfx_name, null)
	if stream == null:
		stream = _find_and_load_stream(sfx_name)
		if stream == null:
			stream = _build_procedural_sfx_stream(sfx_name)
		_loaded_streams[sfx_name] = stream
		
	if stream == null:
		return
		
	# Duck BGM when fanfare, craft jingle, or alarm clock plays so melodies never clash
	if sfx_name in ["victory_fanfare", "craft_tool", "alarm_clock", "countdown_beep"]:
		_duck_bgm_temporarily(2.2 if sfx_name != "alarm_clock" else 4.0)
		
	var player: AudioStreamPlayer = _get_free_player()
	player.stream = stream
	var trim_db: float = float(SFX_VOLUME_TRIM_DB.get(sfx_name, -4.0))
	player.volume_db = trim_db + extra_volume_db
	
	# Subtle natural pitch variation on repetitive actions so they feel organic and cohesive
	if sfx_name in ["click", "pickup", "plant_seed", "water_pour", "page_flip"]:
		player.pitch_scale = randf_range(0.96, 1.04)
	else:
		player.pitch_scale = 1.0
		
	player.play()
	_active_players_by_name[sfx_name] = player

func stop_sfx(sfx_name: String) -> void:
	if _active_players_by_name.has(sfx_name):
		var player: AudioStreamPlayer = _active_players_by_name[sfx_name]
		if is_instance_valid(player) and player.playing:
			player.stop()
		_active_players_by_name.erase(sfx_name)

func play_ambience(sfx_name: String = "storm_rain", volume_db: float = -6.5) -> void:
	var stream: AudioStream = _loaded_streams.get(sfx_name, null)
	if stream == null:
		stream = _find_and_load_stream(sfx_name)
		if stream == null:
			stream = _build_procedural_sfx_stream(sfx_name)
		_loaded_streams[sfx_name] = stream
		
	if stream == null:
		return
	_enable_stream_loop(stream)
	_ambience_player.stream = stream
	_ambience_player.volume_db = volume_db
	if not _ambience_player.playing:
		_ambience_player.play()

func stop_ambience() -> void:
	if is_instance_valid(_ambience_player) and _ambience_player.playing:
		_ambience_player.stop()

func _enable_stream_loop(stream: AudioStream) -> void:
	if stream is AudioStreamWAV:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = int(stream.data.size() / 2.0)
	elif stream is AudioStreamOggVorbis:
		stream.loop = true
	elif stream is AudioStreamMP3:
		stream.loop = true

func _get_free_player() -> AudioStreamPlayer:
	for p in _sfx_pool:
		if not p.playing:
			return p
	return _sfx_pool[0]

func _build_procedural_sfx_stream(sfx_name: String) -> AudioStreamWAV:
	var sample_rate: int = 22050
	var duration: float = 0.20
	match sfx_name:
		"click":
			duration = 0.09
		"pickup":
			duration = 0.26
		"success":
			duration = 0.60
		"error":
			duration = 0.36
		"alarm_clock":
			duration = 4.00
		"page_flip":
			duration = 0.24
		"plant_seed":
			duration = 0.30
		"water_pour":
			duration = 0.50
		"craft_tool":
			duration = 0.80
		"countdown_beep":
			duration = 4.00
		"storm_rain":
			duration = 4.00
		"victory_fanfare":
			duration = 1.80
			
	var total_samples: int = int(sample_rate * duration)
	var data := PackedByteArray()
	data.resize(total_samples * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = sfx_name.hash()
	var prev_sample: float = 0.0
	
	for i in range(total_samples):
		var t: float = float(i) / float(sample_rate)
		var prog: float = float(i) / float(total_samples)
		var fade_edges: float = clamp(min(t / 0.008, (duration - t) / 0.015), 0.0, 1.0)
		var wave: float = 0.0
		
		match sfx_name:
			"click":
				var env: float = exp(-t * 50.0)
				wave = sin(TAU * 480.0 * t) * env * 0.32
			"pickup":
				var freq: float = 523.25 if t < 0.11 else 659.25
				var local_t: float = t if t < 0.11 else (t - 0.11)
				var env: float = sin(clamp(local_t / 0.15, 0.0, 1.0) * PI)
				wave = sin(TAU * freq * t) * env * 0.32
			"success":
				var notes: Array[float] = [523.25, 659.25, 783.99]
				var idx: int = clamp(int(t / 0.18), 0, 2)
				var local_t: float = fmod(t, 0.18)
				var env: float = sin(clamp(local_t / 0.18, 0.0, 1.0) * PI)
				wave = sin(TAU * notes[idx] * t) * env * 0.32
			"error":
				var freq: float = 220.0 if t < 0.16 else 174.61
				var env: float = 1.0 - prog
				wave = sin(TAU * freq * t) * env * 0.30
			"alarm_clock":
				var cycle_t: float = fmod(t, 1.0)
				if (cycle_t >= 0.02 and cycle_t < 0.16) or (cycle_t >= 0.24 and cycle_t < 0.38):
					wave = sin(TAU * 880.0 * t) * 0.28
			"page_flip":
				var env: float = sin(prog * PI) * exp(-t * 6.0)
				var noise: float = rng.randf_range(-1.0, 1.0)
				wave = (noise * 0.35 + sin(TAU * 340.0 * t) * 0.25) * env * 0.30
			"plant_seed":
				var env: float = sin(prog * PI) * exp(-t * 9.0)
				wave = (sin(TAU * (220.0 + prog * 180.0) * t) * 0.7 + rng.randf_range(-0.3, 0.3)) * env * 0.35
			"water_pour":
				var env: float = sin(prog * PI)
				var droplet: float = sin(TAU * (520.0 + sin(t * 28.0) * 140.0) * t)
				wave = (droplet * 0.65 + rng.randf_range(-0.35, 0.35)) * env * 0.30
			"craft_tool":
				var notes_c: Array[float] = [392.00, 523.25, 659.25, 783.99]
				var idx_c: int = clamp(int(t / 0.18), 0, 3)
				var lt_c: float = fmod(t, 0.18)
				var env_c: float = sin(clamp(lt_c / 0.18, 0.0, 1.0) * PI)
				wave = sin(TAU * notes_c[idx_c] * t) * env_c * 0.34
			"countdown_beep":
				var sec_idx: int = int(floor(t))
				var sub_t: float = t - float(sec_idx)
				if sec_idx < 3 and sub_t < 0.28:
					wave = sin(TAU * 523.25 * sub_t) * sin((sub_t / 0.28) * PI) * 0.32
				elif sec_idx == 3 and sub_t < 0.65:
					wave = sin(TAU * 783.99 * sub_t) * sin((sub_t / 0.65) * PI) * 0.36
			"storm_rain":
				var raw_noise: float = rng.randf_range(-1.0, 1.0)
				prev_sample = lerp(prev_sample, raw_noise, 0.18)
				wave = prev_sample * 0.26
			"victory_fanfare":
				var notes_v: Array[float] = [523.25, 659.25, 783.99, 1046.50]
				var idx_v: int = clamp(int(t / 0.38), 0, 3)
				var lt_v: float = fmod(t, 0.38)
				var env_v: float = sin(clamp(lt_v / 0.38, 0.0, 1.0) * PI)
				wave = sin(TAU * notes_v[idx_v] * t) * env_v * 0.34
				
		wave *= fade_edges
		var sample_int: int = int(clamp(wave * 32767.0, -32768.0, 32767.0))
		data.encode_s16(i * 2, sample_int)
		
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sample_rate
	wav.stereo = false
	wav.data = data
	return wav

# Smooth, click-free 16-bit warm acoustic pad/marimba town loop (zero pop between notes!)
func _build_warm_16bit_bgm_loop(_bgm_name: String) -> AudioStreamWAV:
	var sample_rate: int = 22050
	# Gentle C-Major -> A-minor -> F-Major -> G-Major cozy RPG town progression
	var melody: Array[float] = [
		523.25, 659.25, 783.99, 659.25,
		440.00, 523.25, 659.25, 523.25,
		349.23, 440.00, 523.25, 440.00,
		392.00, 493.88, 587.33, 493.88
	]
	var bass: Array[float] = [
		130.81, 130.81, 130.81, 130.81,
		110.00, 110.00, 110.00, 110.00,
		174.61, 174.61, 174.61, 174.61,
		196.00, 196.00, 196.00, 196.00
	]
	var note_len: float = 0.55
	var duration: float = note_len * float(melody.size())
	var total_samples: int = int(sample_rate * duration)
	var data := PackedByteArray()
	data.resize(total_samples * 2)
	
	for i in range(total_samples):
		var t: float = float(i) / float(sample_rate)
		var idx: int = clamp(int(t / note_len), 0, melody.size() - 1)
		var local_t: float = t - float(idx) * note_len
		var note_prog: float = clamp(local_t / note_len, 0.0, 1.0)
		
		# Smooth zero-crossing window (starts at 0.0 and ends at 0.0 -> ZERO clicking!)
		var smooth_win: float = sin(note_prog * PI)
		var decay: float = exp(-local_t * 2.4)
		var m_wave: float = sin(TAU * melody[idx] * local_t) * smooth_win * decay * 0.09
		var b_wave: float = sin(TAU * bass[idx] * local_t) * smooth_win * 0.06
		var wave: float = m_wave + b_wave
		
		var sample_int: int = int(clamp(wave * 32767.0, -32768.0, 32767.0))
		data.encode_s16(i * 2, sample_int)
		
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sample_rate
	wav.stereo = false
	wav.data = data
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = total_samples
	return wav
