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
const FRAME_SIZE: Vector2 = Vector2(276.0, 109.0)
const COLOR_SELECTED: Color = Color(0.95, 0.92, 0.80)
const COLOR_UNSELECTED: Color = Color(0.76, 0.80, 0.76, 0.90)

var bg: TextureRect
var logo: TextureRect
var menu_root: Control
var selector_frame: TextureRect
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

	# 이동형 메뉴: 바깥 프레임은 선택 항목을 따라 슬라이드하고, 행 버튼은 투명하게 얹는다.
	menu_root = Control.new()
	menu_root.position = Vector2((1600.0 - MENU_WIDTH) / 2.0, MENU_TOP)
	menu_root.size = Vector2(MENU_WIDTH, MENU_ROW_HEIGHT * float(MENU_ITEMS.size()))
	menu_root.mouse_filter = Control.MOUSE_FILTER_PASS
	menu_root.modulate.a = 0.0
	add_child(menu_root)

	selector_frame = TextureRect.new()
	selector_frame.texture = load("res://assets/ui/menu-frame.png")
	selector_frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	selector_frame.stretch_mode = TextureRect.STRETCH_SCALE
	selector_frame.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	selector_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	selector_frame.size = FRAME_SIZE
	selector_frame.position = Vector2(0.0, _frame_y(selected_index))
	menu_root.add_child(selector_frame)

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
	menu_root.move_child(selector_frame, menu_root.get_child_count() - 1)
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
var _settings_tested := false

func _screenshot_check(delta: float) -> void:
	if "--shot" not in OS.get_cmdline_args() or "--autostart" in OS.get_cmdline_args():
		return
	if "--testsettings" in OS.get_cmdline_args() and _shot_elapsed > 5.5 and not _settings_tested:
		_settings_tested = true
		_open_settings()
	if _shot_elapsed > 6.5:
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
		var step := int(door_timer / DOOR_STEP_TIME) + 1
		if step != door_index and step <= DOOR_FRAMES:
			door_index = step
			bg.texture = door_frames[step - 1]
		if door_timer > DOOR_TO_GAME_DELAY:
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

func _px_style(bg: Color, border: Color) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = bg
	st.border_color = border
	st.set_border_width_all(2)
	st.set_corner_radius_all(0)
	return st

func _open_settings() -> void:
	if settings_panel != null:
		settings_panel.visible = true
		return
	settings_panel = PanelContainer.new()
	settings_panel.position = Vector2(360, 120)
	settings_panel.size = Vector2(880, 654)
	settings_panel.z_index = 40
	var pst := StyleBoxTexture.new()
	pst.texture = load("res://assets/ui/settings-panel.png")
	pst.content_margin_left = 128
	pst.content_margin_right = 128
	pst.content_margin_top = 92
	pst.content_margin_bottom = 126
	settings_panel.add_theme_stylebox_override("panel", pst)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 26)
	settings_panel.add_child(vb)

	var title_lbl := Label.new()
	title_lbl.text = "- 설 정 -"
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_font_override("font", menu_font)
	title_lbl.add_theme_font_size_override("font_size", 26)
	title_lbl.add_theme_color_override("font_color", Color(0.55, 0.95, 0.6))
	vb.add_child(title_lbl)

	vb.add_child(_make_level_row("배경음", GameState.bgm_volume, _on_bgm_changed))
	vb.add_child(_make_level_row("효과음", GameState.sfx_volume, _on_sfx_changed))

	var fs_row := HBoxContainer.new()
	fs_row.add_theme_constant_override("separation", 16)
	var fs_lbl := Label.new()
	fs_lbl.text = "전체화면"
	fs_lbl.custom_minimum_size = Vector2(130, 0)
	fs_lbl.add_theme_font_override("font", menu_font)
	fs_lbl.add_theme_font_size_override("font_size", 20)
	fs_lbl.add_theme_color_override("font_color", Color(0.7, 0.9, 0.72))
	fs_row.add_child(fs_lbl)
	fs_btn = Button.new()
	fs_btn.custom_minimum_size = Vector2(140, 40)
	fs_btn.add_theme_font_override("font", menu_font)
	fs_btn.add_theme_font_size_override("font_size", 18)
	fs_btn.pressed.connect(_on_fs_pressed)
	_style_osd_button(fs_btn)
	fs_row.add_child(fs_btn)
	var lang_row := HBoxContainer.new()
	lang_row.add_theme_constant_override("separation", 16)
	var lang_lbl := Label.new()
	lang_lbl.text = "언어"
	lang_lbl.custom_minimum_size = Vector2(130, 0)
	lang_lbl.add_theme_font_override("font", menu_font)
	lang_lbl.add_theme_font_size_override("font_size", 20)
	lang_lbl.add_theme_color_override("font_color", Color(0.7, 0.9, 0.72))
	lang_row.add_child(lang_lbl)
	var lang_btn := Button.new()
	lang_btn.text = "[ 한국어 ]"
	lang_btn.custom_minimum_size = Vector2(140, 40)
	lang_btn.add_theme_font_override("font", menu_font)
	lang_btn.add_theme_font_size_override("font_size", 18)
	lang_btn.disabled = true
	lang_btn.add_theme_color_override("font_disabled_color", Color(0.6, 0.95, 0.65))
	_style_osd_button(lang_btn)
	lang_row.add_child(lang_btn)
	var lang_note := Label.new()
	lang_note.text = "(추가 예정)"
	lang_note.add_theme_font_override("font", menu_font)
	lang_note.add_theme_font_size_override("font_size", 14)
	lang_note.add_theme_color_override("font_color", Color(0.45, 0.6, 0.48))
	lang_row.add_child(lang_note)
	vb.add_child(fs_row)
	vb.add_child(lang_row)
	_refresh_fs_btn()

	var close_btn := Button.new()
	close_btn.text = "닫 기"
	close_btn.custom_minimum_size = Vector2(0, 46)
	close_btn.add_theme_font_override("font", menu_font)
	close_btn.add_theme_font_size_override("font_size", 20)
	close_btn.pressed.connect(_on_settings_closed)
	_style_osd_button(close_btn)
	vb.add_child(close_btn)

	add_child(settings_panel)

