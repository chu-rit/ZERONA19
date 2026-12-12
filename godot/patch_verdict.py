# -*- coding: utf-8 -*-
import io
p = r"C:\Work\ZERONA19\godot\scripts\game.gd"
s = io.open(p, encoding="utf-8").read()

# 1) 변수 선언 정리
s = s.replace("var verdict_panel: PanelContainer\nvar verdict_label: Label\n", "")
s = s.replace("var next_button: Button\n", "")

# 2) 판정 오버레이 생성 블록 제거
start = s.index("\t# 판정 오버레이")
end = s.index("\t_load_visitor()")
s = s[:start] + s[end:]

# 3) _on_decision: 채팅 로그로 기록
old = '''func _on_decision(choice: String) -> void:
	if GameState.decision_made:
		return
	GameState.decision_made = true
	var result: Dictionary = GameState.judge(choice)
	verdict_label.text = result.message
	verdict_panel.visible = true
	accept_button.disabled = true
	expel_button.disabled = true'''
assert old in s
new = '''func _on_decision(choice: String) -> void:
	if GameState.decision_made:
		return
	GameState.decision_made = true
	var result: Dictionary = GameState.judge(choice)
	var decision_text := "수용" if choice == "accept" else "퇴출"
	_add_system_log("— " + decision_text + " 결정 —", Color(0.95, 0.85, 0.4))
	_add_system_log(result.message, Color(0.8, 0.95, 0.8))
	accept_button.disabled = true
	expel_button.disabled = true
	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chat_log.add_child(btn_row)
	var next_btn := _make_button("다음 생존자", font_bold, 15)
	next_btn.custom_minimum_size = Vector2(220, 44)
	next_btn.pressed.connect(_on_next_visitor)
	btn_row.add_child(next_btn)
	await get_tree().process_frame
	chat_scroll.scroll_vertical = chat_scroll.get_v_scroll_bar().max_value

func _add_system_log(text: String, color: Color) -> void:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	chat_log.add_child(row)
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.09, 0.08)
	style.border_color = Color(0.5, 0.55, 0.35)
	style.set_border_width_all(1)
	style.set_corner_radius_all(0)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 5
	style.content_margin_bottom = 5
	panel.add_theme_stylebox_override("panel", style)
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", font_large)
	label.add_theme_font_size_override("font_size", 17)
	label.add_theme_color_override("font_color", color)
	panel.add_child(label)
	row.add_child(panel)
	await get_tree().process_frame
	chat_scroll.scroll_vertical = chat_scroll.get_v_scroll_bar().max_value'''
s = s.replace(old, new, 1)

# 4) _on_next_visitor에서 판정 패널 참조 제거
s = s.replace("\tverdict_panel.visible = false\n", "")
io.open(p, "w", encoding="utf-8", newline="\n").write(s)
print("verdict to chatlog")
