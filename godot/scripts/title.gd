extends Control

const RAIN_FRAMES := 12
const FRAME_TIME := 0.09
const DOOR_FRAMES := 8
const DOOR_STEP_TIME := 0.18
const DOOR_TO_GAME_DELAY := 2.0

const MENU_ITEMS: Array[String] = ["새 게임", "이어하기", "설정", "종료"]
const MENU_TOP: float = 612.0
const MENU_WIDTH: float = 276.0
const MENU_ROW_HEIGHT: float = 62.0
const CHEV_WIDTH: float = 29.0
const CHEV_HEIGHT: float = 24.0
const CHEV_MARGIN: float = 30.0
const FRAME_SIZE: Vector2 = Vector2(276.0, 109.0)
const COLOR_SELECTED: Color = Color(0.95, 0.92, 0.80)
const COLOR_UNSELECTED: Color = Color(0.76, 0.80, 0.76, 0.90)

var bg: TextureRect
var logo: TextureRect
var menu_root: Control
var selector_markers: Array = []  # [왼쪽, 오른쪽] 꺾쇠
var menu_buttons: Array[Button] = []
var menu_font: Font
var selected_index := 0
var selector_tween: Tween
var status_label: Label
var status_tween: Tween
var flash_overlay: ColorRect
var fade: ColorRect
var glitch_rect: ColorRect
var settings_panel: PanelContainer
var settings_backdrop: ColorRect
var settings_small_font: Font
var bgm_segs: Array[Button] = []
var sfx_segs: Array[Button] = []
var bgm_pct: Label
var sfx_pct: Label
var bgm_mute_btn: TextureButton
var sfx_mute_btn: TextureButton
var fs_off_btn: Button
var fs_on_btn: Button
var diff_panel: Panel
var diff_backdrop: ColorRect
var cont_panel: PanelContainer
var cont_backdrop: ColorRect
var cont_list: VBoxContainer
var diff_pending := false

var rain_frames: Array[Texture2D] = []
var door_frames: Array[Texture2D] = []
var frame_index := 0
var frame_timer := 0.0
var playing_door := false
var door_index := 0
var door_timer := 0.0
var glitch_timer := -1.0

var rain_player: AudioStreamPlayer
var door_player: AudioStreamPlayer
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

	menu_font = load("res://assets/fonts/Galmuri11-Bold.ttf") as Font
	settings_small_font = load("res://assets/fonts/Galmuri11.ttf") as Font

	# 이동형 메뉴: 바깥 프레임은 선택 항목을 따라 슬라이드하고, 행 버튼은 투명하게 얹는다.
	menu_root = Control.new()
	menu_root.position = Vector2((1600.0 - MENU_WIDTH) / 2.0, MENU_TOP)
	menu_root.size = Vector2(MENU_WIDTH, MENU_ROW_HEIGHT * float(MENU_ITEMS.size()))
	menu_root.mouse_filter = Control.MOUSE_FILTER_PASS
	menu_root.modulate.a = 0.0
	add_child(menu_root)

	var chev_tex: Texture2D = load("res://assets/ui/menu-chevron.png")
	for side in range(2):
		var marker := TextureRect.new()
		marker.texture = chev_tex
		marker.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		marker.stretch_mode = TextureRect.STRETCH_SCALE
		marker.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
		marker.flip_h = side == 1
		marker.size = Vector2(CHEV_WIDTH, CHEV_HEIGHT)
		marker.position = Vector2(_marker_x(side), _marker_y(selected_index))
		menu_root.add_child(marker)
		selector_markers.append(marker)

	var empty_box := StyleBoxEmpty.new()
	for i in range(MENU_ITEMS.size()):
		var row := Button.new()
		row.text = MENU_ITEMS[i]
		row.focus_mode = Control.FOCUS_NONE
		row.position = Vector2(0.0, _row_y(i))
		row.size = Vector2(MENU_WIDTH, MENU_ROW_HEIGHT)
		row.add_theme_font_override("font", menu_font)
		row.add_theme_font_size_override("font_size", 22)
		row.add_theme_color_override("font_color", COLOR_UNSELECTED)
		row.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.75))
		row.add_theme_constant_override("shadow_offset_x", 0)
		row.add_theme_constant_override("shadow_offset_y", 2)
		row.add_theme_stylebox_override("normal", empty_box)
		row.add_theme_stylebox_override("hover", empty_box)
		row.add_theme_stylebox_override("pressed", empty_box)
		row.add_theme_stylebox_override("focus", empty_box)
		row.add_theme_stylebox_override("disabled", empty_box)
		row.mouse_entered.connect(_on_row_hover.bind(i))
		row.pressed.connect(_on_row_pressed.bind(i))
		menu_root.add_child(row)
		menu_buttons.append(row)
	for marker in selector_markers:
		menu_root.move_child(marker, menu_root.get_child_count() - 1)
	_refresh_menu()

	status_label = Label.new()
	status_label.add_theme_font_override("font", menu_font)
	status_label.add_theme_font_size_override("font_size", 22)
	status_label.add_theme_color_override("font_color", COLOR_SELECTED)
	status_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.75))
	status_label.add_theme_constant_override("shadow_offset_x", 0)
	status_label.add_theme_constant_override("shadow_offset_y", 2)
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	status_label.position = Vector2(0.0, 546.0)
	status_label.size = Vector2(1600.0, 32.0)
	status_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status_label.text = ""
	status_label.modulate.a = 0.0
	add_child(status_label)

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
	rain_player.volume_db = _bgm_db()
	add_child(rain_player)
	if rain_player.stream is AudioStreamMP3:
		rain_player.stream.loop = true
	rain_player.play()

	door_player = AudioStreamPlayer.new()
	door_player.stream = load("res://assets/audio/door-open.mp3")
	door_player.volume_db = _door_db()
	add_child(door_player)
	if not OS.has_feature("web"):
		_apply_fullscreen()

	for file in ["thunder-sfx.mp3", "thunder-crash.mp3", "thunder-electric.mp3", "thunder-cinematic.mp3"]:
		thunder_streams.append(load("res://assets/audio/" + file))
	for i in range(3):
		var player := AudioStreamPlayer.new()
		add_child(player)
		thunder_players.append(player)

	next_strike = rng.randf_range(4.0, 9.0)

	# 인트로 연출: 검정 화면에서 배경만 밝아지고 로고/메뉴가 차례로 등장
	fade.color = Color(0, 0, 0, 1)
	logo.visible = false
	menu_root.visible = false
	var intro := create_tween()
	intro.tween_property(fade, "color:a", 0.0, 2.5).from(1.0)
	intro.tween_callback(func(): logo.visible = true; logo.modulate.a = 0.0)
	intro.tween_property(logo, "modulate:a", 1.0, 1.2)
	intro.tween_callback(func(): menu_root.visible = true; menu_root.modulate.a = 0.0)
	intro.tween_property(menu_root, "modulate:a", 1.0, 0.8)


var _shot_elapsed := 0.0
var _shot_taken := false
var _settings_tested := false

