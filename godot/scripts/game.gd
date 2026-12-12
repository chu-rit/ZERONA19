extends Control

var font_regular: FontFile
var font_bold: FontFile
var font_large: FontFile

var portrait: TextureRect
var osd_right: Label
var disease_info: Label
var item_slots: Array[TextureButton] = []
var item_detail: Label
var selected_item := -1
var chat_log: VBoxContainer
var chat_scroll: ScrollContainer
var input: LineEdit
var send_button: Button
var accept_button: Button
var expel_button: Button
var next_button: Button
var verdict_panel: PanelContainer
var verdict_label: Label
var thinking_label: Label
var llm_button: Button
var back_button: Button
var llm_running := false
var llm_probe: HTTPRequest

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	font_regular = load("res://assets/fonts/Galmuri11.ttf")
	font_bold = load("res://assets/fonts/Galmuri11-Bold.ttf")
	font_large = load("res://assets/fonts/Galmuri14.ttf")

	# 배경: 검문소
	var bg := TextureRect.new()
	bg.texture = load("res://assets/ui/checkpoint-bg.png")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(bg)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.25)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)

	# 상단 우측 유틸 버튼 (절대 위치)
	var util_row := HBoxContainer.new()
	util_row.add_theme_constant_override("separation", 6)
	util_row.position = Vector2(1330, 12)
	util_row.custom_minimum_size = Vector2(258, 36)
	add_child(util_row)
	llm_button = _make_button("서버", font_bold, 13)
	llm_button.custom_minimum_size = Vector2(120, 36)
	llm_button.pressed.connect(_on_llm_toggle)
	if not OS.has_feature("web"):
		util_row.add_child(llm_button)
	back_button = _make_button("돌아가기", font_bold, 13)
	back_button.custom_minimum_size = Vector2(110, 36)
	back_button.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/title.tscn"))
	util_row.add_child(back_button)

	# 왼쪽 모니터: 질병 정보 (배경 모니터 화면 안)
	var dis_title := Label.new()
	dis_title.text = "- 공개 질병 정보 -"
	dis_title.position = Vector2(172, 338)
	dis_title.size = Vector2(226, 20)
	dis_title.add_theme_font_override("font", font_bold)
	dis_title.add_theme_font_size_override("font_size", 14)
	dis_title.add_theme_color_override("font_color", Color(0.95, 0.8, 0.45))
	add_child(dis_title)
	disease_info = Label.new()
	disease_info.position = Vector2(172, 362)
	disease_info.size = Vector2(226, 115)
	disease_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	disease_info.add_theme_font_override("font", font_regular)
	disease_info.add_theme_font_size_override("font_size", 13)
	disease_info.add_theme_color_override("font_color", Color(0.55, 0.95, 0.6))
	add_child(disease_info)

	# 오른쪽 모니터: 소지품 (배경 모니터 화면 안)
	var items_title := Label.new()
	items_title.text = "- 소지품 -"
	items_title.position = Vector2(1234, 345)
	items_title.size = Vector2(197, 20)
	items_title.add_theme_font_override("font", font_bold)
	items_title.add_theme_font_size_override("font_size", 14)
	items_title.add_theme_color_override("font_color", Color(0.6, 0.85, 0.95))
	add_child(items_title)
	# 소지품 아이콘 슬롯 3개 + 선택 상세
	for i in range(3):
		var slot := TextureButton.new()
		slot.position = Vector2(1234 + i * 64, 366)
		slot.custom_minimum_size = Vector2(56, 56)
		slot.ignore_texture_size = true
		slot.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		slot.visible = false
		var idx := i
		slot.pressed.connect(func(): _on_item_selected(idx))
		add_child(slot)
		item_slots.append(slot)
	item_detail = Label.new()
	item_detail.position = Vector2(1234, 426)
	item_detail.size = Vector2(197, 56)
	item_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	item_detail.add_theme_font_override("font", font_regular)
	item_detail.add_theme_font_size_override("font_size", 11)
	item_detail.add_theme_color_override("font_color", Color(0.55, 0.95, 0.6))
	add_child(item_detail)

	# 중앙 모니터: 캠 피드 + OSD (bg 모니터 화면 안에 배치)
	# img(484,239)-(857,494) -> game(576,277)-(1020,581)
	portrait = TextureRect.new()
	portrait.position = Vector2(586, 285)
	portrait.size = Vector2(240, 276)
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	var scanline := ShaderMaterial.new()
	scanline.shader = _make_scanline_shader()
	portrait.material = scanline
	add_child(portrait)

	osd_right = Label.new()
	osd_right.position = Vector2(836, 295)
	osd_right.size = Vector2(182, 260)
	osd_right.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	osd_right.add_theme_font_override("font", font_regular)
	osd_right.add_theme_font_size_override("font_size", 14)
	osd_right.add_theme_color_override("font_color", Color(0.55, 0.95, 0.6))
	add_child(osd_right)


	# 중앙 하단: 대화 + 입력 + 판정
	var bottom := _make_panel()
	bottom.position = Vector2(380, 600)
	bottom.size = Vector2(840, 288)
	add_child(bottom)
	var bottom_box := VBoxContainer.new()
	bottom_box.add_theme_constant_override("separation", 6)
	bottom.add_child(bottom_box)

	chat_scroll = ScrollContainer.new()
	chat_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	chat_scroll.follow_focus = true
	chat_scroll.custom_minimum_size = Vector2(800, 0)
	bottom_box.add_child(chat_scroll)
	chat_log = VBoxContainer.new()
	chat_log.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chat_log.add_theme_constant_override("separation", 6)
	chat_scroll.add_child(chat_log)

	thinking_label = Label.new()
	thinking_label.text = ""
	thinking_label.add_theme_font_override("font", font_regular)
	thinking_label.add_theme_font_size_override("font_size", 14)
	thinking_label.add_theme_color_override("font_color", Color(0.5, 0.6, 0.5))
	bottom_box.add_child(thinking_label)

	var input_row := HBoxContainer.new()
	input_row.add_theme_constant_override("separation", 6)
	bottom_box.add_child(input_row)
	input = LineEdit.new()
	input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	input.placeholder_text = "생존자에게 질문..."
	input.add_theme_font_override("font", font_large)
	input.add_theme_font_size_override("font_size", 20)
	input.text_submitted.connect(_on_send)
	input_row.add_child(input)
	send_button = _make_button("전송", font_bold, 17)
	send_button.pressed.connect(func(): _on_send(input.text))
	input_row.add_child(send_button)
	accept_button = _make_button("수용", font_bold, 17)
	accept_button.custom_minimum_size = Vector2(110, 44)
	accept_button.add_theme_color_override("font_color", Color(0.55, 0.95, 0.6))
	accept_button.pressed.connect(func(): _on_decision("accept"))
	input_row.add_child(accept_button)
	expel_button = _make_button("퇴출", font_bold, 17)
	expel_button.custom_minimum_size = Vector2(110, 44)
	expel_button.add_theme_color_override("font_color", Color(0.95, 0.55, 0.5))
	expel_button.pressed.connect(func(): _on_decision("expel"))
	input_row.add_child(expel_button)


	# 판정 오버레이
	verdict_panel = PanelContainer.new()
	verdict_panel.position = Vector2(550, 380)
	verdict_panel.custom_minimum_size = Vector2(500, 140)
	verdict_panel.visible = false
	var verdict_box := VBoxContainer.new()
	verdict_box.add_theme_constant_override("separation", 10)
	verdict_panel.add_child(verdict_box)
	verdict_label = Label.new()
	verdict_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	verdict_label.add_theme_font_override("font", font_large)
	verdict_label.add_theme_font_size_override("font_size", 20)
	verdict_label.add_theme_color_override("font_color", Color(0.9, 0.93, 0.9))
	verdict_box.add_child(verdict_label)
	next_button = _make_button("다음 생존자", font_bold, 15)
	next_button.pressed.connect(_on_next_visitor)
	verdict_box.add_child(next_button)
	add_child(verdict_panel)

	_load_visitor()
	_show_opening()
	llm_probe = HTTPRequest.new()
	add_child(llm_probe)
	llm_probe.request_completed.connect(_on_llm_probe_done)
	_check_llm_status()
	var timer := Timer.new()
	timer.wait_time = 5.0
	timer.autostart = true
	timer.timeout.connect(_check_llm_status)
	add_child(timer)

