extends Control

const RAIN_FRAMES := 12
const FRAME_TIME := 0.09
const DOOR_FRAMES := 8

var bg: TextureRect
var logo: TextureRect
var start_button: TextureButton
var flash_overlay: ColorRect
var fade: ColorRect
var glitch_rect: ColorRect

var rain_frames: Array[Texture2D] = []
var door_frames: Array[Texture2D] = []
var frame_index := 0
var frame_timer := 0.0
var playing_door := false
var door_index := 0
var door_timer := 0.0
var glitch_timer := -1.0

var rain_player: AudioStreamPlayer
var thunder_players: Array[AudioStreamPlayer] = []
var thunder_streams: Array[AudioStream] = []
var last_thunder := -1

var storm_timer := 0.0
var next_strike := 4.0
var flash_sequence: Array = []
var flash_timer := 0.0
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	rng.randomize()
	set_anchors_preset(Control.PRESET_FULL_RECT)

	for i in range(1, RAIN_FRAMES + 1):
		rain_frames.append(load("res://assets/title/title-frame-%d.webp" % i))
	# 섬광 프레임: 13=약함, 14=강함
	rain_frames.append(load("res://assets/title/title-frame-13.webp"))
	rain_frames.append(load("res://assets/title/title-frame-14.webp"))
	for i in range(1, DOOR_FRAMES + 1):
		door_frames.append(load("res://assets/title/door-frame-%d.webp" % i))

	bg = TextureRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.texture = rain_frames[0]
	add_child(bg)

	logo = TextureRect.new()
	logo.texture = load("res://assets/title/title-logo.png")
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.position = Vector2(480, 60)
	logo.size = Vector2(640, 355)
	add_child(logo)

	start_button = TextureButton.new()
	start_button.texture_normal = load("res://assets/ui/start-button.png")
	start_button.texture_hover = load("res://assets/ui/start-button-hover.png")
	start_button.texture_pressed = load("res://assets/ui/start-button-pressed.png")
	start_button.ignore_texture_size = true
	start_button.stretch_mode = TextureButton.STRETCH_SCALE
	start_button.position = Vector2(680, 710)
	start_button.size = Vector2(240, 156)
	start_button.pressed.connect(_on_start_pressed)
	add_child(start_button)

	flash_overlay = ColorRect.new()
	flash_overlay.color = Color(1, 1, 1, 0)
	flash_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(flash_overlay)

	fade = ColorRect.new()
	fade.color = Color(0, 0, 0, 0)
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fade)

	glitch_rect = ColorRect.new()
	glitch_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	glitch_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glitch_rect.visible = false
	var glitch_shader := Shader.new()
	glitch_shader.code = """
shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_nearest;
uniform float progress = 0.0;
uniform float seed = 0.0;
float hash(float n) { return fract(sin(n) * 43758.5453123); }
void fragment() {
	float step_i = floor(progress * 7.0);
	vec2 uv = SCREEN_UV;
	float band = floor(uv.y * 24.0);
	float r = hash(band * 17.0 + step_i * 31.0 + seed);
	uv.x += (r - 0.5) * 2.0 * progress * 0.07;
	float collapse = smoothstep(0.35, 1.0, progress) * 0.48;
	float y = uv.y;
	bool black = false;
	if (y < collapse || y > 1.0 - collapse) {
		black = true;
	} else {
		y = (y - collapse) / (1.0 - 2.0 * collapse);
	}
	float flick = mix(1.0, hash(step_i * 7.0 + seed) * 2.2 + 0.4, progress);
	vec4 c;
	if (black) {
		c = vec4(0.0, 0.0, 0.0, 1.0);
	} else {
		c = texture(screen_tex, vec2(uv.x, y));
		c.rgb *= flick;
		float noise = hash(band * 91.0 + step_i * 13.0);
		if (noise > 0.93) c.rgb += vec3(0.22);
	}
	float endfade = smoothstep(0.85, 1.0, progress);
	c.rgb = mix(c.rgb, vec3(0.0), endfade);
	COLOR = c;
}
"""
	var glitch_mat := ShaderMaterial.new()
	glitch_mat.shader = glitch_shader
	glitch_rect.material = glitch_mat
	glitch_rect.color = Color(1, 1, 1, 1)
	add_child(glitch_rect)

	rain_player = AudioStreamPlayer.new()
	rain_player.stream = load("res://assets/audio/rain-bgm.mp3")
	rain_player.volume_db = -9.0
	add_child(rain_player)
	if rain_player.stream is AudioStreamMP3:
		rain_player.stream.loop = true
	rain_player.play()

	for file in ["thunder-sfx.mp3", "thunder-crash.mp3", "thunder-electric.mp3", "thunder-cinematic.mp3"]:
		thunder_streams.append(load("res://assets/audio/" + file))
	for i in range(3):
		var player := AudioStreamPlayer.new()
		add_child(player)
		thunder_players.append(player)

	next_strike = rng.randf_range(4.0, 9.0)

	# 인트로 연출: 검정 화면에서 배경만 밝아지고 로고/버튼이 차례로 등장
	fade.color = Color(0, 0, 0, 1)
	logo.visible = false
	start_button.visible = false
	var intro := create_tween()
	intro.tween_property(fade, "color:a", 0.0, 2.5).from(1.0)
	intro.tween_callback(func(): logo.visible = true; logo.modulate.a = 0.0)
	intro.tween_property(logo, "modulate:a", 1.0, 1.2)
	intro.tween_callback(func(): start_button.visible = true; start_button.modulate.a = 0.0)
	intro.tween_property(start_button, "modulate:a", 1.0, 0.8)