func _screenshot_check(delta: float) -> void:
	if "--shot" not in OS.get_cmdline_args() or "--autostart" in OS.get_cmdline_args():
		return
	if "--testsettings" in OS.get_cmdline_args() and _shot_elapsed > 5.5 and not _settings_tested:
		_settings_tested = true
		_open_settings()
	if "--testdiff" in OS.get_cmdline_args() and _shot_elapsed > 5.5 and not _settings_tested:
		_settings_tested = true
		_open_difficulty()
	if "--testcont" in OS.get_cmdline_args() and _shot_elapsed > 5.5 and not _settings_tested:
		_settings_tested = true
		_open_continue()
	if _shot_elapsed > 6.5 and not _shot_taken:
		_shot_taken = true
		var img := get_viewport().get_texture().get_image()
		img.save_png("C:/Work/ZERONA19/shot-title.png")
		if "--keepopen" not in OS.get_cmdline_args():
			get_tree().quit()

var _autostart_done := false

func _process(delta: float) -> void:
	_shot_elapsed += delta
	_screenshot_check(delta)
	if not selector_markers.is_empty():
		var pulse := 0.72 + 0.28 * sin(Time.get_ticks_msec() / 1000.0 * 3.5)
		for marker in selector_markers:
			marker.modulate.a = pulse
	if "--autostart" in OS.get_cmdline_args() and not _autostart_done and _shot_elapsed > 1.0:
		_autostart_done = true
		_on_start_pressed()
	# 테스트용 자동 난이도 선택 — autostart 후 난이도 패널에서 멈추지 않게
	if "--autostart" in OS.get_cmdline_args() and diff_panel != null and diff_panel.visible:
		_on_difficulty_picked(1)
	if playing_door:
		door_timer += delta
		var step := int(door_timer / DOOR_STEP_TIME) + 1
		if step != door_index and step <= DOOR_FRAMES:
			door_index = step
			bg.texture = door_frames[step - 1]
		if door_timer > DOOR_TO_GAME_DELAY:
			if diff_pending:
				if diff_panel == null or not diff_panel.visible:
					_open_difficulty()
			else:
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
			door_timer = 0.0
			door_index = 0
			logo.visible = false
			menu_root.visible = false
			if is_instance_valid(door_player):
				door_player.volume_db = _door_db()
				door_player.play()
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
		player.volume_db = linear_to_db(rng.randf_range(0.3, 0.5) * GameState.sfx_volume) if GameState.sfx_volume > 0.0 else -80.0
	else:
		player.volume_db = linear_to_db(rng.randf_range(0.8, 1.0) * GameState.sfx_volume) if GameState.sfx_volume > 0.0 else -80.0
	player.pitch_scale = rng.randf_range(0.9, 1.15)
	get_tree().create_timer(delay).timeout.connect(func():
		if is_instance_valid(player):
			player.play()
	)

func _bgm_db() -> float:
	return linear_to_db(GameState.bgm_volume * 0.35) if GameState.bgm_volume > 0.0 else -80.0

func _door_db() -> float:
	return linear_to_db(0.95 * GameState.sfx_volume) if GameState.sfx_volume > 0.0 else -80.0

const LEVEL_STEPS := 10

# 설정창 팔레트 (벙커 철판 터미널)
const COL_SET_CREAM := Color(0.949, 0.918, 0.800)
const COL_SET_HEAD := Color(0.463, 0.608, 0.510)
const COL_SET_SECTION := Color(0.471, 0.647, 0.529)
const COL_SET_TEXT := Color(0.871, 0.894, 0.855)
const COL_SET_PCT := Color(0.659, 0.839, 0.682)
const COL_SET_NOTE := Color(0.412, 0.510, 0.439)
const COL_SET_FOOT := Color(0.424, 0.525, 0.455)
const COL_SET_MUTED := Color(0.431, 0.518, 0.463)
const COL_SET_DIV := Color(0.165, 0.243, 0.196)
const COL_SET_DIV_FOOT := Color(0.141, 0.212, 0.173)
const COL_SET_LED_ON := Color(0.463, 0.804, 0.502)
const COL_SET_LED_ON_EDGE := Color(0.294, 0.549, 0.333)
const COL_SET_LED_OFF := Color(0.078, 0.118, 0.098)
const COL_SET_LED_OFF_EDGE := Color(0.176, 0.255, 0.204)
const COL_SET_BOX_FILL := Color(0.063, 0.094, 0.078)
const COL_SET_BOX_EDGE := Color(0.255, 0.373, 0.298)
const COL_SET_SEG_ON := Color(0.165, 0.290, 0.212)
const COL_SET_SEG_ON_EDGE := Color(0.424, 0.725, 0.471)
const COL_SET_BTN_FILL := Color(0.149, 0.220, 0.173)
const COL_SET_BTN_EDGE := Color(0.463, 0.714, 0.502)

const SETTINGS_SIZE := Vector2(760, 550)
const SETTINGS_POS := Vector2(420, 175)

func _open_settings() -> void:
	if settings_panel != null:
		settings_backdrop.visible = true
		settings_panel.visible = true
		_refresh_settings_ui()
		return

	# 뒤 배경 어둡게 (설정창과 함께 열고 닫는다)
	settings_backdrop = ColorRect.new()
	settings_backdrop.color = Color(0.024, 0.035, 0.031, 0.69)
	settings_backdrop.position = Vector2.ZERO
	settings_backdrop.size = Vector2(1600, 900)
	settings_backdrop.z_index = 39
	settings_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(settings_backdrop)

	settings_panel = PanelContainer.new()
	settings_panel.position = SETTINGS_POS
	settings_panel.size = SETTINGS_SIZE
	settings_panel.z_index = 40
	settings_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var pst := StyleBoxTexture.new()
	pst.texture = load("res://assets/ui/settings-panel.png")
	pst.content_margin_left = 32
	pst.content_margin_right = 32
	pst.content_margin_top = 32
	pst.content_margin_bottom = 32
	settings_panel.add_theme_stylebox_override("panel", pst)

	# 내용 영역: 베젤 안쪽 CRT 화면과 같은 696x486
	var root := Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	settings_panel.add_child(root)
	_build_settings_ui(root)
	_refresh_settings_ui()
	add_child(settings_panel)