func _make_panel() -> PanelContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.07, 0.08, 0.85)
	style.border_color = Color(0.35, 0.42, 0.38)
	style.set_border_width_all(2)
	style.set_corner_radius_all(0)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	panel.add_theme_stylebox_override("panel", style)
	return panel

func _make_scanline_shader() -> Shader:
	var shader := Shader.new()
	shader.code = """
shader_type canvas_item;
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float scan = 0.78 + 0.22 * step(0.5, fract(UV.y * 130.0));
	c.rgb *= scan;
	c.rgb = mix(c.rgb, c.rgb * vec3(0.9, 1.08, 0.95), 0.5);
	COLOR = c;
}
"""
	return shader

func _pixel_style(bg: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(2)
	style.set_corner_radius_all(0)
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	return style

func _make_button(text: String, font: Font, font_size: int) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0, 48)
	button.add_theme_font_override("font", font)
	button.add_theme_font_size_override("font_size", font_size)
	button.add_theme_stylebox_override("normal", _pixel_style(Color(0.1, 0.13, 0.12), Color(0.4, 0.5, 0.42)))
	button.add_theme_stylebox_override("hover", _pixel_style(Color(0.14, 0.19, 0.16), Color(0.55, 0.7, 0.58)))
	button.add_theme_stylebox_override("pressed", _pixel_style(Color(0.07, 0.09, 0.08), Color(0.55, 0.7, 0.58)))
	button.add_theme_stylebox_override("disabled", _pixel_style(Color(0.07, 0.08, 0.08), Color(0.25, 0.3, 0.26)))
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	return button