var _shot_elapsed := 0.0

func _screenshot_check(delta: float) -> void:
	if "--shot" not in OS.get_cmdline_args() or "--autostart" in OS.get_cmdline_args():
		return
	if _shot_elapsed > 1.2:
		var img := get_viewport().get_texture().get_image()
		img.save_png("C:/Work/ZERONA19/shot-title.png")
		get_tree().quit()

var _autostart_done := false

func _process(delta: float) -> void:
	_shot_elapsed += delta
	_screenshot_check(delta)
	if "--autostart" in OS.get_cmdline_args() and not _autostart_done and _shot_elapsed > 1.0:
		_autostart_done = true
		_on_start_pressed()
	if playing_door:
		door_timer += delta
		var step := int(door_timer / 0.1) + 1
		if step != door_index and step <= DOOR_FRAMES:
			door_index = step
			bg.texture = door_frames[step - 1]
		if door_timer > 0.1 * DOOR_FRAMES + 0.25:
			get_tree().change_scene_to_file("res://scenes/game.tscn")
		return

	frame_timer += delta
	if frame_timer >= FRAME_TIME:
		frame_timer -= FRAME_TIME
		frame_index = (frame_index + 1) % RAIN_FRAMES
		if flash_sequence.is_empty():
			bg.texture = rain_frames[frame_index]

	if glitch_timer >= 0.0:
		glitch_timer += delta
		var p: float = clamp(glitch_timer / 0.45, 0.0, 1.0)
		(glitch_rect.material as ShaderMaterial).set_shader_parameter("progress", p)
		if glitch_timer > 0.45:
			glitch_timer = -1.0
			glitch_rect.visible = false
			(glitch_rect.material as ShaderMaterial).set_shader_parameter("progress", 0.0)
			playing_door = true
			logo.visible = false
			start_button.visible = false
		return

	# 폭풍 스케줄
	if flash_sequence.is_empty():
		storm_timer += delta
		if storm_timer >= next_strike:
			storm_timer = 0.0
			next_strike = _next_interval()
			_start_strike()
	else:
		flash_timer -= delta
		if flash_timer <= 0.0:
			var step_data = flash_sequence.pop_front()
			if step_data == null:
				bg.texture = rain_frames[frame_index]
				flash_overlay.color = Color(1, 1, 1, 0)
			elif step_data[0] == 0:
				bg.texture = rain_frames[frame_index]
				flash_overlay.color = Color(1, 1, 1, 0)
				flash_timer = step_data[1]
			else:
				# step_data: [섬광레벨 1=약 2=강, 지속시간]
				bg.texture = rain_frames[11 + step_data[0]]
				flash_overlay.color = Color(1, 1, 1, 0.06 * step_data[0])
				flash_timer = step_data[1]

func _next_interval() -> float:
	var roll := rng.randf()
	if roll < 0.18:
		return rng.randf_range(5.0, 8.0)  # 빠른 연타
	if roll < 0.38:
		return rng.randf_range(22.0, 35.0)  # 긴 가뭄
	return rng.randf_range(11.0, 19.0)

func _start_strike() -> void:
	# 섬광 1~3회, 강(2)/약(1) 혼합, 유지 길이와 간격 랜덤. [레벨,시간] 쌍, 레벨 0은 간격(정상 프레임)
	flash_sequence.clear()
	var count := rng.randi_range(1, 3)
	var strong_first := rng.randf() < 0.6
	for i in range(count):
		var level := 2 if (i == 0 and strong_first) or rng.randf() < 0.4 else 1
		flash_sequence.append([level, rng.randf_range(0.06, 0.16)])
		flash_sequence.append([0, rng.randf_range(0.05, 0.12)])

	# 먼 폭풍: 15%는 섬광 없이 천둥만
	if rng.randf() < 0.15:
		flash_sequence.clear()
		_play_thunder(rng.randf_range(0.8, 1.8), true)
		return

	var delay := rng.randf_range(0.12, 1.4)
	_play_thunder(delay, false)

func _play_thunder(delay: float, distant: bool) -> void:
	var index := rng.randi_range(0, thunder_streams.size() - 1)
	if index == last_thunder:
		index = (index + 1) % thunder_streams.size()
	last_thunder = index
	var player: AudioStreamPlayer = thunder_players.filter(func(p): return not p.playing).pop_front()
	if player == null:
		return
	player.stream = thunder_streams[index]
	if distant:
		player.volume_db = linear_to_db(rng.randf_range(0.3, 0.5))
	else:
		player.volume_db = linear_to_db(rng.randf_range(0.8, 1.0))
	player.pitch_scale = rng.randf_range(0.9, 1.15)
	get_tree().create_timer(delay).timeout.connect(func():
		if is_instance_valid(player):
			player.play()
	)

func _on_start_pressed() -> void:
	if playing_door or glitch_timer >= 0.0:
		return
	glitch_timer = 0.0
	glitch_rect.visible = true
	(glitch_rect.material as ShaderMaterial).set_shader_parameter("seed", rng.randf() * 100.0)
	start_button.disabled = true

func _exit_tree() -> void:
	if is_instance_valid(rain_player):
		rain_player.stop()