func _build_settings_ui(root: Control) -> void:
	# 헤더
	var header := Panel.new()
	header.position = Vector2.ZERO
	header.size = Vector2(696, 56)
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hst := StyleBoxFlat.new()
	hst.bg_color = Color(0.07, 0.11, 0.09)
	hst.border_color = Color(0.24, 0.36, 0.29)
	hst.border_width_bottom = 2
	hst.set_corner_radius_all(0)
	header.add_theme_stylebox_override("panel", hst)
	root.add_child(header)
	root.add_child(_settings_label("SYSTEM // CONFIG", 14, COL_SET_HEAD, Rect2(24, 9, 320, 30), settings_small_font))
	root.add_child(_settings_label("설 정", 24, COL_SET_CREAM, Rect2(380, 7, 281, 35), menu_font, true))

	# AUDIO
	root.add_child(_settings_label("AUDIO", 13, COL_SET_SECTION, Rect2(26, 75, 120, 20), settings_small_font))
	root.add_child(_settings_divider(86, 85, 584, COL_SET_DIV))
	_build_level_row(root, "배경음", 108.0, true)
	_build_level_row(root, "효과음", 166.0, false)

	# DISPLAY & SYSTEM
	root.add_child(_settings_label("DISPLAY & SYSTEM", 13, COL_SET_SECTION, Rect2(26, 237, 220, 20), settings_small_font))
	root.add_child(_settings_divider(174, 247, 496, COL_SET_DIV))

	root.add_child(_settings_label("전체화면", 20, COL_SET_TEXT, Rect2(32, 271, 110, 30), menu_font))
	var fs_box := Panel.new()
	fs_box.position = Vector2(155, 270)
	fs_box.size = Vector2(190, 38)
	fs_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fs_box.add_theme_stylebox_override("panel", _settings_box_style())
	root.add_child(fs_box)
	fs_off_btn = _build_seg_button("꺼짐", Vector2(4, 4))
	fs_off_btn.pressed.connect(_on_fs_off_pressed)
	fs_on_btn = _build_seg_button("켜짐", Vector2(96, 4))
	fs_on_btn.pressed.connect(_on_fs_on_pressed)
	fs_box.add_child(fs_off_btn)
	fs_box.add_child(fs_on_btn)

	root.add_child(_settings_label("언어", 20, COL_SET_TEXT, Rect2(32, 329, 110, 30), menu_font))
	var lang_btn := Button.new()
	lang_btn.text = "한국어"
	lang_btn.position = Vector2(155, 328)
	lang_btn.size = Vector2(160, 38)
	lang_btn.focus_mode = Control.FOCUS_NONE
	lang_btn.disabled = true
	lang_btn.add_theme_font_override("font", menu_font)
	lang_btn.add_theme_font_size_override("font_size", 18)
	lang_btn.add_theme_color_override("font_disabled_color", Color(0.82, 0.86, 0.80))
	lang_btn.add_theme_stylebox_override("disabled", _settings_box_style())
	lang_btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	root.add_child(lang_btn)
	root.add_child(_settings_label("(추후 지원 예정)", 14, COL_SET_NOTE, Rect2(328, 331, 240, 30), settings_small_font))

	# 푸터
	root.add_child(_settings_divider(22, 414, 652, COL_SET_DIV_FOOT))
	root.add_child(_settings_label("ESC : 저장 후 닫기", 14, COL_SET_FOOT, Rect2(30, 430, 320, 30), settings_small_font))
	var close_btn := Button.new()
	close_btn.text = "닫 기"
	close_btn.position = Vector2(514, 428)
	close_btn.size = Vector2(154, 44)
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.add_theme_font_override("font", menu_font)
	close_btn.add_theme_font_size_override("font_size", 20)
	close_btn.add_theme_stylebox_override("normal", _settings_button_style(COL_SET_BTN_FILL, COL_SET_BTN_EDGE))
	close_btn.add_theme_stylebox_override("hover", _settings_button_style(Color(0.20, 0.29, 0.23), Color(0.56, 0.80, 0.59)))
	close_btn.add_theme_stylebox_override("pressed", _settings_button_style(Color(0.11, 0.17, 0.13), Color(0.56, 0.80, 0.59)))
	close_btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	close_btn.add_theme_color_override("font_color", COL_SET_CREAM)
	close_btn.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 0.92))
	close_btn.add_theme_color_override("font_pressed_color", COL_SET_CREAM)
	close_btn.pressed.connect(_on_settings_closed)
	root.add_child(close_btn)

func _settings_label(text: String, px: int, col: Color, rect: Rect2, font_res: Font = null, right_align := false) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.position = rect.position
	lbl.size = rect.size
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if right_align else HORIZONTAL_ALIGNMENT_LEFT
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var font_use: Font = font_res if font_res != null else menu_font
	lbl.add_theme_font_override("font", font_use)
	lbl.add_theme_font_size_override("font_size", px)
	lbl.add_theme_color_override("font_color", col)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return lbl

func _settings_divider(x: float, y: float, w: float, col: Color) -> ColorRect:
	var line := ColorRect.new()
	line.color = col
	line.position = Vector2(x, y)
	line.size = Vector2(w, 2)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return line

func _settings_box_style() -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = COL_SET_BOX_FILL
	st.border_color = COL_SET_BOX_EDGE
	st.set_border_width_all(2)
	st.set_corner_radius_all(0)
	return st

func _settings_button_style(bg: Color, border: Color) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = bg
	st.border_color = border
	st.set_border_width_all(2)
	st.set_corner_radius_all(0)
	return st

func _build_seg_button(text: String, pos: Vector2) -> Button:
	var b := Button.new()
	b.text = text
	b.position = pos
	b.size = Vector2(90, 30)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", menu_font)
	b.add_theme_font_size_override("font_size", 17)
	return b

func _build_level_row(parent: Control, label_text: String, y: float, is_bgm: bool) -> void:
	parent.add_child(_settings_label(label_text, 20, COL_SET_TEXT, Rect2(32, y - 1.0, 110, 30), menu_font))
	var segs: Array[Button] = []
	for i in range(LEVEL_STEPS):
		var seg := Button.new()
		seg.position = Vector2(155.0 + float(i) * 38.0, y)
		seg.size = Vector2(30, 30)
		seg.focus_mode = Control.FOCUS_NONE
		var step := i + 1
		seg.pressed.connect(func() -> void: _on_level_pressed(is_bgm, float(step) / float(LEVEL_STEPS)))
		parent.add_child(seg)
		segs.append(seg)
	var pct := _settings_label("0%", 18, COL_SET_PCT, Rect2(541, y - 2.0, 52, 30), menu_font)
	parent.add_child(pct)
	var mute := TextureButton.new()
	mute.position = Vector2(613, y - 1.0)
	mute.size = Vector2(32, 32)
	mute.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	mute.focus_mode = Control.FOCUS_NONE
	mute.mouse_entered.connect(func() -> void: mute.modulate = Color(1.25, 1.25, 1.25))
	mute.mouse_exited.connect(func() -> void: mute.modulate = Color.WHITE)
	mute.pressed.connect(func() -> void: _on_mute_pressed(is_bgm))
	parent.add_child(mute)
	if is_bgm:
		bgm_segs = segs
		bgm_pct = pct
		bgm_mute_btn = mute
	else:
		sfx_segs = segs
		sfx_pct = pct
		sfx_mute_btn = mute

func _refresh_settings_ui() -> void:
	if settings_panel == null:
		return
	_refresh_level_row(bgm_segs, GameState.bgm_volume)
	_refresh_level_row(sfx_segs, GameState.sfx_volume)
	if bgm_pct != null:
		bgm_pct.text = "%d%%" % roundi(GameState.bgm_volume * 100.0)
	if sfx_pct != null:
		sfx_pct.text = "%d%%" % roundi(GameState.sfx_volume * 100.0)
	_refresh_mute_buttons()
	_refresh_fs_btn()