func _refresh_items(items: Array) -> void:
	selected_item = -1
	item_detail.text = ""
	for i in range(3):
		var slot := item_slots[i]
		if i < items.size():
			var info: Dictionary = GameState.ITEM_INFO.get(items[i], {})
			if info.has("icon") and ResourceLoader.exists(info.icon):
				slot.texture_normal = load(info.icon)
				slot.visible = true
				slot.modulate = Color(0.6, 0.6, 0.6)
			else:
				slot.visible = false
		else:
			slot.visible = false

func _on_item_selected(idx: int) -> void:
	var items: Array = GameState.visitor.get("items", [])
	if idx >= items.size():
		return
	selected_item = idx
	for i in range(3):
		item_slots[i].modulate = Color(1, 1, 1) if i == idx else Color(0.6, 0.6, 0.6)
	var iname: String = items[idx]
	var info: Dictionary = GameState.ITEM_INFO.get(iname, {})
	item_detail.text = "[" + iname + "] " + info.get("desc", "")

func _load_visitor() -> void:
	var v: Dictionary = GameState.public_visitor()
	portrait.texture = load(v.portrait)
	osd_right.text = "이름  %s\n나이  %d세\n직업  %s\n\n인상\n%s\n\n외견\n%s" % [v.name, v.age, v.jobClaim, v.impression, v.visibleSigns]
	var d: Dictionary = GameState.public_disease()
	disease_info.text = "%s\n전염: %s\n잠복기: %s\n증상: %s\n%s" % [d.name, d.transmission, d.incubationDays, d.mainSymptoms, d.testLimit]
	var items: Array = GameState.visitor.get("items", [])
	_refresh_items(items)

func _show_opening() -> void:
	var opening: String = GameState.opening_for(GameState.visitor)
	GameState.messages.append({ "role": "user", "content": "(플레이어는 아무 말 없이 생존자를 바라본다.)" })
	GameState.messages.append({ "role": "assistant", "content": opening })
	_add_bubble(opening, false)