var fs_btn: Button

func _style_osd_button(b: Button) -> void:
	b.add_theme_stylebox_override("normal", _px_style(Color(0.08, 0.14, 0.1), Color(0.35, 0.6, 0.4)))
	b.add_theme_stylebox_override("hover", _px_style(Color(0.12, 0.2, 0.14), Color(0.5, 0.85, 0.55)))
	b.add_theme_stylebox_override("pressed", _px_style(Color(0.05, 0.09, 0.07), Color(0.5, 0.85, 0.55)))
	b.add_theme_stylebox_override("disabled", _px_style(Color(0.07, 0.11, 0.09), Color(0.3, 0.45, 0.33)))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_color_override("font_color", Color(0.6, 0.95, 0.65))
	b.add_theme_color_override("font_hover_color", Color(0.75, 1.0, 0.78))

func _refresh_fs_btn() -> void:
	fs_btn.text = "[ 켜짐 ]" if GameState.fullscreen else "[ 꺼짐 ]"

func _on_fs_pressed() -> void:
	GameState.fullscreen = not GameState.fullscreen
	_apply_fullscreen()
	_refresh_fs_btn()

const LEVEL_STEPS := 10

func _make_level_row(label_text: String, initial: float, on_change: Callable) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var lbl := Label.new()
	lbl.text = label_text
	lbl.custom_minimum_size = Vector2(130, 0)
	lbl.add_theme_font_override("font", menu_font)
	lbl.add_theme_font_size_override("font_size", 20)
	lbl.add_theme_color_override("font_color", Color(0.7, 0.9, 0.72))
	row.add_child(lbl)
	var segs: Array[Button] = []
	for i in range(LEVEL_STEPS):
		var seg := Button.new()
		seg.custom_minimum_size = Vector2(34, 34)
		seg.focus_mode = Control.FOCUS_NONE
		var step := i + 1
		seg.pressed.connect(func(): on_change.call(float(step) / float(LEVEL_STEPS)); _refresh_level_row(segs, float(step) / float(LEVEL_STEPS)))
		row.add_child(seg)
		segs.append(seg)
	_refresh_level_row(segs, initial)
	row.set_meta("segs", segs)
	return row

func _refresh_level_row(segs: Array, value: float) -> void:
	var lit := int(round(value * LEVEL_STEPS))
	for i in range(segs.size()):
		var seg: Button = segs[i]
		var on: bool = i < lit
		seg.add_theme_stylebox_override("normal", _px_style(
			Color(0.35, 0.9, 0.45) if on else Color(0.06, 0.1, 0.08),
			Color(0.4, 0.65, 0.45) if on else Color(0.2, 0.32, 0.25)))
		seg.add_theme_stylebox_override("hover", seg.get_theme_stylebox("normal"))
		seg.add_theme_stylebox_override("pressed", seg.get_theme_stylebox("normal"))
		seg.add_theme_stylebox_override("focus", StyleBoxEmpty.new())

func _on_bgm_changed(v: float) -> void:
	GameState.bgm_volume = v
	rain_player.volume_db = _bgm_db()

func _on_sfx_changed(v: float) -> void:
	GameState.sfx_volume = v

func _on_settings_closed() -> void:
	GameState.save_settings()
	settings_panel.visible = false

func _apply_fullscreen() -> void:
	if GameState.fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)

func _row_y(index: int) -> float:
	return float(index) * MENU_ROW_HEIGHT

func _frame_y(index: int) -> float:
	return _row_y(index) + (MENU_ROW_HEIGHT - FRAME_SIZE.y) / 2.0

func _menu_input_allowed() -> bool:
	return menu_root != null and menu_root.visible and not playing_door and glitch_timer < 0.0 and (settings_panel == null or not settings_panel.visible)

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
	if selector_frame == null:
		return
	var target_y: float = _frame_y(index)
	if selector_tween != null and selector_tween.is_valid():
		selector_tween.kill()
	if not animate:
		selector_frame.position.y = target_y
		return
	selector_tween = create_tween()
	selector_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	selector_tween.tween_property(selector_frame, "position:y", target_y, 0.14)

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

func _activate(index: int) -> void:
	match index:
		0:
			_on_start_pressed()
		1:
			_show_status("저장된 게임이 없습니다")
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