func _refresh_level_row(segs: Array[Button], value: float) -> void:
	var lit := roundi(float(LEVEL_STEPS) * value)
	for i in range(segs.size()):
		var seg: Button = segs[i]
		var on: bool = i < lit
		seg.add_theme_stylebox_override("normal", _led_style(on))
		seg.add_theme_stylebox_override("hover", _led_style(on, true))
		seg.add_theme_stylebox_override("pressed", _led_style(on, true))
		seg.add_theme_stylebox_override("disabled", _led_style(on))
		seg.add_theme_stylebox_override("focus", StyleBoxEmpty.new())

func _led_style(on: bool, hover := false) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = COL_SET_LED_ON if on else COL_SET_LED_OFF
	st.border_color = COL_SET_LED_ON_EDGE if on else COL_SET_LED_OFF_EDGE
	st.set_border_width_all(2)
	st.set_corner_radius_all(0)
	if hover:
		st.bg_color = st.bg_color.lightened(0.10)
	return st

var _tex_sound_on: Texture2D = null
var _tex_sound_off: Texture2D = null

func _refresh_mute_buttons() -> void:
	if _tex_sound_on == null:
		_tex_sound_on = load("res://assets/ui/sound-on.png")
		_tex_sound_off = load("res://assets/ui/sound-off.png")
	for pair in [[bgm_mute_btn, GameState.bgm_volume], [sfx_mute_btn, GameState.sfx_volume]]:
		var btn: TextureButton = pair[0]
		if btn != null:
			btn.texture_normal = _tex_sound_on if pair[1] > 0.0 else _tex_sound_off

func _on_mute_pressed(is_bgm: bool) -> void:
	if is_bgm:
		if GameState.bgm_volume > 0.0:
			GameState.bgm_saved_volume = GameState.bgm_volume
			_on_level_pressed(true, 0.0)
		else:
			_on_level_pressed(true, GameState.bgm_saved_volume)
	else:
		if GameState.sfx_volume > 0.0:
			GameState.sfx_saved_volume = GameState.sfx_volume
			_on_level_pressed(false, 0.0)
		else:
			_on_level_pressed(false, GameState.sfx_saved_volume)
	_refresh_mute_buttons()

func _on_level_pressed(is_bgm: bool, v: float) -> void:
	# 켜진 단계를 다시 누르면 음소거(0) — LED 바라 최소 1단만 있으면 뮤트 불가라 토글 필요
	var cur: float = GameState.bgm_volume if is_bgm else GameState.sfx_volume
	if absf(v - cur) < 0.001:
		v = 0.0
	if is_bgm:
		_on_bgm_changed(v)
		_refresh_level_row(bgm_segs, v)
		if bgm_pct != null:
			bgm_pct.text = "%d%%" % roundi(v * 100.0)
	else:
		_on_sfx_changed(v)
		_refresh_level_row(sfx_segs, v)
		if sfx_pct != null:
			sfx_pct.text = "%d%%" % roundi(v * 100.0)

func _on_bgm_changed(v: float) -> void:
	GameState.bgm_volume = v
	rain_player.volume_db = _bgm_db()

func _on_sfx_changed(v: float) -> void:
	GameState.sfx_volume = v

func _refresh_fs_btn() -> void:
	if fs_off_btn == null or fs_on_btn == null:
		return
	_style_seg_button(fs_off_btn, not GameState.fullscreen)
	_style_seg_button(fs_on_btn, GameState.fullscreen)

func _style_seg_button(b: Button, active: bool) -> void:
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0, 0, 0, 0)
	st.border_color = Color(0, 0, 0, 0)
	st.set_border_width_all(1)
	st.set_corner_radius_all(0)
	if active:
		st.bg_color = COL_SET_SEG_ON
		st.border_color = COL_SET_SEG_ON_EDGE
	b.add_theme_stylebox_override("normal", st)
	b.add_theme_stylebox_override("hover", st)
	b.add_theme_stylebox_override("pressed", st)
	b.add_theme_stylebox_override("disabled", st)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_color_override("font_color", COL_SET_CREAM if active else COL_SET_MUTED)
	b.add_theme_color_override("font_hover_color", COL_SET_CREAM)
	b.add_theme_color_override("font_pressed_color", COL_SET_CREAM)

func _on_fs_off_pressed() -> void:
	GameState.fullscreen = false
	_apply_fullscreen()
	_refresh_fs_btn()

func _on_fs_on_pressed() -> void:
	GameState.fullscreen = true
	_apply_fullscreen()
	_refresh_fs_btn()

func _on_settings_closed() -> void:
	GameState.save_settings()
	if settings_panel != null:
		settings_panel.visible = false
	if settings_backdrop != null:
		settings_backdrop.visible = false

func _apply_fullscreen() -> void:
	if GameState.fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)

func _row_y(index: int) -> float:
	return float(index) * MENU_ROW_HEIGHT

func _marker_y(index: int) -> float:
	return _row_y(index) + (MENU_ROW_HEIGHT - CHEV_HEIGHT) / 2.0

func _marker_x(side: int) -> float:
	if side == 0:
		return CHEV_MARGIN
	return MENU_WIDTH - CHEV_MARGIN - CHEV_WIDTH

func _menu_input_allowed() -> bool:
	return menu_root != null and menu_root.visible and not playing_door and glitch_timer < 0.0 and (settings_panel == null or not settings_panel.visible) and (diff_panel == null or not diff_panel.visible)

func _refresh_menu() -> void:
	for i in range(menu_buttons.size()):
		var row: Button = menu_buttons[i]
		var is_selected: bool = i == selected_index
		row.add_theme_font_size_override("font_size", 24 if is_selected else 22)
		var color: Color = COLOR_SELECTED if is_selected else COLOR_UNSELECTED
		row.add_theme_color_override("font_color", color)
		row.add_theme_color_override("font_hover_color", COLOR_SELECTED)
		row.add_theme_color_override("font_pressed_color", COLOR_SELECTED)
		row.add_theme_color_override("font_disabled_color", color)

func _set_selected(index: int, animate: bool = true) -> void:
	selected_index = index
	_refresh_menu()
	if selector_markers.is_empty():
		return
	var target_y: float = _marker_y(index)
	if selector_tween != null and selector_tween.is_valid():
		selector_tween.kill()
	if not animate:
		for marker in selector_markers:
			marker.position.y = target_y
		return
	selector_tween = create_tween()
	selector_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	selector_tween.set_parallel(true)
	for marker in selector_markers:
		selector_tween.tween_property(marker, "position:y", target_y, 0.14)

func _show_status(text: String) -> void:
	if status_label == null:
		return
	status_label.text = text
	status_label.modulate.a = 1.0
	if status_tween != null and status_tween.is_valid():
		status_tween.kill()
	status_tween = create_tween()
	status_tween.tween_interval(1.5)
	status_tween.tween_property(status_label, "modulate:a", 0.0, 0.4)

func _on_row_hover(index: int) -> void:
	if not _menu_input_allowed():
		return
	if selected_index != index:
		_set_selected(index)

func _on_row_pressed(index: int) -> void:
	if playing_door or glitch_timer >= 0.0:
		return
	_set_selected(index)
	_activate(index)