func _add_bubble(text: String, is_player: bool) -> void:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.alignment = BoxContainer.ALIGNMENT_END if is_player else BoxContainer.ALIGNMENT_BEGIN
	chat_log.add_child(row)
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_FILL
	panel.custom_minimum_size = Vector2(0, 0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.16, 0.13) if is_player else Color(0.13, 0.14, 0.12)
	style.border_color = Color(0.35, 0.45, 0.38)
	style.set_border_width_all(2)
	style.set_corner_radius_all(0)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	panel.add_theme_stylebox_override("panel", style)
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(480, 0)
	label.add_theme_font_override("font", font_large)
	label.add_theme_font_size_override("font_size", 18)
	label.add_theme_color_override("font_color", Color(0.88, 0.95, 0.88) if is_player else Color(0.85, 0.87, 0.82))
	panel.add_child(label)
	row.add_child(panel)
	await get_tree().process_frame
	chat_scroll.scroll_vertical = chat_scroll.get_v_scroll_bar().max_value

func _on_send(text: String) -> void:
	text = text.strip_edges()
	if text == "" or GameState.llm_busy or GameState.decision_made:
		return
	input.text = ""
	_add_bubble(text, true)
	_set_thinking(true)
	GameState.ask_llm(text, func(answer):
		_set_thinking(false)
		if answer != "":
			_add_bubble(answer, false)
	)

func _set_thinking(on: bool) -> void:
	thinking_label.text = "생존자가 대답하는 중..." if on else ""
	input.editable = not on
	send_button.disabled = on

func _on_decision(choice: String) -> void:
	if GameState.decision_made:
		return
	GameState.decision_made = true
	var result: Dictionary = GameState.judge(choice)
	verdict_label.text = result.message
	verdict_panel.visible = true
	accept_button.disabled = true
	expel_button.disabled = true

func _on_next_visitor() -> void:
	GameState.start_new_visitor()
	verdict_panel.visible = false
	accept_button.disabled = false
	expel_button.disabled = false
	for child in chat_log.get_children():
		child.queue_free()
	_load_visitor()
	_show_opening()

func _check_llm_status() -> void:
	llm_probe.request("http://127.0.0.1:8085/v1/models")

func _on_llm_probe_done(result: int, code: int, headers: PackedStringArray, body: PackedByteArray) -> void:
	llm_running = code == 200
	llm_button.text = "서버 끄기" if llm_running else "서버 켜기"

func _on_llm_toggle() -> void:
	if llm_running:
		_stop_llm()
	else:
		OS.create_process(GameState.LLM_EXE, ["-m", GameState.LLM_MODEL_PATH, "--port", GameState.LLM_PORT, "-ngl", "99", "--ctx-size", "4096"])
		llm_button.text = "시작 중..."
	get_tree().create_timer(2.0).timeout.connect(_check_llm_status)

func _stop_llm() -> void:
	var output: Array = []
	OS.execute("netstat", ["-ano"], output, true)
	if output.size() > 0:
		for line in str(output[0]).split("\n"):
			var parts := line.strip_edges().split(" ", false)
			if parts.size() >= 5 and ":8085" in parts[1] and "LISTENING" in line:
				var pid := parts[parts.size() - 1]
				OS.execute("taskkill", ["/PID", pid, "/F"], [], true)
				break

var _shot_elapsed := 0.0
var _autochat_sent := false

func _process(delta: float) -> void:
	if "--autochat" in OS.get_cmdline_args() and not _autochat_sent and _shot_elapsed > 1.0:
		_autochat_sent = true
		_on_send("어디서 오셨나요?")
	if "--shot" in OS.get_cmdline_args():
		_shot_elapsed += delta
		var wait := 14.0 if "--autochat" in OS.get_cmdline_args() else 3.0
		if _shot_elapsed > wait:
			var img := get_viewport().get_texture().get_image()
			img.save_png("C:/Work/ZERONA19/shot-game.png")
			get_tree().quit()