const DIFF_DESC := {
	1: ["처음 플레이에 적합", "기한 30일\n무증상 보균자 없음\n시작 자원 넉넉함\n감염률 30~55% · 전파율 33%\n치료제 개발 속도 빠름"],
	2: ["표준적인 생존 경험", "기한 45일\n무증상 보균자 등장\n대신 격리시설 확장 비용 저렴\n감염률 30~55% · 전파율 40%"],
	3: ["긴장된 생존", "기한 60일\n무증상 보균자 등장\n감염률 35~60% · 전파율 50%\n시작 자원 감소"],
	4: ["극한의 스크리닝", "기한 80일\n검사 위음성 존재\n감염률 40~65% · 전파율 60%\n시작 자원 부족"],
	5: ["생존을 장담할 수 없음", "기한 100일\n검사 위음성 존재\n감염률 45~70% · 전파율 70%\n격리 확장 비쌈 · 최소한의 자원"],
}

func _open_difficulty() -> void:
	if diff_panel == null:
		# 전체화면 오버레이: 배경을 거의 불투명하게 덮고 카드 5장을 가로로
		diff_backdrop = ColorRect.new()
		diff_backdrop.color = Color(0.012, 0.02, 0.016, 0.96)
		diff_backdrop.position = Vector2.ZERO
		diff_backdrop.size = Vector2(1600, 900)
		diff_backdrop.z_index = 44
		diff_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
		add_child(diff_backdrop)

		diff_panel = Panel.new()
		diff_panel.position = Vector2.ZERO
		diff_panel.size = Vector2(1600, 900)
		diff_panel.z_index = 45
		diff_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var empty_sb := StyleBoxEmpty.new()
		diff_panel.add_theme_stylebox_override("panel", empty_sb)

		var head := Label.new()
		head.text = "난이도 선택"
		head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		head.position = Vector2(0, 42)
		head.size = Vector2(1600, 44)
		head.add_theme_font_override("font", menu_font)
		head.add_theme_font_size_override("font_size", 34)
		head.add_theme_color_override("font_color", COL_SET_CREAM)
		head.mouse_filter = Control.MOUSE_FILTER_IGNORE
		diff_panel.add_child(head)
		var sub := Label.new()
		sub.text = "한 번 선택하면 해당 플레이 동안 유지됩니다   ·   ESC: 돌아가기"
		sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sub.position = Vector2(0, 94)
		sub.size = Vector2(1600, 24)
		sub.add_theme_font_override("font", settings_small_font)
		sub.add_theme_font_size_override("font_size", 15)
		sub.add_theme_color_override("font_color", COL_SET_NOTE)
		sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
		diff_panel.add_child(sub)

		var card_w := 280.0
		var gap := 16.0
		var total_w: float = card_w * 5 + gap * 4
		var x0: float = (1600.0 - total_w) / 2.0
		for i in range(5):
			var card := _build_diff_card(i + 1)
			card.position = Vector2(x0 + i * (card_w + gap), 140)
			diff_panel.add_child(card)
		add_child(diff_panel)
	diff_backdrop.visible = true
	diff_panel.visible = true

func _build_diff_card(lv: int) -> Button:
	var d: Dictionary = GameState.DIFFICULTIES[lv]
	var tone: Color = COL_SET_CREAM if lv <= 2 else (Color(0.95, 0.75, 0.45) if lv <= 4 else Color(0.95, 0.45, 0.4))
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.size = Vector2(280, 668)
	b.add_theme_stylebox_override("normal", _settings_button_style(Color(0.055, 0.082, 0.068, 0.92), COL_SET_BOX_EDGE))
	b.add_theme_stylebox_override("hover", _settings_button_style(Color(0.13, 0.19, 0.15, 0.95), tone))
	b.add_theme_stylebox_override("pressed", _settings_button_style(Color(0.09, 0.14, 0.11, 0.95), tone))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var locked: bool = lv > GameState.max_unlocked
	if locked:
		b.disabled = true
	else:
		b.pressed.connect(_on_difficulty_picked.bind(lv))

	var img := TextureRect.new()
	var tex_path := "res://assets/title/diff-%d.png" % lv
	if ResourceLoader.exists(tex_path):
		img.texture = load(tex_path)
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	img.position = Vector2(8, 8)
	img.size = Vector2(264, 364)
	img.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(img)

	var t := Label.new()
	t.text = "%d. %s" % [lv, d.dname]
	t.position = Vector2(14, 384)
	t.size = Vector2(252, 34)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_override("font", menu_font)
	t.add_theme_font_size_override("font_size", 24)
	t.add_theme_color_override("font_color", tone)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(t)

	var st := Label.new()
	st.text = DIFF_DESC[lv][0]
	st.position = Vector2(14, 420)
	st.size = Vector2(252, 24)
	st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	st.add_theme_font_override("font", settings_small_font)
	st.add_theme_font_size_override("font_size", 14)
	st.add_theme_color_override("font_color", COL_SET_NOTE)
	st.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(st)

	var desc := Label.new()
	desc.text = DIFF_DESC[lv][1]
	desc.position = Vector2(16, 456)
	desc.size = Vector2(248, 200)
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.add_theme_font_override("font", settings_small_font)
	desc.add_theme_font_size_override("font_size", 14)
	desc.add_theme_color_override("font_color", COL_SET_TEXT)
	desc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(desc)
	if locked:
		# 잠금: 카드 전체를 어둡게 눌러 비주얼로 닫힌 느낌
		var veil := ColorRect.new()
		veil.color = Color(0.01, 0.015, 0.012, 0.72)
		veil.position = Vector2(4, 4)
		veil.size = Vector2(272, 660)
		veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(veil)
		var lock_label := Label.new()
		lock_label.text = "잠금"
		lock_label.position = Vector2(0, 180)
		lock_label.size = Vector2(280, 40)
		lock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lock_label.add_theme_font_override("font", menu_font)
		lock_label.add_theme_font_size_override("font_size", 30)
		lock_label.add_theme_color_override("font_color", Color(0.6, 0.65, 0.6))
		lock_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(lock_label)
		var hint := Label.new()
		hint.text = "%d단계 클리어 시 해금" % (lv - 1)
		hint.position = Vector2(0, 224)
		hint.size = Vector2(280, 24)
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hint.add_theme_font_override("font", settings_small_font)
		hint.add_theme_font_size_override("font_size", 13)
		hint.add_theme_color_override("font_color", Color(0.5, 0.55, 0.5))
		hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(hint)
	return b

func _close_difficulty() -> void:
	if diff_panel != null:
		diff_panel.visible = false
		diff_backdrop.visible = false

func _on_difficulty_picked(lv: int) -> void:
	GameState.difficulty = lv
	GameState.start_new_game()
	_close_difficulty()
	if diff_pending:
		diff_pending = false
		get_tree().change_scene_to_file("res://scenes/game.tscn")
	else:
		_play_prologue()

# === 이어하기 화면 (시안: 단말기 프레임 + 제목 바 + 슬롯 카드 + 칩 버튼) ===
const COL_CONT_ACCENT := Color(0.24, 0.78, 0.72)
const COL_CONT_TEXT := Color(0.84, 0.89, 0.87)
const COL_CONT_DIM := Color(0.45, 0.55, 0.52)
const COL_CONT_YELLOW := Color(0.91, 0.77, 0.28)

func _cont_chip_button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(130, 44)
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_override("font", menu_font)
	button.add_theme_font_size_override("font_size", 16)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.07, 0.14, 0.13, 0.9)
	normal.border_color = Color(COL_CONT_ACCENT, 0.55)
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(6)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(COL_CONT_ACCENT, 0.28)
	hover.border_color = COL_CONT_ACCENT
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = COL_CONT_ACCENT
	pressed.border_color = COL_CONT_ACCENT
	var disabled := normal.duplicate() as StyleBoxFlat
	disabled.bg_color = Color(0.08, 0.09, 0.09, 0.6)
	disabled.border_color = Color(0.4, 0.45, 0.42, 0.4)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("disabled", disabled)
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	button.add_theme_color_override("font_color", Color(0.85, 0.95, 0.92))
	button.add_theme_color_override("font_hover_color", Color(1, 1, 1))
	button.add_theme_color_override("font_pressed_color", Color(0.03, 0.10, 0.09))
	button.add_theme_color_override("font_disabled_color", Color(0.5, 0.55, 0.52))
	return button

func _cont_badge(text: String, color: Color) -> PanelContainer:
	var badge := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color(color, 0.12)
	st.border_color = color
	st.set_border_width_all(1)
	st.set_corner_radius_all(4)
	st.content_margin_left = 10
	st.content_margin_right = 10
	st.content_margin_top = 3
	st.content_margin_bottom = 3
	badge.add_theme_stylebox_override("panel", st)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", settings_small_font)
	label.add_theme_font_size_override("font_size", 13)
	label.add_theme_color_override("font_color", color)
	badge.add_child(label)
	return badge

func _open_continue() -> void:
	if cont_panel == null:
		cont_backdrop = ColorRect.new()
		cont_backdrop.color = Color(0.012, 0.02, 0.016, 0.82)
		cont_backdrop.position = Vector2.ZERO
		cont_backdrop.size = Vector2(1600, 900)
		cont_backdrop.z_index = 46
		cont_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
		add_child(cont_backdrop)

		cont_panel = PanelContainer.new()
		cont_panel.position = Vector2(310, 60)
		cont_panel.size = Vector2(980, 780)
		cont_panel.z_index = 47
		var panel_st := StyleBoxTexture.new()
		panel_st.texture = load("res://assets/ui/panel.png")
		panel_st.texture_margin_left = 36
		panel_st.texture_margin_right = 36
		panel_st.texture_margin_top = 36
		panel_st.texture_margin_bottom = 36
		panel_st.content_margin_left = 28
		panel_st.content_margin_right = 28
		panel_st.content_margin_top = 22
		panel_st.content_margin_bottom = 22
		cont_panel.add_theme_stylebox_override("panel", panel_st)
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 12)
		cont_panel.add_child(vb)

		# 제목 바
		var bar := PanelContainer.new()
		var bar_st := StyleBoxFlat.new()
		bar_st.bg_color = Color(0.05, 0.16, 0.15, 0.95)
		bar_st.border_color = COL_CONT_ACCENT
		bar_st.border_width_bottom = 2
		bar_st.content_margin_left = 12
		bar_st.content_margin_right = 8
		bar_st.content_margin_top = 6
		bar_st.content_margin_bottom = 6
		bar.add_theme_stylebox_override("panel", bar_st)
		vb.add_child(bar)
		var bar_col := VBoxContainer.new()
		bar_col.add_theme_constant_override("separation", 6)
		bar.add_child(bar_col)
		var top := HBoxContainer.new()
		top.add_theme_constant_override("separation", 10)
		bar_col.add_child(top)
		var led := Label.new()
		led.text = "●"
		led.add_theme_font_override("font", settings_small_font)
		led.add_theme_font_size_override("font_size", 13)
		led.add_theme_color_override("font_color", COL_CONT_ACCENT)
		led.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		top.add_child(led)
		var head := Label.new()
		head.text = "이어하기"
		head.add_theme_font_override("font", menu_font)
		head.add_theme_font_size_override("font_size", 30)
		head.add_theme_color_override("font_color", COL_CONT_TEXT)
		head.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		top.add_child(head)
		var sub_en := Label.new()
		sub_en.text = "CONTINUE"
		sub_en.add_theme_font_override("font", settings_small_font)
		sub_en.add_theme_font_size_override("font_size", 14)
		sub_en.add_theme_color_override("font_color", COL_CONT_ACCENT)
		sub_en.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		sub_en.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top.add_child(sub_en)
		var close_btn := _cont_chip_button("X 닫기")
		close_btn.custom_minimum_size = Vector2(100, 40)
		close_btn.pressed.connect(_close_continue)
		top.add_child(close_btn)
		var stripe := HBoxContainer.new()
		stripe.add_theme_constant_override("separation", 0)
		stripe.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar_col.add_child(stripe)
		for i in range(36):
			var seg := ColorRect.new()
			seg.color = Color(0.85, 0.68, 0.18, 0.85) if i % 2 == 0 else Color(0.08, 0.09, 0.08, 0.9)
			seg.custom_minimum_size = Vector2(0, 5)
			seg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			seg.mouse_filter = Control.MOUSE_FILTER_IGNORE
			stripe.add_child(seg)

		var note := Label.new()
		note.text = "슬롯 1은 매일 시작 시 자동으로 덮어씌워지는 자동 저장입니다."
		note.add_theme_font_override("font", settings_small_font)
		note.add_theme_font_size_override("font_size", 15)
		note.add_theme_color_override("font_color", COL_CONT_DIM)
		vb.add_child(note)

		var scroll := ScrollContainer.new()
		scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		vb.add_child(scroll)
		cont_list = VBoxContainer.new()
		cont_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cont_list.add_theme_constant_override("separation", 10)
		scroll.add_child(cont_list)

		var foot := Label.new()
		foot.text = "ESC : 돌아가기"
		foot.add_theme_font_override("font", settings_small_font)
		foot.add_theme_font_size_override("font_size", 14)
		foot.add_theme_color_override("font_color", COL_CONT_DIM)
		vb.add_child(foot)
		add_child(cont_panel)
	_refresh_continue()
	cont_backdrop.visible = true
	cont_panel.visible = true

func _refresh_continue() -> void:
	for child in cont_list.get_children():
		child.queue_free()
	for n in range(1, GameState.SAVE_SLOTS + 1):
		var data: Dictionary = GameState.slot_info(n)
		var empty: bool = data.is_empty()
		var wrap := PanelContainer.new()
		var st := StyleBoxFlat.new()
		st.bg_color = Color(0.24, 0.78, 0.72, 0.07) if n % 2 == 1 else Color(1, 1, 1, 0.02)
		st.border_color = Color(0.24, 0.78, 0.72, 0.18)
		st.border_width_bottom = 1
		st.content_margin_left = 0
		st.content_margin_right = 14
		st.content_margin_top = 10
		st.content_margin_bottom = 10
		wrap.add_theme_stylebox_override("panel", st)
		cont_list.add_child(wrap)
		var outer := HBoxContainer.new()
		outer.add_theme_constant_override("separation", 14)
		wrap.add_child(outer)
		var bar := ColorRect.new()
		bar.color = Color(0.4, 0.45, 0.42, 0.4) if empty else COL_CONT_ACCENT
		bar.custom_minimum_size = Vector2(4, 0)
		outer.add_child(bar)
		var slot_label := Label.new()
		slot_label.text = "슬롯 %d" % n
		slot_label.custom_minimum_size = Vector2(110, 0)
		slot_label.add_theme_font_override("font", menu_font)
		slot_label.add_theme_font_size_override("font_size", 22)
		slot_label.add_theme_color_override("font_color", COL_CONT_DIM if empty else COL_CONT_TEXT)
		slot_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		outer.add_child(slot_label)
		if n == 1:
			outer.add_child(_cont_badge("자동 저장", COL_CONT_YELLOW))
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		info.add_theme_constant_override("separation", 2)
		outer.add_child(info)
		if empty:
			var empty_label := Label.new()
			empty_label.text = "— 비어 있음 —"
			empty_label.add_theme_font_override("font", settings_small_font)
			empty_label.add_theme_font_size_override("font_size", 16)
			empty_label.add_theme_color_override("font_color", COL_CONT_DIM)
			info.add_child(empty_label)
		else:
			var dname: String = GameState.DIFFICULTIES[int(data.get("difficulty", 1))].dname
			var when: String = str(data.get("saved_at", "")).substr(5, 11).replace("T", " ")
			var main_label := Label.new()
			main_label.text = "%d일차 · %s · %s" % [int(data.get("day", 0)), dname, when]
			main_label.add_theme_font_override("font", settings_small_font)
			main_label.add_theme_font_size_override("font_size", 18)
			main_label.add_theme_color_override("font_color", COL_CONT_TEXT)
			info.add_child(main_label)
			var sub_label := Label.new()
			sub_label.text = "생존자 %d명 · 격리 %d명 · 치료제 %.1f%% · 식량 %d" % [
				(data.get("accepted", []) as Array).size(),
				(data.get("quarantined", []) as Array).size(),
				float(data.get("cure_progress", 0.0)),
				int(data.get("food", 0)),
			]
			sub_label.add_theme_font_override("font", settings_small_font)
			sub_label.add_theme_font_size_override("font_size", 14)
			sub_label.add_theme_color_override("font_color", COL_CONT_DIM)
			info.add_child(sub_label)
		var load_btn := _cont_chip_button("이어하기 ▶")
		load_btn.disabled = empty
		load_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if not empty:
			load_btn.pressed.connect(_on_continue_slot.bind(n))
		outer.add_child(load_btn)

func _on_continue_slot(n: int) -> void:
	if GameState.load_slot(n):
		_close_continue()
		_on_start_pressed()

func _close_continue() -> void:
	if cont_panel != null:
		cont_panel.visible = false
		cont_backdrop.visible = false

func _activate(index: int) -> void:
	match index:
		0:
			diff_pending = true
			_on_start_pressed()
		1:
			_open_continue()
		2:
			_open_settings()
		3:
			if OS.has_feature("web"):
				_show_status("웹 빌드에서는 종료할 수 없습니다")
			else:
				get_tree().quit()

func _key_pressed(event: InputEvent, codes: Array) -> bool:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return false
	return codes.has(key.keycode) or codes.has(key.physical_keycode)

func _is_nav_up(event: InputEvent) -> bool:
	return event.is_action_pressed("ui_up") or _key_pressed(event, [KEY_UP, KEY_W])

func _is_nav_down(event: InputEvent) -> bool:
	return event.is_action_pressed("ui_down") or _key_pressed(event, [KEY_DOWN, KEY_S])

func _is_accept(event: InputEvent) -> bool:
	return event.is_action_pressed("ui_accept") or _key_pressed(event, [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE])

func _unhandled_input(event: InputEvent) -> void:
	if cont_panel != null and cont_panel.visible:
		if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
			_close_continue()
			get_viewport().set_input_as_handled()
		return
	if diff_panel != null and diff_panel.visible:
		if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
			_close_difficulty()
			if diff_pending:
				diff_pending = false
				get_tree().reload_current_scene()
			get_viewport().set_input_as_handled()
		return
	if settings_panel != null and settings_panel.visible:
		if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
			_on_settings_closed()
			get_viewport().set_input_as_handled()
		return
	if not _menu_input_allowed():
		return
	if _is_nav_up(event):
		_set_selected((selected_index - 1 + MENU_ITEMS.size()) % MENU_ITEMS.size())
		get_viewport().set_input_as_handled()
	elif _is_nav_down(event):
		_set_selected((selected_index + 1) % MENU_ITEMS.size())
		get_viewport().set_input_as_handled()
	elif _is_accept(event):
		_activate(selected_index)
		get_viewport().set_input_as_handled()

func _on_start_pressed() -> void:
	if playing_door or glitch_timer >= 0.0:
		return
	glitch_timer = 0.0
	glitch_rect.visible = true
	(glitch_rect.material as ShaderMaterial).set_shader_parameter("seed", rng.randf() * 100.0)

func _exit_tree() -> void:
	if is_instance_valid(rain_player):
		rain_player.stop()
	if is_instance_valid(door_player):
		door_player.stop()


# ===== 프롤로그: 살아남은 자들의 문 =====
var prologue_layer: Control = null
var prologue_idx := 0
const PROLOGUE_SLIDES := [
	{"img": "res://assets/base/base-bg-empty.png", "title": "벙커의 일상", "lines": ["시스템 알림: 외부 출입문 접근 감지.", "방문자: 계십니까...? 안에 사람 있습니까?", "방문자: 제발 문 좀 열어주세요!"]},
	{"img": "res://assets/ui/checkpoint-bg.png", "title": "첫 번째 방문자", "lines": ["정상인: 거기서 멈추세요. 가까이 오지 마십시오.", "방문자: 제발 부탁입니다. 저 혼자입니다. 며칠 동안 제대로 먹지도 못했습니다.", "정상인: 마지막으로 다른 사람과 함께 있었던 건 언제죠?", "방문자: 사흘 전입니다. 함께 이동하던 사람들이 있었는데... 헤어졌습니다.", "정상인: 몸 상태는 어떻습니까? 열이나 기침은요?", "방문자: 아무 이상 없습니다. 정말입니다. (작게 기침한다)", "방문자: 죄송합니다. 밖에서 먼지를 많이 마셔서 그렇습니다."]},
	{"img": "res://assets/ui/checkpoint-bg.png", "title": "생존자 심사", "lines": ["검사 결과 — 체온 정상 · 혈압 이상 없음 · 산소포화도 정상", "외관: 피로와 탈수 징후, 뚜렷한 감염 징후 없음", "다만 기침과 불분명한 접촉 이력 때문에 완전히 안심할 수는 없다."], "choices": ["정식 수용", "격리 후 관찰", "수용 거부"], "results": ["방문자: 정말... 받아주시는 겁니까? 감사합니다.", "방문자: 격리요? 저는 정말 괜찮다니까요.\n정상인: 확인이 끝날 때까지 기다려 주십시오.", "방문자: ...알겠습니다. 다른 곳을 찾아보겠습니다."]},
	{"img": "res://assets/base/base-bg-empty.png", "title": "관리자의 책임", "lines": ["정상인: ...오늘도 쉽지 않겠군.", "(전등이 깜빡인다. 낯선 두통이 밀려온다.)"]},
	{"img": "res://assets/prologue/memory.png", "title": "기억의 파편", "lines": ["여성의 목소리: 정상인 씨!", "정상인: ...방금 그건?", "정상인: 대체... 누구였지?"]},
]

func _play_prologue() -> void:
	prologue_idx = 0
	prologue_layer = Control.new()
	prologue_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	prologue_layer.z_index = 200
	add_child(prologue_layer)
	_show_prologue_slide()

func _prologue_fade(mid: Callable) -> void:
	var fade := ColorRect.new()
	fade.color = Color(0, 0, 0, 0)
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.z_index = 100
	prologue_layer.add_child(fade)
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 1.0, 0.35)
	tw.tween_callback(mid)
	tw.tween_property(fade, "color:a", 0.0, 0.4)
	tw.tween_callback(fade.queue_free)

func _show_prologue_slide() -> void:
	for child in prologue_layer.get_children():
		child.queue_free()
	if prologue_idx >= PROLOGUE_SLIDES.size():
		prologue_layer.queue_free()
		prologue_layer = null
		_on_start_pressed()
		return
	var slide: Dictionary = PROLOGUE_SLIDES[prologue_idx]
	var bg2 := TextureRect.new()
	bg2.texture = load(slide["img"])
	bg2.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg2.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg2.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg2.pivot_offset = Vector2(800, 450)
	bg2.scale = Vector2(1.06, 1.06)
	prologue_layer.add_child(bg2)
	create_tween().tween_property(bg2, "scale", Vector2(1.14, 1.14), 14.0).set_trans(Tween.TRANS_SINE)
	# 레터박스
	for bar_y in [0.0, 830.0]:
		var lb := ColorRect.new()
		lb.color = Color.BLACK
		lb.position = Vector2(0, bar_y)
		lb.size = Vector2(1600, 70)
		lb.z_index = 50
		prologue_layer.add_child(lb)
	# 전등 깜빡임
	var flick := ColorRect.new()
	flick.color = Color(0, 0, 0, 0)
	flick.set_anchors_preset(Control.PRESET_FULL_RECT)
	flick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prologue_layer.add_child(flick)
	var ftw := create_tween().set_loops()
	ftw.tween_property(flick, "color:a", 0.12, 0.08)
	ftw.tween_property(flick, "color:a", 0.0, 0.6)
	ftw.tween_interval(2.4)
	# 방문자 초상화
	if prologue_idx == 1 or prologue_idx == 2:
		var portrait := TextureRect.new()
		portrait.texture = load("res://assets/portraits/portrait-male-5-sweat.png")
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		portrait.position = Vector2(600, 90)
		portrait.size = Vector2(400, 520)
		portrait.modulate.a = 0.0
		prologue_layer.add_child(portrait)
		create_tween().tween_property(portrait, "modulate:a", 1.0, 0.8)
	# 기억의 파편: 흔들림 + 붉은 섬광
	if prologue_idx == 4:
		var red := ColorRect.new()
		red.color = Color(0.7, 0.05, 0.05, 0.0)
		red.set_anchors_preset(Control.PRESET_FULL_RECT)
		red.mouse_filter = Control.MOUSE_FILTER_IGNORE
		prologue_layer.add_child(red)
		var rtw := create_tween().set_loops()
		rtw.tween_property(red, "color:a", 0.22, 0.15)
		rtw.tween_property(red, "color:a", 0.0, 0.5)
		rtw.tween_interval(1.2)
		var stw := create_tween().set_loops()
		stw.tween_property(bg2, "position", Vector2(6, 3), 0.05)
		stw.tween_property(bg2, "position", Vector2(-6, -3), 0.05)
		stw.tween_property(bg2, "position", Vector2.ZERO, 0.05)
		stw.tween_interval(1.6)
	var bar := PanelContainer.new()
	bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bar.offset_left = 20
	bar.offset_right = -20
	bar.offset_top = -220
	bar.offset_bottom = -16
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.03, 0.08, 0.09, 0.92)
	st.border_color = Color(0.24, 0.78, 0.72)
	st.set_border_width_all(2)
	st.set_corner_radius_all(10)
	st.content_margin_left = 36
	st.content_margin_right = 36
	st.content_margin_top = 24
	st.content_margin_bottom = 24
	bar.add_theme_stylebox_override("panel", st)
	prologue_layer.add_child(bar)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	bar.add_child(vb)
	var title := Label.new()
	title.text = slide["title"]
	title.add_theme_font_override("font", menu_font)
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", Color(0.63, 0.96, 0.92))
	vb.add_child(title)
	var line_idx := [0]
	var body := Label.new()
	body.text = slide["lines"][0]
	body.visible_characters = 0
	create_tween().tween_property(body, "visible_characters", slide["lines"][0].length(), slide["lines"][0].length() * 0.035)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_font_override("font", settings_small_font)
	body.add_theme_font_size_override("font_size", 26)
	body.add_theme_color_override("font_color", Color(0.92, 0.97, 0.95))
	vb.add_child(body)
	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 12)
	vb.add_child(btn_row)
	var next_btn := _cont_chip_button("다음 ▶")
	next_btn.custom_minimum_size = Vector2(160, 48)
	next_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_row.add_child(next_btn)
	next_btn.pressed.connect(func():
		line_idx[0] += 1
		if body.visible_characters < body.text.length():
			body.visible_characters = body.text.length()
			line_idx[0] -= 1
		elif line_idx[0] < slide["lines"].size():
			body.text = slide["lines"][line_idx[0]]
			body.visible_characters = 0
			create_tween().tween_property(body, "visible_characters", body.text.length(), body.text.length() * 0.035)
		elif slide.has("choices") and not body.has_meta("chosen"):
			next_btn.visible = false
			for i in slide["choices"].size():
				var cb := _cont_chip_button(slide["choices"][i])
				cb.custom_minimum_size = Vector2(200, 48)
				cb.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
				var ci: int = i
				cb.pressed.connect(func():
					body.set_meta("chosen", true)
					body.text = slide["results"][ci]
					body.visible_characters = 0
					create_tween().tween_property(body, "visible_characters", body.text.length(), body.text.length() * 0.035)
					for c in btn_row.get_children():
						if c != next_btn:
							c.queue_free()
					next_btn.visible = true)
				btn_row.add_child(cb)
		else:
			prologue_idx += 1
			_prologue_fade(_show_prologue_slide))
	var skip := _cont_chip_button("프롤로그 건너뛰기")
	skip.position = Vector2(1300, 24)
	skip.custom_minimum_size = Vector2(240, 48)
	skip.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	skip.pressed.connect(func():
		prologue_layer.queue_free()
		prologue_layer = null
		_on_start_pressed())
	prologue_layer.add_child(skip)
