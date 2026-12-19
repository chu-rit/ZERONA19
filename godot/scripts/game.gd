extends Control

const UI_BG: Color = Color(0.051, 0.07, 0.078)      # #0d1214
const UI_BORDER: Color = Color(0.349, 0.42, 0.38)    # #596b61

# ── UI 팔레트: 게임 전체의 색은 여기서만 정의한다 ──
const C_TEXT: Color = Color(0.55, 0.95, 0.6)       # 인광 녹색 본문
const C_TEXT_BRIGHT: Color = Color(0.7, 1.0, 0.75)  # 강조 인광
const C_TEXT_SOFT: Color = Color(0.8, 0.9, 0.8)     # 덜 강한 본문
const C_DIM: Color = Color(0.5, 0.55, 0.5)          # 보조/안내 (배경 대비 5.4:1)
const C_RED: Color = Color(0.95, 0.5, 0.45)         # 경고·위험
const C_RED_SOFT: Color = Color(0.95, 0.55, 0.5)    # 경고 연한 변형
const C_YELLOW: Color = Color(0.95, 0.85, 0.55)     # 시스템·주의
const C_AMBER: Color = Color(0.95, 0.75, 0.45)      # 힌트·강조
const C_CYAN: Color = Color(0.5, 0.9, 0.95)         # 정보
const C_CYAN_SOFT: Color = Color(0.55, 0.85, 0.95)  # 정보 연한 변형
const C_BLUE: Color = Color(0.6, 0.85, 0.95)        # 링크성 정보
const C_BORDER: Color = Color(0.5, 0.7, 0.55)       # 판넬 테두리

# ── 폰트 크기 스케일 ──
const FONT_XS := 12     # 모니터 보조 정보
const FONT_SM := 13     # 리스트·보조
const FONT_MD := 14     # 본문
const FONT_LG := 15     # 버튼·UI 레이블
const FONT_NOTIF := 17  # 알림 카드
const FONT_TITLE := 22  # 팝업·창 제목
const FONT_INPUT := 20  # 채팅 입력
const FONT_BIG := 34    # 대제목
const FONT_CUTSCENE := 46  # 하루 넘김 연출

# ── 레이어 규약: 배경 < 기지UI < 팝업 < 드롭다운 < 연출. 피킹은 z-index가 아니라 트리 순서를 따르므로
#    전체화면 배경 노드는 반드시 mouse_filter = IGNORE ──
const Z_BASE := 5        # 기지 뷰 컨테이너
const Z_BASE_UI := 10    # 기지 위 버튼류
const Z_FLOAT := 15      # 떠 있는 조작 버튼
const Z_HINT := 20       # 일시 힌트 팝업
const Z_POPUP := 50      # 일반 팝업창
const Z_POPUP_TOP := 60  # 최상단 팝업 (세이브 등)
const Z_DROPDOWN_BACK := 69  # 알림 드롭다운 백드롭
const Z_DROPDOWN := 70   # 알림 드롭다운
const Z_OVERLAY := 100   # 페이드·전체화면 오버레이
const Z_CUTSCENE := 120  # 하루 넘김 연출

# ── 터치/드래그 스크롤 ──
# 모바일·PWA에서는 손가락 이벤트가 먼저 행 배경(PanelContainer)이나 그 안의 버튼에 닿아
# ScrollContainer까지 오지 않는다. 그래서 손가락이 보이는 스크롤 영역 안에서 시작하면
# 이 컨트롤러가 직접 스크롤을 굴린다. DEADZONE 안쪽의 짧은 탭은 그대로 버튼·바깥 클릭에 넘긴다.
const TOUCH_SCROLL_DEADZONE := 8.0        # 이만큼 세로로 움직이기 전까지는 탭으로 본다
const TOUCH_SCROLL_BAR_MIN_WIDTH := 14.0  # 모바일에서 보이고 잡히는 스크롤바 두께

# ── 날짜 넘김 연출(컷신) 팔레트 ──
const DAY_TYPE_COLOR: Color = Color(1.00, 1.00, 1.00)     # 타자 문자 (흰색)
const DAY_DAWN_TEXT: Color = Color(1.00, 1.00, 1.00)      # 상단 날짜 강조 (흰색)
const DAY_CURSOR_CH := "_"

# 날짜 넘김 연출 타이밍 — 암전 0.45 + 커서 깜빡 0.96 + 타자 1.5 + 정지 0.94 + 걷힘 0.75 = 약 4.6초
const DAY_FADE_IN := 0.45      # 검은 화면으로 덮이는 시간 (1일차는 이미 검정)
const DAY_BLINK_ON := 0.17     # 커서 깜빡임 — 켜진 시간
const DAY_BLINK_OFF := 0.15    # 커서 깜빡임 — 꺼진 시간
const DAY_PRE_BLINKS := 3      # 타이핑 전 커서 깜빡 횟수
const DAY_HOLD_BLINKS := 2     # 문구 완성 뒤 커서 깜빡 횟수
const DAY_HOLD_TAIL := 2.30    # 그 뒤 읽을 시간 — 밝아지기까지 여유를 둠
const DAY_FADE_OUT := 0.75     # 검은 화면이 걷히는 시간
const DAY_TYPE_TOTAL := 1.5    # 문구 전체가 찍히는 시간 (글자 수로 간격을 나눔)
const DAY_TYPE_MIN := 0.075    # 한 글자 최소 간격
const DAY_TYPE_MAX := 0.17     # 한 글자 최대 간격

# 타자 효과음 — BigSoundBank #2842 "Typewriter, Key" (CC0, Joseph SARDIN)
const DAY_SFX_PATH := "res://assets/audio/type-key.mp3"
const DAY_SFX_GAIN := 0.5      # sfx_volume에 곱하는 기본 음량
const DAY_SFX_OFFSET := 0.17   # 원본 앞 0.17초 무음은 건너뛰고 타건음부터 재생

var font_regular: FontFile
var font_bold: FontFile
var font_large: FontFile

var portrait: TextureRect
var osd_right: Label
var measure_results: Array = []
var disease_info: Label
var item_slots: Array[TextureButton] = []
var item_detail: Label
var selected_item := -1
var item_popup: PanelContainer
var item_popup_icon: TextureRect
var item_popup_title: Label
var item_popup_desc: Label
var chat_log: VBoxContainer
var chat_scroll: ScrollContainer
var input: LineEdit
var accept_button: Button
var expel_button: Button
var quarantine_button: Button
var room_popup: PanelContainer
var thinking_label: Label
var llm_button: Button
var back_button: Button
var day_label: Label
var bunker_popups := {}
var bunker_lists := {}
var bunker_summaries := {}
var bunker_cons := {}
var cons_label: Label
var notif_button: Button
var notif_badge: Label
var bg_rect: TextureRect
var base_bg_rect: TextureRect
var rain_on := false        # --testrain 강제 훅
var raining_now := false    # 실제 비 표현 적용 상태
var base_rain_frames: Array = []
var base_raino_frames: Array = []
var base_rain_over: TextureRect
var rain_player: AudioStreamPlayer
var base_rain_index := 0
var base_rain_t := 0.0
var notif_popup: PanelContainer = null
var notif_list: VBoxContainer = null
var notifications: Array = []
var notif_unread := 0
var endday_button: Button
var save_popup: PanelContainer
var help_popup: PanelContainer
var map_popup: PanelContainer
var ck_closed: Control
var dis_title: Label
var items_title: Label
var save_list: VBoxContainer
var tool_buttons: Array[Button] = []
var res_labels := {}
var deadline_label: Label
var cure_bar: ProgressBar
var llm_running := false
var base_view: Control
var base_dorm: TextureRect
var base_quar: TextureRect
var base_train: TextureRect
var base_gate: TextureRect
var base_dorm_tarp: TextureRect
var base_quar_tarp: TextureRect
var base_train_tarp: TextureRect
var base_dorm_tag: Label
var base_quar_tag: Label
var base_train_tag: Label
var llm_probe: HTTPRequest

var bgm_player: AudioStreamPlayer

# 터치 스크롤 상태 — 등록된 스크롤과 그 주인(팝업, null이면 기지의 채팅)
var touch_scrolls: Array = []
var _ts_pointer := -1            # 손가락 index (마우스는 -2), -1 = 없음
var _ts_mouse_guard := false      # 끌기가 끝난 뒤 따라오는 에뮬레이션 마우스 이벤트를 삼킬지
var _ts_scroll: ScrollContainer = null
var _ts_start := Vector2.ZERO
var _ts_last := Vector2.ZERO
var _ts_dragging := false

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	bgm_player = AudioStreamPlayer.new()
	bgm_player.stream = load("res://assets/audio/game-bgm.mp3")
	bgm_player.volume_db = linear_to_db(GameState.bgm_volume * 0.5) if GameState.bgm_volume > 0.0 else -80.0
	add_child(bgm_player)
	bgm_player.finished.connect(func(): bgm_player.play())
	bgm_player.play()
	# 새 게임으로 1일차에 들어왔는지 — 그럴 때만 입장 연출을 한 번 돌린다
	var first_day_entry: bool = GameState.consume_fresh_start()
	font_regular = load("res://assets/fonts/Galmuri11.ttf")
	font_bold = load("res://assets/fonts/Galmuri11-Bold.ttf")
	font_large = load("res://assets/fonts/Galmuri14.ttf")

	# 배경: 검문소
	bg_rect = TextureRect.new()
	bg_rect.texture = load("res://assets/ui/checkpoint-bg.png")
	bg_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg_rect)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.25)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)

	# 헤더바: 시안 2안 심플 플랫으로 새로 구성
	var header := PanelContainer.new()
	header.set_anchors_preset(Control.PRESET_TOP_WIDE)
	header.offset_left = 12
	header.offset_right = -12
	header.offset_top = 10
	header.custom_minimum_size = Vector2(0, 78)
	header.z_index = Z_FLOAT
	header.name = "header"
	var header_st := StyleBoxTexture.new()
	header_st.texture = load("res://assets/ui/panel.png")
	header_st.texture_margin_left = 36
	header_st.texture_margin_right = 36
	header_st.texture_margin_top = 36
	header_st.texture_margin_bottom = 36
	header_st.content_margin_left = 30
	header_st.content_margin_right = 26
	header_st.content_margin_top = 14
	header_st.content_margin_bottom = 14
	header.add_theme_stylebox_override("panel", header_st)
	add_child(header)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	header.add_child(hb)

	# 일차 그룹: 달력 아이콘 + 일차/생존자 + 시계 + D-day
	var cal_icon := TextureRect.new()
	cal_icon.texture = load("res://assets/icons/header-calendar.png")
	cal_icon.custom_minimum_size = Vector2(30, 30)
	cal_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cal_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	cal_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(cal_icon)
	day_label = Label.new()
	day_label.add_theme_font_override("font", font_large)
	day_label.add_theme_font_size_override("font_size", 20)
	day_label.add_theme_color_override("font_color", Color(0.9, 0.95, 0.92))
	day_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(day_label)
	var clock_icon := TextureRect.new()
	clock_icon.texture = load("res://assets/icons/header-clock.png")
	clock_icon.custom_minimum_size = Vector2(26, 26)
	clock_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	clock_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	clock_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(clock_icon)
	deadline_label = Label.new()
	deadline_label.add_theme_font_override("font", font_bold)
	deadline_label.add_theme_font_size_override("font_size", 19)
	deadline_label.add_theme_color_override("font_color", C_AMBER)
	deadline_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(deadline_label)

	var hsep1 := VSeparator.new()
	hsep1.add_theme_stylebox_override("separator", _header_sep_style())
	hb.add_child(hsep1)

	# 자원 칩 배지: 이름 위, 아이콘+숫자 아래
	var res_tips := {
		"res-food": "식량 — 관리자 포함 1인당 하루 1 소비. 부족하면 배고픔(일 못함), 이틀 연속 못 먹으면 아사합니다",
		"res-ingredient": "식재료 — 요리사 1명이 하루 1개를 소비해 식량 4 생산. 농부 1명이 하루 2 생산",
		"res-medsupply": "의료물품 — 진단 도구 1회 사용 시 1 소모. 간호사 1명이 하루 3 생산",
	}
	var res_names := {"res-food": "식량", "res-ingredient": "식재료", "res-medsupply": "의료물품"}
	for key in ["res-food", "res-ingredient", "res-medsupply"]:
		var chip := PanelContainer.new()
		var chip_st := StyleBoxFlat.new()
		chip_st.bg_color = Color(1, 1, 1, 0.04)
		chip_st.border_color = Color(0.24, 0.78, 0.72, 0.4)
		chip_st.set_border_width_all(1)
		chip_st.set_corner_radius_all(8)
		chip_st.content_margin_left = 11
		chip_st.content_margin_right = 11
		chip_st.content_margin_top = 6
		chip_st.content_margin_bottom = 6
		chip.add_theme_stylebox_override("panel", chip_st)
		chip.tooltip_text = res_tips[key]
		chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		hb.add_child(chip)
		var chip_col := VBoxContainer.new()
		chip_col.add_theme_constant_override("separation", 1)
		chip.add_child(chip_col)
		var val_row := HBoxContainer.new()
		val_row.add_theme_constant_override("separation", 7)
		chip_col.add_child(val_row)
		var icon := TextureRect.new()
		icon.texture = load("res://assets/icons/%s.png" % key)
		icon.tooltip_text = res_tips[key]
		icon.custom_minimum_size = Vector2(24, 24)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		val_row.add_child(icon)
		var val := Label.new()
		val.tooltip_text = res_tips[key]
		val.add_theme_font_override("font", font_bold)
		val.add_theme_font_size_override("font_size", 21)
		val.add_theme_color_override("font_color", Color(0.92, 0.97, 0.94))
		val_row.add_child(val)
		res_labels[key] = val

	var hsep2 := VSeparator.new()
	hsep2.add_theme_stylebox_override("separator", _header_sep_style())
	hb.add_child(hsep2)

	# 치료제 모듈: 플라스크 + 이름 위, 게이지 아래, 퍼센트 오른쪽
	var cure_icon := TextureRect.new()
	cure_icon.tooltip_text = "치료제 개발 — 의사 1명 +%.1f%%/일, 간호사 1명 +%.1f%%/일. 기한 안에 100%%를 채우는 것이 목표" % [GameState.doctor_rate(), GameState.nurse_rate()]
	cure_icon.texture = load("res://assets/icons/res-cure.png")
	cure_icon.custom_minimum_size = Vector2(28, 28)
	cure_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cure_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	cure_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(cure_icon)
	var cure_col := VBoxContainer.new()
	cure_col.add_theme_constant_override("separation", 4)
	cure_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(cure_col)
	cure_bar = ProgressBar.new()
	cure_bar.tooltip_text = cure_icon.tooltip_text
	cure_bar.custom_minimum_size = Vector2(135, 14)
	cure_bar.max_value = 100.0
	cure_bar.show_percentage = false
	var bar_bg := StyleBoxFlat.new()
	bar_bg.bg_color = Color(0.04, 0.08, 0.09)
	bar_bg.border_color = Color(0.24, 0.78, 0.72, 0.5)
	bar_bg.set_border_width_all(1)
	bar_bg.set_corner_radius_all(4)
	cure_bar.add_theme_stylebox_override("background", bar_bg)
	var bar_fill := StyleBoxFlat.new()
	bar_fill.bg_color = Color(0.24, 0.85, 0.78)
	bar_fill.set_corner_radius_all(4)
	cure_bar.add_theme_stylebox_override("fill", bar_fill)
	cure_col.add_child(cure_bar)
	res_labels["res-cure"] = Label.new()
	res_labels["res-cure"].add_theme_font_override("font", font_bold)
	res_labels["res-cure"].add_theme_font_size_override("font_size", 17)
	res_labels["res-cure"].add_theme_color_override("font_color", C_CYAN_SOFT)
	res_labels["res-cure"].size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(res_labels["res-cure"])

	# 공사 진행 (활성시만 표시)
	cons_label = Label.new()
	cons_label.add_theme_font_override("font", font_regular)
	cons_label.add_theme_font_size_override("font_size", FONT_SM)
	cons_label.add_theme_color_override("font_color", C_CYAN)
	cons_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(cons_label)

	# 우측 버튼 그룹: 아이콘 칩 버튼
	var hpad := Control.new()
	hpad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(hpad)
	var help_button := _make_chip_button("HELP")
	help_button.icon = load("res://assets/icons/header-help.png")
	help_button.expand_icon = true
	help_button.add_theme_constant_override("icon_max_width", 24)
	help_button.custom_minimum_size = Vector2(92, 52)
	help_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	help_button.pressed.connect(_on_help_toggle)
	hb.add_child(help_button)
	notif_button = _make_chip_button("알림")
	notif_button.icon = load("res://assets/icons/header-bell.png")
	notif_button.expand_icon = true
	notif_button.add_theme_constant_override("icon_max_width", 24)
	notif_button.custom_minimum_size = Vector2(92, 52)
	notif_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	notif_button.pressed.connect(_on_notif_toggle)
	hb.add_child(notif_button)
	# 새 알림 배지: 빨간 원형 숫자 배지 (시안 스타일)
	notif_badge = Label.new()
	notif_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notif_badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	notif_badge.add_theme_font_override("font", font_bold)
	notif_badge.add_theme_font_size_override("font_size", 13)
	notif_badge.add_theme_color_override("font_color", Color.WHITE)
	var badge_st := StyleBoxFlat.new()
	badge_st.bg_color = Color(0.85, 0.18, 0.18)
	badge_st.set_corner_radius_all(11)
	badge_st.border_color = Color(0.1, 0.05, 0.05)
	badge_st.set_border_width_all(1)
	notif_badge.add_theme_stylebox_override("normal", badge_st)
	notif_badge.custom_minimum_size = Vector2(22, 22)
	notif_badge.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	notif_badge.offset_left = -16
	notif_badge.offset_right = 6
	notif_badge.offset_top = -8
	notif_badge.offset_bottom = 14
	notif_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	notif_badge.visible = false
	notif_button.add_child(notif_badge)
	llm_button = _make_chip_button("서버")
	llm_button.custom_minimum_size = Vector2(92, 52)
	llm_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	llm_button.pressed.connect(_on_llm_toggle)
	hb.add_child(llm_button)
	var save_button := _make_chip_button("세이브")
	save_button.icon = load("res://assets/icons/header-save.png")
	save_button.expand_icon = true
	save_button.add_theme_constant_override("icon_max_width", 24)
	save_button.custom_minimum_size = Vector2(92, 52)
	save_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	save_button.pressed.connect(_on_save_menu)
	hb.add_child(save_button)
	back_button = _make_chip_button("돌아가기")
	back_button.icon = load("res://assets/icons/exit.png")
	back_button.expand_icon = true
	back_button.add_theme_constant_override("icon_max_width", 24)
	back_button.custom_minimum_size = Vector2(104, 52)
	back_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	back_button.pressed.connect(func():
		if base_view != null and base_view.visible:
			get_tree().change_scene_to_file("res://scenes/title.tscn")
		else:
			_set_base_view(true)
	)
	hb.add_child(back_button)

	# 우측 아래: 일정 마치기 — 일거리 전부 처리 시에만 활성화
	endday_button = _make_button("일정 마치고 탐사", font_bold, 16)
	endday_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	endday_button.offset_left = -240
	endday_button.offset_right = -20
	endday_button.offset_top = -76
	endday_button.offset_bottom = -16
	endday_button.z_index = Z_FLOAT
	endday_button.name = "endday_button"
	endday_button.pressed.connect(_on_endday_pressed)
	add_child(endday_button)

	# 왼쪽 모니터 화면: img(114,250)-(282,378) -> game(135.7,290.5)-(335.7,442.9)
	dis_title = Label.new()
	dis_title.text = "- 제로나19 정보 -"
	dis_title.position = Vector2(145.7, 300.5)
	dis_title.size = Vector2(180, 16)
	dis_title.add_theme_font_override("font", font_bold)
	dis_title.add_theme_font_size_override("font_size", FONT_SM)
	dis_title.add_theme_color_override("font_color", Color(0.95, 0.8, 0.45))
	add_child(dis_title)
	disease_info = Label.new()
	disease_info.position = Vector2(145.7, 318.5)
	disease_info.size = Vector2(180, 114)
	disease_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	disease_info.add_theme_font_override("font", font_regular)
	disease_info.add_theme_font_size_override("font_size", FONT_XS)
	disease_info.add_theme_color_override("font_color", C_TEXT)
	add_child(disease_info)

	# 오른쪽 모니터 화면: img(1077,250)-(1245,378) -> game(1282.1,290.5)-(1482.1,442.9)
	items_title = Label.new()
	items_title.text = "- 소지품 -"
	items_title.position = Vector2(1292.1, 300.5)
	items_title.size = Vector2(180, 16)
	items_title.add_theme_font_override("font", font_bold)
	items_title.add_theme_font_size_override("font_size", FONT_SM)
	items_title.add_theme_color_override("font_color", C_BLUE)
	add_child(items_title)
	# 소지품 아이콘 슬롯 3개 + 선택 상세
	for i in range(3):
		var slot := TextureButton.new()
		slot.position = Vector2(1296 + i * 58, 320)
		slot.custom_minimum_size = Vector2(52, 52)
		slot.ignore_texture_size = true
		slot.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		slot.visible = false
		var idx := i
		slot.pressed.connect(func(): _on_item_selected(idx))
		add_child(slot)
		item_slots.append(slot)
	item_detail = Label.new()
	item_detail.position = Vector2(1292, 378)
	item_detail.size = Vector2(184, 58)
	item_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	item_detail.add_theme_font_override("font", font_regular)
	item_detail.add_theme_font_size_override("font_size", FONT_XS)
	item_detail.add_theme_color_override("font_color", C_TEXT)
	add_child(item_detail)

	# 중앙 모니터 화면: img(409,119)-(922,492) -> game(486.9,134.5)-(1097.6,578.6)
	# 화면 안쪽 여백 14px: 캠 피드 46%, OSD 나머지
	portrait = TextureRect.new()
	portrait.position = Vector2(500.9, 148.5)
	portrait.size = Vector2(416, 416)
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	var scanline := ShaderMaterial.new()
	scanline.shader = _make_scanline_shader()
	portrait.material = scanline
	add_child(portrait)

	osd_right = Label.new()
	osd_right.position = Vector2(928, 148.5)
	osd_right.size = Vector2(155, 416)
	osd_right.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	osd_right.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	osd_right.add_theme_font_override("font", font_regular)
	osd_right.add_theme_font_size_override("font_size", FONT_SM)
	osd_right.add_theme_constant_override("line_spacing", 8)
	osd_right.add_theme_color_override("font_color", C_TEXT)
	add_child(osd_right)


	# 중앙 모니터 아래: 대화 + 입력 (모니터 베젤 아래, 화면 폭에 맞춤)
	var bottom := _make_panel()
	bottom.add_theme_stylebox_override("panel", _pixel_style(Color(0.08, 0.1, 0.1, 0.97), C_BORDER))
	bottom.position = Vector2(486.9, 560)
	bottom.size = Vector2(650.7, 326)
	add_child(bottom)
	var bottom_box := VBoxContainer.new()
	bottom_box.add_theme_constant_override("separation", 6)
	bottom.add_child(bottom_box)

	chat_scroll = ScrollContainer.new()
	chat_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	chat_scroll.follow_focus = true
	chat_scroll.custom_minimum_size = Vector2(0, 0)
	chat_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	bottom_box.add_child(chat_scroll)
	chat_log = VBoxContainer.new()
	chat_log.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chat_log.add_theme_constant_override("separation", -20)
	chat_scroll.add_child(chat_log)
	_register_touch_scroll(chat_scroll, null)

	thinking_label = Label.new()
	thinking_label.text = ""
	thinking_label.add_theme_font_override("font", font_regular)
	thinking_label.add_theme_font_size_override("font_size", FONT_MD)
	thinking_label.add_theme_color_override("font_color", Color(0.5, 0.6, 0.5))
	bottom_box.add_child(thinking_label)

	var input_row := HBoxContainer.new()
	input_row.add_theme_constant_override("separation", 6)
	bottom_box.add_child(input_row)
	input = LineEdit.new()
	input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	input.custom_minimum_size = Vector2(0, 48)
	input.placeholder_text = "생존자에게 질문..."
	input.add_theme_font_override("font", font_large)
	input.add_theme_font_size_override("font_size", FONT_INPUT)
	input.add_theme_stylebox_override("normal", _input_style(UI_BG, UI_BORDER))
	input.add_theme_stylebox_override("focus", _input_style(Color(0.07, 0.1, 0.09, 0.95), Color(0.55, 0.7, 0.58)))
	input.add_theme_stylebox_override("read_only", _input_style(Color(0.04, 0.05, 0.06, 0.9), Color(0.24, 0.28, 0.25)))
	input.add_theme_color_override("font_color", Color(0.88, 0.95, 0.88))
	input.add_theme_color_override("font_placeholder_color", Color(0.45, 0.52, 0.46))
	input.add_theme_color_override("caret_color", C_TEXT)
	input.text_submitted.connect(_on_send)
	input_row.add_child(input)
	accept_button = _make_button("수용", font_bold, 17)
	accept_button.position = Vector2(1160, 820)
	accept_button.custom_minimum_size = Vector2(130, 56)
	accept_button.add_theme_color_override("font_color", C_TEXT)
	accept_button.pressed.connect(func(): _on_decision("accept"))
	add_child(accept_button)
	quarantine_button = _make_button("격리", font_bold, 17)
	quarantine_button.position = Vector2(1304, 820)
	quarantine_button.custom_minimum_size = Vector2(130, 56)
	quarantine_button.add_theme_color_override("font_color", Color(0.95, 0.8, 0.45))
	quarantine_button.pressed.connect(_on_quarantine_pressed)
	add_child(quarantine_button)
	expel_button = _make_button("퇴출", font_bold, 17)
	expel_button.position = Vector2(1448, 820)
	expel_button.custom_minimum_size = Vector2(130, 56)
	expel_button.add_theme_color_override("font_color", C_RED_SOFT)
	expel_button.pressed.connect(func(): _on_decision("expel"))
	add_child(expel_button)

	# 진단 도구 (좌하단 콘솔 패널) — HELP 창과 같은 패널 텍스처
	var tools_panel := _make_panel(0.92)
	tools_panel.add_theme_stylebox_override("panel", _pixel_style(Color(0.08, 0.1, 0.1, 0.97), C_BORDER))
	tools_panel.position = Vector2(14, 754)
	tools_panel.custom_minimum_size = Vector2(452, 0)
	add_child(tools_panel)
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", 6)
	tools_panel.add_child(tv)
	var tools_title := Label.new()
	tools_title.text = "- 진단 도구 -   사용 시 의료물품 1 소모"
	tools_title.add_theme_font_override("font", font_bold)
	tools_title.add_theme_font_size_override("font_size", FONT_SM)
	tools_title.add_theme_color_override("font_color", C_BLUE)
	tv.add_child(tools_title)
	var tools_row := HBoxContainer.new()
	tools_row.add_theme_constant_override("separation", 8)
	tv.add_child(tools_row)
	var tool_defs := [["thermometer", "체온계", "tool-thermometer"], ["bp", "혈압계", "tool-bp"], ["spo2", "산소포화도", "tool-spo2"], ["magnifier", "돋보기", "tool-magnifier"]]
	for i in range(tool_defs.size()):
		var tb := _make_chip_button(tool_defs[i][1], C_BLUE)
		tb.custom_minimum_size = Vector2(0, 64)
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.icon = load("res://assets/icons/%s.png" % tool_defs[i][2])
		tb.expand_icon = true
		tb.add_theme_color_override("font_color", C_BLUE)
		var tid: String = tool_defs[i][0]
		tb.set_meta("tool", tid)
		var tool_tips := {
			"thermometer": "의료물품 1 소모 — 발열(고열) 여부를 측정합니다. 무증상 감염자는 정상으로 나옵니다",
			"bp": "의료물품 1 소모 — 탈수·구토로 인한 저혈압을 확인합니다. 긴장한 사람은 정상이어도 다소 높게 나올 수 있습니다",
			"spo2": "의료물품 1 소모 — 호흡곤란(저산소증) 여부를 확인합니다. 무증상 감염자는 정상으로 나옵니다",
			"magnifier": "의료물품 1 소모 — 기침·발진·충혈·식은땀·손떨림 등 겉으로 드러나는 증상을 관찰합니다",
		}
		tb.tooltip_text = tool_tips[tid]
		tb.pressed.connect(func(): _on_measure(tid))
		tools_row.add_child(tb)
		tool_buttons.append(tb)


	_load_visitor()
	_announce_day()
	_show_opening()
	# 이어하기/불러오기로 들어온 경우에도 그날 아침 사건 팝업을 다시 띄운다
	# (안 띄우면 pending_event가 남아 이후 사건이 영영 발생하지 않음)
	if not first_day_entry:
		_show_event_popup()
	_ensure_fade_rect()
	fade_rect.color = Color(0, 0, 0, 1)
	if first_day_entry:
		# 새 게임 1일차 — 검은 화면에서 바로 밤→터미널→새벽 연출로 들어간다
		_play_day_transition(true)
	else:
		var intro_t := create_tween()
		intro_t.tween_property(fade_rect, "color:a", 0.0, 0.8)
	llm_probe = HTTPRequest.new()
	add_child(llm_probe)
	llm_probe.request_completed.connect(_on_llm_probe_done)
	_check_llm_status()
	# 게임 시작은 기지 뷰에서 — 테스트 훅 사용 시에는 검문소 직행
	var skip_base := false
	for arg in OS.get_cmdline_args():
		if arg.begins_with("--test") or arg == "--autochat":
			if arg == "--testrain":
				rain_on = true
			elif arg != "--testbase" and arg != "--testhover" and arg != "--testnotif":
				skip_base = true
	if skip_base:
		_build_base_view()
		_refresh_base_view()
		base_view.visible = false
		endday_button.visible = false
	else:
		_set_base_view(true)
	# 1일차 연출이 도는 동안에는 오버레이가 기지 뷰·헤더보다 위에 있어야 입력이 막힌다
	if first_day_entry and day_overlay != null and is_instance_valid(day_overlay):
		move_child(day_overlay, get_child_count() - 1)
	var timer := Timer.new()
	timer.wait_time = 5.0
	timer.autostart = true
	timer.timeout.connect(_check_llm_status)
	add_child(timer)

func _zebra_row(list: VBoxContainer, status_color: Color = Color(0.24, 0.78, 0.72, 0.55)) -> HBoxContainer:
	# 행마다 교대 배경 + 왼쪽 상태 색상 바 (시안 1안 목록 행)
	var wrap := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.24, 0.78, 0.72, 0.07) if list.get_child_count() % 2 == 0 else Color(1, 1, 1, 0.02)
	st.border_color = Color(0.24, 0.78, 0.72, 0.18)
	st.border_width_bottom = 1
	st.content_margin_left = 0
	st.content_margin_right = 6
	st.content_margin_top = 3
	st.content_margin_bottom = 3
	wrap.add_theme_stylebox_override("panel", st)
	list.add_child(wrap)
	var outer := HBoxContainer.new()
	outer.add_theme_constant_override("separation", 8)
	wrap.add_child(outer)
	var bar := ColorRect.new()
	bar.color = status_color
	bar.custom_minimum_size = Vector2(4, 0)
	bar.mouse_filter = Control.MOUSE_FILTER_PASS
	outer.add_child(bar)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	outer.add_child(row)
	# 행 배경·행 자체는 손가락을 통과시킨다 — 막으면 ScrollContainer가 끌기를 못 받는다
	wrap.mouse_filter = Control.MOUSE_FILTER_PASS
	outer.mouse_filter = Control.MOUSE_FILTER_PASS
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	return row

func _register_touch_scroll(scroll: ScrollContainer, host: Control) -> void:
	# 팝업마다 스크롤 영역을 등록한다 — 엔진 기본 터치 끌기와 같은 문턱을 쓰고, 스크롤바를 두껍게
	if scroll == null:
		return
	for e in touch_scrolls:
		if e.scroll == scroll:
			e.host = host
			return
	touch_scrolls.append({"scroll": scroll, "host": host})
	scroll.scroll_deadzone = int(TOUCH_SCROLL_DEADZONE)
	scroll.get_v_scroll_bar().custom_minimum_size.x = TOUCH_SCROLL_BAR_MIN_WIDTH

func _touch_scroll_at(pos: Vector2) -> ScrollContainer:
	# 지금 화면에 떠 있는 스크롤 영역 중 이 지점을 덮는 것 — 가려진 아래쪽 것은 건드리지 않는다
	var host := _top_touch_scroll_host()
	for e in touch_scrolls:
		var s: ScrollContainer = e.scroll
		if s == null or not is_instance_valid(s) or e.host != host:
			continue
		if not s.is_visible_in_tree():
			continue
		if s.get_global_rect().has_point(pos):
			return s
	return null

func _top_touch_scroll_host() -> Control:
	# 열려 있는 팝업 중 가장 위에 그려지는 것 — 아무 팝업도 없으면 기지(채팅) 화면
	var best: Control = null
	var best_rank := -1
	for e in touch_scrolls:
		var h: Control = e.host
		if h == null or not is_instance_valid(h) or not h.is_visible_in_tree():
			continue
		var rank := _paint_rank(h)
		if rank > best_rank:
			best_rank = rank
			best = h
	return best

func _paint_rank(target: Control) -> int:
	# 트리 그리기 순서 — 자식은 부모 뒤, 형제는 뒤쪽이 위. 겹칠 때 위에 있는 쪽을 고르는 데 쓴다
	var counter := [0]
	var found := [-1]
	_rank_walk(self, target, counter, found)
	return found[0]

func _rank_walk(node: Node, target: Control, counter: Array, found: Array) -> void:
	for child in node.get_children():
		var c := child as Control
		if c != null:
			if not c.visible:
				continue
			counter[0] += 1
			if c == target:
				found[0] = counter[0]
		_rank_walk(child, target, counter, found)

func _input(event: InputEvent) -> void:
	_handle_touch_scroll(event)

func _handle_touch_scroll(event: InputEvent) -> void:
	if day_overlay != null and day_overlay.visible:
		_ts_reset()   # 날짜 연출 중에는 스크롤 제스처를 받지 않는다
		return
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.pressed:
			_ts_begin(t.index, t.position)
		elif t.index == _ts_pointer:
			_ts_end()
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if d.index == _ts_pointer:
			_ts_move(d.position)
	elif event is InputEventMouseButton:
		# emulate_mouse_from_touch가 켜진 환경과 데스크톱 드래그도 같은 규칙으로
		var mb := event as InputEventMouseButton
		if mb.button_index != MOUSE_BUTTON_LEFT:
			return
		if mb.pressed:
			_ts_mouse_guard = false   # 새 제스처 — 지난 끌기의 놓기 삼키기는 여기서 끝난다
			_ts_begin(-2, mb.position)
		elif _ts_mouse_guard:
			# 손가락 끌기가 남긴 에뮬레이션 마우스 놓기 — 버튼을 누른 것으로 처리되지 않게 삼킨다
			_ts_mouse_guard = false
			get_viewport().set_input_as_handled()
			if _ts_pointer == -2:
				_ts_reset()
		elif _ts_pointer == -2:
			_ts_end()
	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if _ts_mouse_guard:
			get_viewport().set_input_as_handled()
		elif _ts_pointer == -2 and (mm.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
			_ts_move(mm.position)

func _ts_begin(pointer: int, pos: Vector2) -> void:
	if _ts_pointer != -1 and _ts_pointer != pointer:
		return   # 이미 다른 포인터로 제스처 중 (터치 → 에뮬레이션 마우스 중복)
	_ts_mouse_guard = false
	_ts_pointer = pointer
	_ts_scroll = _touch_scroll_at(pos)
	_ts_start = pos
	_ts_last = pos
	_ts_dragging = false

func _ts_move(pos: Vector2) -> void:
	if _ts_scroll == null or not is_instance_valid(_ts_scroll) or not _ts_scroll.is_visible_in_tree():
		_ts_reset()
		return
	if not _ts_dragging:
		var total := pos - _ts_start
		# 세로로 충분히 끌었을 때만 스크롤 — 그 전에는 탭(버튼·바깥 클릭) 후보로 남긴다
		if absf(total.y) < TOUCH_SCROLL_DEADZONE or absf(total.y) <= absf(total.x):
			return
		_ts_dragging = true
		_ts_mouse_guard = _ts_pointer >= 0   # 터치면 바로 뒤에 따라오는 에뮬레이션 마우스도 막는다
		_ts_cancel_pressed_button()
	var dy := pos.y - _ts_last.y
	_ts_last = pos
	if dy != 0.0:
		_ts_scroll.scroll_vertical = int(round(float(_ts_scroll.scroll_vertical) - dy))
	# 드래그로 판정한 뒤에는 버튼·배경이 이 이벤트를 가져가지 못하게 한다
	get_viewport().set_input_as_handled()

func _ts_end() -> void:
	if _ts_dragging:
		# 스크롤을 끝낸 손가락이 행 안 버튼을 누른 것으로 처리되지 않게 놓기 이벤트를 삼킨다
		get_viewport().set_input_as_handled()
	_ts_reset()

func _ts_cancel_pressed_button() -> void:
	# 끌기를 시작한 순간 누르고 있던 버튼은 취소한다 — 손을 떼었을 때 눌린 것으로 처리되지 않게
	var hovered := get_viewport().gui_get_hovered_control()
	var node: Node = hovered
	while node != null:
		var b := node as BaseButton
		if b != null:
			b.notification(NOTIFICATION_MOUSE_EXIT)
			return
		node = node.get_parent()

func _ts_reset() -> void:
	_ts_pointer = -1
	_ts_scroll = null
	_ts_dragging = false

func _make_panel(alpha: float = 0.85) -> PanelContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(UI_BG.r, UI_BG.g, UI_BG.b, alpha)
	style.border_color = UI_BORDER
	style.set_border_width_all(2)
	style.set_corner_radius_all(0)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	panel.add_theme_stylebox_override("panel", style)
	return panel

func _on_help_toggle() -> void:
	if help_popup == null:
		_build_help_popup()
	help_popup.visible = not help_popup.visible
	if help_popup.visible:
		_refresh_help_projection()

var help_projection: Label = null

func _refresh_help_projection() -> void:
	if help_projection == null:
		return
	# 현재 인원이 하루를 지날 때의 자원 변동 예측 — 실제 처리 순서(start_next_day)와 동일 계산
	var farmers: int = GameState.farmer_count()
	var cooks: int = GameState.cook_count()
	var nurses: int = GameState.nurse_count()
	var doctors: int = GameState.doctor_count()
	var mouths: int = GameState.accepted.size() + GameState.quarantined.size() + 1  # +1 = 관리자(플레이어)
	var food_net: int = 4 * cooks - mouths
	var ing_net: int = 2 * farmers - cooks
	var cure_net: float = GameState.doctor_rate() * doctors + GameState.nurse_rate() * nurses
	var sgn := func(x: int) -> String: return ("+" if x >= 0 else "") + str(x)
	help_projection.text = "— 하루 변동 예측 (식구 %d명) —
식량 %s/일   식재료 %s/일   의료물품 +%d/일   치료제 +%.1f%%/일" % [
		mouths, sgn.call(food_net), sgn.call(ing_net), 3 * nurses, cure_net,
	]



# === 공용 레이어 박스: 제목 바 + 상태 배지 (시안 1안 단말기 스타일) ===
const C_ACCENT: Color = Color(0.24, 0.78, 0.72)
const C_TITLE_BG: Color = Color(0.05, 0.16, 0.15, 0.95)

func _title_bar(parent: VBoxContainer, title_text: String, on_close: Callable, accent: Color = C_ACCENT, stripe_on: bool = true, extra_buttons: Array = []) -> Label:
	var bar := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = C_TITLE_BG
	st.border_color = accent
	st.border_width_bottom = 2
	st.content_margin_left = 12
	st.content_margin_right = 8
	st.content_margin_top = 6
	st.content_margin_bottom = 6
	bar.add_theme_stylebox_override("panel", st)
	parent.add_child(bar)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	bar.add_child(col)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	col.add_child(top)
	var led := Label.new()
	led.text = "●"
	led.add_theme_font_override("font", font_regular)
	led.add_theme_font_size_override("font_size", FONT_SM)
	led.add_theme_color_override("font_color", accent)
	led.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(led)
	var title := Label.new()
	title.text = title_text
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title.add_theme_font_override("font", font_bold)
	title.add_theme_font_size_override("font_size", FONT_TITLE)
	title.add_theme_color_override("font_color", C_TEXT_BRIGHT)
	top.add_child(title)
	for eb in extra_buttons:
		var extra_btn := _make_chip_button(eb[0])
		extra_btn.custom_minimum_size = Vector2(90, 40)
		extra_btn.pressed.connect(eb[1])
		top.add_child(extra_btn)
	if on_close.is_valid():
		var close_btn := _make_chip_button("X 닫기")
		close_btn.custom_minimum_size = Vector2(90, 40)
		close_btn.pressed.connect(on_close)
		top.add_child(close_btn)
	if not stripe_on:
		return title
	# 경고 스트라이프 — 노랑/검정 교대 세그먼트
	var stripe := HBoxContainer.new()
	stripe.add_theme_constant_override("separation", 0)
	stripe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(stripe)
	for i in range(64):
		var seg := ColorRect.new()
		seg.color = Color(0.85, 0.68, 0.18, 0.85) if i % 2 == 0 else Color(0.08, 0.09, 0.08, 0.9)
		seg.custom_minimum_size = Vector2(0, 5)
		seg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		seg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stripe.add_child(seg)
	return title

func _status_badge(text: String, color: Color) -> PanelContainer:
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
	badge.mouse_filter = Control.MOUSE_FILTER_PASS
	var label := Label.new()
	label.text = "● " + text
	label.add_theme_font_override("font", font_bold)
	label.add_theme_font_size_override("font_size", FONT_SM)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_PASS
	badge.add_child(label)
	return badge

func _show_map_popup() -> void:
	if map_popup == null:
		map_popup = PanelContainer.new()
		map_popup.position = Vector2(340, 140)
		map_popup.size = Vector2(920, 620)
		map_popup.visible = false
		map_popup.z_index = Z_POPUP + 1
		map_popup.add_theme_stylebox_override("panel", _pixel_style(Color(0.08, 0.1, 0.1, 0.97), C_BORDER))
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 8)
		map_popup.add_child(vb)
		_title_bar(vb, "지도", func(): map_popup.visible = false)
		var img := TextureRect.new()
		img.texture = load("res://assets/ui/map-cities.png")
		img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		img.size_flags_vertical = Control.SIZE_EXPAND_FILL
		vb.add_child(img)
		add_child(map_popup)
	map_popup.visible = true

func _build_help_popup() -> void:
	help_popup = PanelContainer.new()
	help_popup.position = Vector2(490, 130)
	help_popup.size = Vector2(620, 540)
	help_popup.visible = false
	help_popup.z_index = Z_POPUP
	help_popup.add_theme_stylebox_override("panel", _pixel_style(Color(0.08, 0.1, 0.1, 0.97), C_BORDER))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	help_popup.add_child(vb)
	_title_bar(vb, "HELP — 직업 정보", func(): help_popup.visible = false, C_ACCENT, true, [
		["지도 보기", func(): _show_map_popup()],
	])
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(scroll)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 9)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(body)
	_register_touch_scroll(scroll, help_popup)
	var jobs := [
		["의사", "치료제 연구의 핵심 인력. 하루마다 연구를 진행합니다 (기한이 짧을수록 1인당 진행 속도는 빨라집니다). 연구 100%가 승리 조건입니다."],
		["간호사", "치료제 연구를 보조합니다 (의사의 30% 속도). 또한 의료물품을 하루 3개씩 생산합니다."],
		["농부", "식재료를 하루 2개씩 생산합니다."],
		["요리사", "식재료 1개를 식량 4개로 조리합니다 (하루, 재료가 있는 만큼). 식재료가 없으면 일을 못 합니다."],
		["기술자", "숙소/격리실 확장 공사를 시작하는 데 필요한 인원 조건입니다. 레벨이 오를수록 더 많은 기술자가 필요합니다."],
		["일반 노동자", "확장 공사에서 실제로 일하는 인력. 배정된 노동자 1명이 하루 1 작업량씩 진행합니다."],
	]
	help_projection = Label.new()
	help_projection.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	help_projection.add_theme_font_override("font", font_bold)
	help_projection.add_theme_font_size_override("font_size", FONT_MD)
	help_projection.add_theme_color_override("font_color", C_YELLOW)
	help_projection.add_theme_constant_override("line_spacing", -6)
	body.add_child(help_projection)
	for j in jobs:
		var block := VBoxContainer.new()
		block.add_theme_constant_override("separation", 1)
		body.add_child(block)
		var jl := Label.new()
		jl.text = "■ " + j[0]
		jl.add_theme_font_override("font", font_bold)
		jl.add_theme_font_size_override("font_size", FONT_LG)
		jl.add_theme_color_override("font_color", C_CYAN)
		block.add_child(jl)
		var jd := Label.new()
		jd.text = j[1]
		jd.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		jd.add_theme_font_override("font", font_regular)
		jd.add_theme_font_size_override("font_size", FONT_MD)
		jd.add_theme_color_override("font_color", C_TEXT_SOFT)
		block.add_child(jd)
	var sep := HSeparator.new()
	sep.add_theme_constant_override("separation", 4)
	body.add_child(sep)
	var note := Label.new()
	note.text = "※ 증상이 발현했거나 배고픔 상태인 주민은 직업에 관계없이 일을 하지 못합니다.
※ 수용자는 하루에 식량 1개를 먹습니다. 못 먹으면 배고픔, 이틀 연속이면 아사합니다."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_font_override("font", font_regular)
	note.add_theme_font_size_override("font_size", FONT_SM)
	note.add_theme_color_override("font_color", C_YELLOW)
	note.add_theme_constant_override("line_spacing", -4)
	body.add_child(note)
	_register_outside_close(help_popup)
	add_child(help_popup)

var popup_backdrop: Button = null

func _outside_close_popups() -> Array:
	# 외부 클릭으로 닫히는 팝업들 — 알림 드롭다운은 자체 백드롭이 있음
	var out: Array = []
	for q in [item_popup, room_popup, outbreak_popup, save_popup, help_popup, training_popup]:
		if q != null:
			out.append(q)
	for mode in bunker_popups:
		out.append(bunker_popups[mode])
	return out

func _register_outside_close(q: Control) -> void:
	q.visibility_changed.connect(_update_popup_backdrop)
	q.tree_entered.connect(_update_popup_backdrop)

func _update_popup_backdrop() -> void:
	if popup_backdrop == null:
		popup_backdrop = Button.new()
		popup_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
		popup_backdrop.flat = true
		popup_backdrop.modulate.a = 0.0
		popup_backdrop.visible = false
		popup_backdrop.z_index = Z_POPUP - 1
		add_child(popup_backdrop)
		popup_backdrop.pressed.connect(func():
			for q in _outside_close_popups():
				q.visible = false
		)
	# 열려 있는 팝업 중 트리 최하단을 찾는다 — 백드롭은 그 아래에 둬야 모든 팝업이 클릭 가능
	var anchor_popup: Control = null
	var best := 1 << 30
	for q in _outside_close_popups():
		if q != null and is_instance_valid(q) and q.visible and q.get_parent() == self:
			var idx: int = q.get_index()
			if idx < best:
				best = idx
				anchor_popup = q
	if anchor_popup == null:
		popup_backdrop.visible = false
		return
	popup_backdrop.visible = true
	# GUI picking은 트리 순서 — 가장 아래 팝업보다도 아래에 두어 모든 팝업이 클릭 가능하게
	move_child(popup_backdrop, anchor_popup.get_index())

func _close_topmost_popup() -> bool:
	# 마지막에 열린 것부터 — 격리실 선택/아이템 같은 소형 팝업 우선
	if room_popup != null and room_popup.visible:
		room_popup.visible = false
		return true
	if item_popup != null and item_popup.visible:
		item_popup.visible = false
		return true
	if notif_popup != null and notif_popup.visible:
		notif_popup.visible = false
		if notif_backdrop != null:
			notif_backdrop.visible = false
		_refresh_notif_button()
		return true
	for mode in bunker_popups:
		if bunker_popups[mode].visible:
			bunker_popups[mode].visible = false
			return true
	if outbreak_popup != null and outbreak_popup.visible:
		outbreak_popup.visible = false
		return true
	if help_popup != null and help_popup.visible:
		help_popup.visible = false
		return true
	if training_popup != null and training_popup.visible:
		training_popup.visible = false
		return true
	if save_popup != null and save_popup.visible:
		save_popup.visible = false
		return true
	return false

func _unhandled_input(event: InputEvent) -> void:
	# 날짜 넘김 연출 중에는 키 입력도 받지 않는다
	if day_overlay != null and day_overlay.visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			if _close_topmost_popup():
				get_viewport().set_input_as_handled()
				return
			_on_save_menu()
			get_viewport().set_input_as_handled()
		elif event.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER] and not input.has_focus():
			input.grab_focus()
			get_viewport().set_input_as_handled()

func _input_style(bg: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(2)
	style.set_corner_radius_all(0)
	style.content_margin_left = 8
	style.content_margin_right = 8
	style.content_margin_top = 4
	style.content_margin_bottom = 4
	return style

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

func _tex_style(path: String, margin: float) -> StyleBoxTexture:
	var st := StyleBoxTexture.new()
	st.texture = load(path)
	st.texture_margin_left = margin
	st.texture_margin_right = margin
	st.texture_margin_top = margin
	st.texture_margin_bottom = margin
	st.content_margin_left = 12
	st.content_margin_right = 12
	st.content_margin_top = 8
	st.content_margin_bottom = 8
	return st

# 생성된 판넬 텍스처로 통일 — 색상 인자는 하위호환용으로만 남김
func _pixel_style(_bg: Color, _border: Color) -> StyleBoxTexture:
	var st := _tex_style("res://assets/ui/panel.png", 36.0)
	# 프레임 두께만큼 안쪽 여백 — 글씨가 벽에 붙지 않게
	st.content_margin_left = 38
	st.content_margin_right = 38
	st.content_margin_top = 30
	st.content_margin_bottom = 30
	return st

func _make_button(text: String, font: Font, font_size: int) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0, 48)
	button.add_theme_font_override("font", font)
	button.add_theme_font_size_override("font_size", font_size)
	button.add_theme_stylebox_override("normal", _tex_style("res://assets/ui/btn-normal.png", 20.0))
	button.add_theme_stylebox_override("hover", _tex_style("res://assets/ui/btn-hover.png", 20.0))
	button.add_theme_stylebox_override("pressed", _tex_style("res://assets/ui/btn-pressed.png", 20.0))
	button.add_theme_stylebox_override("disabled", _tex_style("res://assets/ui/btn-disabled.png", 20.0))
	var focus_st := StyleBoxFlat.new()
	focus_st.bg_color = Color(0, 0, 0, 0)
	focus_st.border_color = Color(0.55, 0.95, 0.6, 0.9)
	focus_st.set_border_width_all(2)
	focus_st.set_corner_radius_all(0)
	button.add_theme_stylebox_override("focus", focus_st)
	button.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	button.add_theme_constant_override("shadow_offset_x", 1)
	button.add_theme_constant_override("shadow_offset_y", 2)
	button.add_theme_color_override("font_disabled_color", Color(0.55, 0.6, 0.55))
	return button



func _header_sep_style() -> StyleBoxLine:
	var st := StyleBoxLine.new()
	st.color = Color(0.24, 0.78, 0.72, 0.3)
	st.thickness = 1
	st.vertical = true
	return st

# 심플한 칩 버튼 — 작은 선택 버튼용 (직업 선택 등). 금속 텍스처 대신 플랫 스타일
func _make_chip_button(text: String, accent: Color = C_ACCENT) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(66, 36)
	button.add_theme_font_override("font", font_bold)
	button.add_theme_font_size_override("font_size", 12)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.07, 0.14, 0.13, 0.9)
	normal.border_color = Color(accent, 0.55)
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(6)
	normal.content_margin_left = 10
	normal.content_margin_right = 10
	normal.content_margin_top = 6
	normal.content_margin_bottom = 6
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(accent, 0.28)
	hover.border_color = accent
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = accent
	pressed.border_color = accent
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

func _build_item_popup() -> void:
	item_popup = PanelContainer.new()
	item_popup.position = Vector2(480, 180)
	item_popup.size = Vector2(640, 480)
	item_popup.visible = false
	item_popup.z_index = Z_POPUP
	item_popup.add_theme_stylebox_override("panel", _pixel_style(Color(0.08, 0.1, 0.1, 0.97), C_BORDER))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	item_popup.add_child(vb)
	item_popup_title = _title_bar(vb, "", func(): item_popup.visible = false)
	_register_outside_close(item_popup)
	item_popup_icon = TextureRect.new()
	item_popup_icon.custom_minimum_size = Vector2(256, 256)
	item_popup_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	item_popup_icon.stretch_mode = TextureRect.STRETCH_SCALE
	item_popup_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	item_popup_icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vb.add_child(item_popup_icon)
	item_popup_desc = Label.new()
	item_popup_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	item_popup_desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	item_popup_desc.add_theme_font_override("font", font_regular)
	item_popup_desc.add_theme_font_size_override("font_size", FONT_LG)
	item_popup_desc.add_theme_color_override("font_color", Color(0.75, 0.95, 0.7))
	vb.add_child(item_popup_desc)
	add_child(item_popup)

func _set_base_view(on: bool) -> void:
	if base_view == null:
		_build_base_view()
	if on:
		_refresh_base_view()
		_apply_rain()
	base_view.visible = on
	if rain_player != null:
		rain_player.stream_paused = not on or not raining_now
	endday_button.visible = on
	# 검문 종료 오버레이(나가기 버튼)는 검문소 화면 전용 — 기지 뷰에서는 숨긴다
	# (일정 마치기 버튼과 같은 자리·같은 크기라 남겨 두면 클릭을 가로챈다)
	if ck_closed != null:
		ck_closed.visible = not on and GameState.visitors_done >= GameState.visitors_total
	back_button.text = "타이틀로" if on else "돌아가기"

func _build_base_view() -> void:
	base_view = Control.new()
	base_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	base_view.z_index = Z_BASE_UI
	base_view.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(base_view)
	# GUI picking은 z_index가 아니라 트리 순서를 따름 — 상단 UI를 기지 뷰 위로 올림
	move_child(get_node("header"), -1)
	move_child(get_node("endday_button"), -1)
	base_bg_rect = TextureRect.new()
	base_bg_rect.texture = load("res://assets/base/base-bg-empty.png")
	base_bg_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	base_bg_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	base_bg_rect.stretch_mode = TextureRect.STRETCH_SCALE
	base_bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	base_view.add_child(base_bg_rect)
	# 어둡게 — 검문소와 같은 톤
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.12)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	base_view.add_child(dim)
	# 건물 스프라이트
	base_dorm = TextureRect.new()
	base_dorm.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	base_dorm.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	base_dorm.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	base_dorm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	base_view.add_child(base_dorm)
	base_quar = TextureRect.new()
	base_quar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	base_quar.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	base_quar.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	base_quar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	base_view.add_child(base_quar)
	# 교육 시설 — 아래쪽 세 번째 부지
	base_train = TextureRect.new()
	base_train.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	base_train.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	base_train.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	base_train.mouse_filter = Control.MOUSE_FILTER_IGNORE
	base_view.add_child(base_train)
	# 공사 가림막 — 공사 중인 건물을 덮음
	base_dorm_tarp = TextureRect.new()
	base_dorm_tarp.texture = load("res://assets/base/construction.png")
	base_dorm_tarp.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	base_dorm_tarp.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	base_dorm_tarp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	base_dorm_tarp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	base_view.add_child(base_dorm_tarp)
	base_quar_tarp = TextureRect.new()
	base_quar_tarp.texture = load("res://assets/base/construction.png")
	base_quar_tarp.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	base_quar_tarp.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	base_quar_tarp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	base_quar_tarp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	base_view.add_child(base_quar_tarp)
	base_train_tarp = TextureRect.new()
	base_train_tarp.texture = load("res://assets/base/construction.png")
	base_train_tarp.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	base_train_tarp.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	base_train_tarp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	base_train_tarp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	base_view.add_child(base_train_tarp)
	# 경비실(검문소 건물) — bg에서 추출한 동일 픽셀 오버레이, 호버 하이라이트용
	base_gate = TextureRect.new()
	base_gate.texture = load("res://assets/base/keyed/checkpoint.png")
	base_gate.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	base_gate.stretch_mode = TextureRect.STRETCH_SCALE
	base_gate.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	base_gate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	base_gate.position = Vector2(0, 535.6)
	base_gate.size = Vector2(401.9, 364.4)
	base_view.add_child(base_gate)
	# 호우 근거리 빗줄기 오버레이 — 비 오는 날에만 표시 (건물 앞)
	base_rain_over = TextureRect.new()
	base_rain_over.set_anchors_preset(Control.PRESET_FULL_RECT)
	base_rain_over.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	base_rain_over.stretch_mode = TextureRect.STRETCH_SCALE
	base_rain_over.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	base_rain_over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	base_rain_over.visible = false
	base_view.add_child(base_rain_over)
	_apply_rain()
	base_dorm_tag = _make_building_tag(Vector2(450, 470))
	base_quar_tag = _make_building_tag(Vector2(1150, 480))
	base_train_tag = _make_building_tag(Vector2(936, 722))
	_make_building_tag(Vector2(160, 866), "검문소")
	# 클릭 영역: 숙소 → 수용자 탭, 격리실 → 격리 탭
	var dorm_hit := Button.new()
	dorm_hit.flat = true
	dorm_hit.position = Vector2(200, 150)
	dorm_hit.size = Vector2(500, 330)
	dorm_hit.modulate.a = 0.0
	dorm_hit.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	dorm_hit.pressed.connect(func():
		_on_bunker_info("residents")
	)
	dorm_hit.mouse_entered.connect(func(): _hover_building(base_dorm, true))
	dorm_hit.mouse_exited.connect(func(): _hover_building(base_dorm, false))
	base_view.add_child(dorm_hit)
	var quar_hit := Button.new()
	quar_hit.flat = true
	quar_hit.position = Vector2(850, 150)
	quar_hit.size = Vector2(600, 340)
	quar_hit.modulate.a = 0.0
	quar_hit.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	quar_hit.pressed.connect(func():
		_on_bunker_info("quarantine")
	)
	quar_hit.mouse_entered.connect(func(): _hover_building(base_quar, true))
	quar_hit.mouse_exited.connect(func(): _hover_building(base_quar, false))
	base_view.add_child(quar_hit)
	# 교육 시설 클릭 영역 → 교육 시설 팝업
	var train_hit := Button.new()
	train_hit.flat = true
	train_hit.position = Vector2(740, 480)
	train_hit.size = Vector2(420, 280)
	train_hit.modulate.a = 0.0
	train_hit.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	train_hit.pressed.connect(func():
		_on_training_info()
	)
	train_hit.mouse_entered.connect(func(): _hover_building(base_train, true))
	train_hit.mouse_exited.connect(func(): _hover_building(base_train, false))
	base_view.add_child(train_hit)
	# 게이트 클릭 영역 → 검문소로
	var gate_hit := Button.new()
	gate_hit.flat = true
	gate_hit.position = Vector2(10, 575)
	gate_hit.size = Vector2(540, 310)
	gate_hit.modulate.a = 0.0
	gate_hit.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	gate_hit.pressed.connect(func(): _set_base_view(false))
	base_view.add_child(gate_hit)
	gate_hit.mouse_entered.connect(func(): _hover_building(base_gate, true))
	gate_hit.mouse_exited.connect(func(): _hover_building(base_gate, false))

func _make_building_tag(center: Vector2, text := "") -> Label:
	# 어두운 배경판 위 밝은 인광 텍스트 — 야간 배경에서도 확 띄게
	var plate := PanelContainer.new()
	plate.size = Vector2(150, 30)
	plate.position = center - Vector2(75, 0)
	var ps := StyleBoxFlat.new()
	ps.bg_color = Color(0.04, 0.06, 0.05, 0.88)
	ps.border_color = Color(0.55, 0.8, 0.6)
	ps.set_border_width_all(1)
	ps.set_corner_radius_all(5)
	ps.content_margin_left = 4
	ps.content_margin_right = 4
	ps.content_margin_top = 2
	ps.content_margin_bottom = 2
	plate.add_theme_stylebox_override("panel", ps)
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	base_view.add_child(plate)
	var tag := Label.new()
	tag.text = text
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tag.add_theme_font_override("font", font_bold)
	tag.add_theme_font_size_override("font_size", FONT_LG)
	tag.add_theme_color_override("font_color", Color(0.75, 1.0, 0.8))
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_child(tag)
	tag.set_meta("plate", plate)
	return tag

func _hover_building(sprite: TextureRect, on: bool) -> void:
	var tw := create_tween()
	var target := Color(1.3, 1.3, 1.25) if on else Color.WHITE
	tw.tween_property(sprite, "modulate", target, 0.15)

func _refresh_base_view() -> void:
	var dorm_path := "res://assets/base/keyed/dormitory-lv%d.png" % GameState.bunker_level
	var quar_path := "res://assets/base/keyed/quarantine-lv%d.png" % GameState.quarantine_level
	base_dorm.texture = load(dorm_path)
	base_quar.texture = load(quar_path)
	# 레벨별 크기가 제각각이라 표시 크기 정규화 — 밑변을 부지 기준선에 맞춤
	var dorm_w := 340.0 + GameState.bunker_level * 30.0
	var ratio_d: float = dorm_w / base_dorm.texture.get_width()
	var dh: float = base_dorm.texture.get_height() * ratio_d
	base_dorm.size = Vector2(dorm_w, dh)
	base_dorm.position = Vector2(450 - dorm_w / 2.0, 455 - dh)
	var quar_w := 360.0 + GameState.quarantine_level * 30.0
	var ratio_q: float = quar_w / base_quar.texture.get_width()
	var qh: float = base_quar.texture.get_height() * ratio_q
	base_quar.size = Vector2(quar_w, qh)
	base_quar.position = Vector2(1150 - quar_w / 2.0, 465 - qh)
	base_dorm_tag.text = "숙소 Lv.%d" % GameState.bunker_level
	base_quar_tag.text = "격리실 Lv.%d" % GameState.quarantine_level
	# 교육 시설 — 세 번째 부지(중심 x=936, 바닥 y=706)에 레벨별로 비례 확대
	base_train_tag.text = "교육 시설 Lv.%d" % GameState.training_level
	base_train.texture = load("res://assets/base/training-lv%d.png" % GameState.training_level)
	var train_w := 280.0 + GameState.training_level * 23.0
	if base_train.texture != null:
		var ratio_t: float = train_w / base_train.texture.get_width()
		var th: float = base_train.texture.get_height() * ratio_t
		base_train.size = Vector2(train_w, th)
		base_train.position = Vector2(936 - train_w / 2.0, 706 - th)
	# 공사 가림막 — 공사 대상 건물만 표시. 비계가 삐져나오는 그림이라 폭 약간 여유
	var tarp_ratio: float = 424.0 / 620.0
	var dorm_under: bool = GameState.construction_active and GameState.construction_target == "bunker"
	base_dorm_tarp.visible = dorm_under
	if dorm_under:
		var tw := dorm_w * 1.25
		base_dorm_tarp.size = Vector2(tw, tw * tarp_ratio)
		base_dorm_tarp.position = Vector2(450 - tw / 2.0, 455 - base_dorm_tarp.size.y)
		base_dorm_tag.text += " (공사 중)"
	var quar_under: bool = GameState.construction_active and GameState.construction_target == "quarantine"
	base_quar_tarp.visible = quar_under
	if quar_under:
		var tw2 := quar_w * 1.25
		base_quar_tarp.size = Vector2(tw2, tw2 * tarp_ratio)
		base_quar_tarp.position = Vector2(1150 - tw2 / 2.0, 465 - base_quar_tarp.size.y)
		base_quar_tag.text += " (공사 중)"
	var train_under: bool = GameState.construction_active and GameState.construction_target == "training"
	base_train_tarp.visible = train_under
	if train_under:
		var tw3 := train_w * 1.25
		base_train_tarp.size = Vector2(tw3, tw3 * tarp_ratio)
		base_train_tarp.position = Vector2(936 - tw3 / 2.0, 706 - base_train_tarp.size.y)
		base_train_tag.text += " (공사 중)"

func _on_bunker_info(mode: String) -> void:
	if not bunker_popups.has(mode):
		_build_bunker_popup(mode)
	_refresh_bunker_popup(mode)
	var pop: PanelContainer = bunker_popups[mode]
	pop.visible = not pop.visible

func _build_bunker_popup(mode: String) -> void:
	var popup := PanelContainer.new()
	popup.position = Vector2(480, 150)
	popup.size = Vector2(640, 560)
	popup.visible = false
	_register_outside_close(popup)
	popup.z_index = Z_POPUP
	popup.add_theme_stylebox_override("panel", _pixel_style(Color(0.08, 0.1, 0.1, 0.97), C_BORDER))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	popup.add_child(vb)
	_title_bar(vb, "숙소" if mode == "residents" else "격리실", func(): popup.visible = false)
	var summary := Label.new()
	summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	summary.add_theme_font_override("font", font_regular)
	summary.add_theme_font_size_override("font_size", FONT_LG)
	summary.add_theme_color_override("font_color", C_CYAN_SOFT)
	var summary_wrap := MarginContainer.new()
	summary_wrap.add_theme_constant_override("margin_left", 6)
	summary_wrap.add_child(summary)
	vb.add_child(summary_wrap)
	bunker_summaries[mode] = summary
	var cons := VBoxContainer.new()
	cons.add_theme_constant_override("separation", 6)
	vb.add_child(cons)
	bunker_cons[mode] = cons
	var sep := ColorRect.new()
	sep.color = Color(0.35, 0.42, 0.38, 0.6)
	sep.custom_minimum_size = Vector2(0, 1)
	vb.add_child(sep)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 4)
	scroll.add_child(list)
	_register_touch_scroll(scroll, popup)
	bunker_lists[mode] = list
	add_child(popup)
	bunker_popups[mode] = popup

func _refresh_bunker_popup(mode: String) -> void:
	var summary: Label = bunker_summaries[mode]
	if mode == "residents":
		summary.text = "벙커 Lv.%d   수용자 %d/%d명" % [
			GameState.bunker_level, GameState.accepted.size() + 1, GameState.capacity(),
		]
	else:
		summary.text = "격리시설 Lv.%d   격리 %d/%d명" % [
			GameState.quarantine_level, GameState.quarantined.size(), GameState.quarantine_capacity(),
		]
	var cons: VBoxContainer = bunker_cons[mode]
	for child in cons.get_children():
		child.queue_free()
	var target := "bunker" if mode == "residents" else "quarantine"
	var lvl: int = GameState.bunker_level if mode == "residents" else GameState.quarantine_level
	if lvl >= 5:
		var maxed := Label.new()
		maxed.text = "최대 레벨입니다."
		maxed.add_theme_font_override("font", font_regular)
		maxed.add_theme_font_size_override("font_size", FONT_SM)
		maxed.add_theme_color_override("font_color", C_DIM)
		cons.add_child(maxed)
	elif GameState.construction_active and GameState.construction_target == target:
		var cost: int = GameState.construction_cost(target)
		var eff: int = GameState.effective_laborers()
		var prog := Label.new()
		prog.text = "확장 공사 진행 중  Lv.%d→%d   작업량 %d/%d" % [lvl, lvl + 1, GameState.construction_progress, cost]
		prog.add_theme_font_override("font", font_regular)
		prog.add_theme_font_size_override("font_size", FONT_MD)
		prog.add_theme_color_override("font_color", C_CYAN)
		cons.add_child(prog)
		var eta := Label.new()
		if eff > 0:
			var days_left := int(ceil(float(cost - GameState.construction_progress) / eff))
			eta.text = "하루 +%d 진행  ·  완료까지 앞으로 약 %d일" % [eff, days_left]
			eta.add_theme_color_override("font_color", C_TEXT_SOFT)
		else:
			eta.text = "노동자가 배정되지 않아 공사가 진행되지 않습니다!"
			eta.add_theme_color_override("font_color", C_YELLOW)
		eta.add_theme_font_override("font", font_regular)
		eta.add_theme_font_size_override("font_size", FONT_SM)
		cons.add_child(eta)
		var lrow := HBoxContainer.new()
		lrow.add_theme_constant_override("separation", 8)
		cons.add_child(lrow)
		var linfo := Label.new()
		linfo.text = "노동자 배정: %d명 (보유 %d명 · 1명=하루 1 작업)" % [GameState.construction_laborers, GameState.laborer_count()]
		linfo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		linfo.add_theme_font_override("font", font_regular)
		linfo.add_theme_font_size_override("font_size", FONT_SM)
		linfo.add_theme_color_override("font_color", C_TEXT_SOFT)
		lrow.add_child(linfo)
		var minus := _make_chip_button("-")
		minus.custom_minimum_size = Vector2(40, 40)
		minus.pressed.connect(func():
			GameState.construction_laborers = maxi(0, GameState.construction_laborers - 1)
			_refresh_bunker_popup(mode)
			_refresh_day()
		)
		lrow.add_child(minus)
		var plus := _make_chip_button("+")
		plus.custom_minimum_size = Vector2(40, 40)
		plus.pressed.connect(func():
			GameState.construction_laborers = mini(GameState.laborer_count(), GameState.construction_laborers + 1)
			_refresh_bunker_popup(mode)
			_refresh_day()
		)
		lrow.add_child(plus)
	elif GameState.construction_active:
		var busy := Label.new()
		busy.text = "다른 건물의 공사가 진행 중입니다."
		busy.add_theme_font_override("font", font_regular)
		busy.add_theme_font_size_override("font_size", FONT_SM)
		busy.add_theme_color_override("font_color", C_DIM)
		cons.add_child(busy)
	else:
		var req := Label.new()
		req.text = "Lv.%d→%d 확장 조건: 건강한 기술자 %d/%d명 · 필요 작업량 %d (노동자 1명이 하루 1씩 진행)" % [lvl, lvl + 1, GameState.tech_count(), GameState.upgrade_requirement(target), GameState.construction_cost(target)]
		req.add_theme_font_override("font", font_regular)
		req.add_theme_font_size_override("font_size", FONT_SM)
		req.add_theme_color_override("font_color", C_TEXT_SOFT if GameState.can_upgrade(target) else C_YELLOW)
		req.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cons.add_child(req)
		var up := _make_chip_button("확장 공사 시작하기" if GameState.can_upgrade(target) else "기술자가 부족해 시작할 수 없습니다")
		up.custom_minimum_size = Vector2(0, 36)
		up.disabled = not GameState.can_upgrade(target)
		up.pressed.connect(func():
			GameState.start_construction(target)
			_refresh_bunker_popup(mode)
			_refresh_base_view()
			_refresh_day()
		)
		cons.add_child(up)
	var list: VBoxContainer = bunker_lists[mode]
	for child in list.get_children():
		child.queue_free()
	var source: Array = GameState.accepted if mode == "residents" else GameState.quarantined
	if mode == "residents" and not source.is_empty():
		var counts := {}
		for v in source:
			counts[v.job] = counts.get(v.job, 0) + 1
		var parts: Array = []
		for j in counts:
			parts.append("%s %d" % [j, counts[j]])
		var jobs_label := Label.new()
		jobs_label.text = ", ".join(parts)
		jobs_label.add_theme_font_override("font", font_regular)
		jobs_label.add_theme_font_size_override("font_size", FONT_SM)
		jobs_label.add_theme_color_override("font_color", C_CYAN_SOFT)
		var jobs_wrap := MarginContainer.new()
		jobs_wrap.add_theme_constant_override("margin_left", 6)
		jobs_wrap.add_child(jobs_label)
		list.add_child(jobs_wrap)
	if source.is_empty():
		var empty := Label.new()
		empty.text = "아직 수용한 생존자가 없습니다." if mode == "residents" else "격리된 생존자가 없습니다."
		empty.add_theme_font_override("font", font_regular)
		empty.add_theme_font_size_override("font_size", FONT_LG)
		empty.add_theme_color_override("font_color", C_DIM)
		list.add_child(empty)
		return
	if mode == "quarantine":
		_leak_repair_row(list, func(): _refresh_bunker_popup("quarantine"))
		var room_names := ["A", "B", "C", "D", "E", "F"]
		for i in range(GameState.qroom_count()):
			var occ: Array = GameState.qroom_occupants(i)
			var contaminated: bool = GameState.is_room_contaminated(i)
			var hrow := HBoxContainer.new()
			hrow.add_theme_constant_override("separation", 8)
			list.add_child(hrow)
			var head := Label.new()
			var leaking := GameState.leak_active and GameState.leak_target == "qroom" and GameState.leak_room == i
			head.text = "— %s실   %d/2%s —" % [room_names[i], occ.size(), "   ※ 누수" if leaking else ("   ※ 오염됨" if contaminated else "")]
			head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			head.add_theme_font_override("font", font_bold)
			head.add_theme_font_size_override("font_size", FONT_MD)
			head.add_theme_color_override("font_color", C_RED if (contaminated or leaking) else C_YELLOW)
			hrow.add_child(head)
			if contaminated:
				var room_i := i
				if occ.is_empty():
					var dis := _make_chip_button("방역 (의료물품 2)")
					dis.custom_minimum_size = Vector2(150, 32)
					dis.tooltip_text = "의료물품 2 소모 — 오염된 격리실을 방역해 다시 수용할 수 있게 합니다"
					dis.disabled = GameState.med_supplies < 2
					dis.pressed.connect(func():
						if GameState.disinfect_room(room_i):
							_add_system_log("격리 %s실 방역을 완료했습니다. (의료물품 -2)" % room_names[room_i], C_TEXT_SOFT, false)
							_refresh_bunker_popup("quarantine")
							_refresh_day()
					)
					hrow.add_child(dis)
				else:
					var note := Label.new()
					note.text = "비운 뒤 방역 가능"
					note.add_theme_font_override("font", font_regular)
					note.add_theme_font_size_override("font_size", FONT_SM)
					note.add_theme_color_override("font_color", C_DIM)
					note.size_flags_vertical = Control.SIZE_SHRINK_CENTER
					hrow.add_child(note)
			for v in occ:
				var info := Label.new()
				var status := ""
				var status_color := Color(0.6, 0.7, 0.6)
				if v.get("manifested", false):
					status = "증상 발현"
					status_color = C_RED
				elif not v.get("symptoms", []).is_empty():
					# 일반 질환일 수 있는 증상 — 발현 확정도, 관찰 완료도 아니다
					status = "증상 있음"
					status_color = C_YELLOW
				elif v.get("hungry", false):
					status = "배고픔"
					status_color = C_YELLOW
				else:
					var observed: int = GameState.day - v.get("qday", GameState.day)
					if observed > int(GameState.disease.incubationDays.max):
						status = "관찰 완료"
						status_color = C_TEXT
					else:
						status = "관찰 %d일차" % observed
				var row := _zebra_row(list, status_color)
				info.text = "%s   %d세   %s" % [v.name, v.age, v.job]
				info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				info.add_theme_font_override("font", font_regular)
				info.add_theme_font_size_override("font_size", FONT_MD)
				info.add_theme_color_override("font_color", C_TEXT)
				row.add_child(info)
				row.add_child(_status_badge(status, status_color))
				var acc := _make_chip_button("수용")
				acc.custom_minimum_size = Vector2(64, 40)
				acc.disabled = GameState.accepted.size() >= GameState.resident_capacity()
				var vv = v
				acc.pressed.connect(func():
					if GameState.release_from_quarantine(vv):
						_refresh_bunker_popup("quarantine")
				)
				row.add_child(acc)
				var exp := _make_chip_button("퇴출", C_RED)
				exp.custom_minimum_size = Vector2(64, 40)
				exp.pressed.connect(func():
					GameState.expel_from_quarantine(vv)
					_clear_notifications_for(vv)
					_refresh_bunker_popup("quarantine")
				)
				row.add_child(exp)
		return
	# 관리자(플레이어)도 생존자 — 수용자와 같은 형식, 버튼만 없음 (높이는 스페이서로 맞춤)
	var mrow := _zebra_row(list)
	var minfo := Label.new()
	minfo.text = "정상인   35세   벙커 관리자"
	minfo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	minfo.add_theme_font_override("font", font_regular)
	minfo.add_theme_font_size_override("font_size", FONT_MD)
	minfo.add_theme_color_override("font_color", C_TEXT_SOFT)
	mrow.add_child(minfo)
	var mspacer := Control.new()
	mspacer.custom_minimum_size = Vector2(120, 40)
	mrow.add_child(mspacer)
	for v in source:
		var info := Label.new()
		var tag := ""
		var tag_color := C_TEXT_SOFT
		if v.get("manifested", false):
			tag = "증상 발현"
			tag_color = C_RED
		elif v.get("hungry", false):
			tag = "배고픔"
			tag_color = C_YELLOW
		elif GameState.in_training(v):
			tag = "교육 중 · %s %d일" % [v.get("train_job", ""), int(v.get("train_days", 0))]
			tag_color = C_CYAN
		var row := _zebra_row(list, tag_color if tag != "" else Color(0.24, 0.78, 0.72, 0.55))
		info.text = "%s   %d세   %s" % [v.name, v.age, v.job]
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		info.add_theme_font_override("font", font_regular)
		info.add_theme_font_size_override("font_size", FONT_MD)
		info.add_theme_color_override("font_color", C_TEXT)
		row.add_child(info)
		if tag != "":
			row.add_child(_status_badge(tag, tag_color))
		var vv = v
		var iso := _make_chip_button("격리")
		iso.custom_minimum_size = Vector2(64, 40)
		iso.disabled = GameState.quarantined.size() >= GameState.quarantine_capacity()
		iso.pressed.connect(func():
			if GameState.isolate_resident(vv):
				_clear_notifications_for(vv)
				_refresh_bunker_popup("residents")
		)
		row.add_child(iso)
		var exp := _make_chip_button("퇴출", C_RED)
		exp.custom_minimum_size = Vector2(64, 40)
		exp.pressed.connect(func():
			GameState.expel_resident(vv)
			_clear_notifications_for(vv)
			_refresh_bunker_popup("residents")
		)
		row.add_child(exp)

# === 교육 시설 팝업 / 직업 변경 ===
var training_popup: PanelContainer = null
var training_summary: Label = null
var training_cons: VBoxContainer = null
var training_list: VBoxContainer = null

func _on_training_info() -> void:
	if training_popup == null:
		_build_training_popup()
	_refresh_training_popup()
	var pop: PanelContainer = training_popup
	pop.visible = not pop.visible

func _build_training_popup() -> void:
	var popup := PanelContainer.new()
	popup.position = Vector2(440, 110)
	popup.size = Vector2(720, 660)
	popup.visible = false
	_register_outside_close(popup)
	popup.z_index = Z_POPUP
	popup.add_theme_stylebox_override("panel", _pixel_style(Color(0.08, 0.1, 0.1, 0.97), C_BORDER))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	popup.add_child(vb)
	_title_bar(vb, "교육 시설", func(): popup.visible = false)
	training_summary = Label.new()
	training_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	training_summary.add_theme_font_override("font", font_regular)
	training_summary.add_theme_font_size_override("font_size", FONT_LG)
	training_summary.add_theme_color_override("font_color", C_CYAN_SOFT)
	var summary_wrap := MarginContainer.new()
	summary_wrap.add_theme_constant_override("margin_left", 6)
	summary_wrap.add_child(training_summary)
	vb.add_child(summary_wrap)
	training_cons = VBoxContainer.new()
	training_cons.add_theme_constant_override("separation", 6)
	vb.add_child(training_cons)
	var sep := ColorRect.new()
	sep.color = Color(0.35, 0.42, 0.38, 0.6)
	sep.custom_minimum_size = Vector2(0, 1)
	vb.add_child(sep)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(scroll)
	training_list = VBoxContainer.new()
	training_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	training_list.add_theme_constant_override("separation", 4)
	scroll.add_child(training_list)
	_register_touch_scroll(scroll, popup)
	add_child(popup)
	training_popup = popup

func _leak_repair_row(parent: Control, refresh_cb: Callable) -> void:
	# 누수 수리 배정 — 기술자 N명 필요, 3일 소요. 인원 미달 시 진행 정지
	if not GameState.leak_active:
		return
	var hrow := HBoxContainer.new()
	hrow.add_theme_constant_override("separation", 8)
	parent.add_child(hrow)
	var info := Label.new()
	var target_name := "격리 %s실" % ["ABCDEF"[GameState.leak_room]] if GameState.leak_target == "qroom" else "교육 시설"
	var need := GameState.leak_techs_required()
	if GameState.leak_techs >= need:
		info.text = "누수 수리 중: %s — 기술자 %d/%d명 배정, 앞으로 %d일" % [target_name, GameState.leak_techs, need, GameState.leak_days_left]
	else:
		info.text = "누수 수리: %s — 기술자 %d/%d명 배정 (인원 미달 시 진행 안 됨)" % [target_name, GameState.leak_techs, need]
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	info.add_theme_font_override("font", font_regular)
	info.add_theme_font_size_override("font_size", FONT_MD)
	info.add_theme_color_override("font_color", C_RED if GameState.leak_techs < need else C_CYAN)
	hrow.add_child(info)
	var minus := _make_chip_button("-")
	minus.custom_minimum_size = Vector2(40, 40)
	minus.pressed.connect(func():
		GameState.leak_techs = maxi(0, GameState.leak_techs - 1)
		refresh_cb.call()
	)
	hrow.add_child(minus)
	var plus := _make_chip_button("+")
	plus.custom_minimum_size = Vector2(40, 40)
	plus.disabled = GameState.leak_techs >= GameState.tech_count()
	plus.pressed.connect(func():
		GameState.leak_techs = mini(GameState.tech_count(), GameState.leak_techs + 1)
		refresh_cb.call()
	)
	hrow.add_child(plus)

func _training_cons() -> VBoxContainer:
	# 확장 공사 — 숙소/격리실과 같은 방식(기술자 조건 + 노동자 배정 + 작업량)
	var cons := training_cons
	for child in cons.get_children():
		child.queue_free()
	_leak_repair_row(cons, _refresh_training_popup)
	var target := "training"
	var lvl: int = GameState.training_level
	if lvl >= 5:
		var maxed := Label.new()
		maxed.text = "최대 레벨입니다."
		maxed.add_theme_font_override("font", font_regular)
		maxed.add_theme_font_size_override("font_size", FONT_SM)
		maxed.add_theme_color_override("font_color", C_DIM)
		cons.add_child(maxed)
	elif GameState.construction_active and GameState.construction_target == target:
		var cost: int = GameState.construction_cost(target)
		var eff: int = GameState.effective_laborers()
		var prog := Label.new()
		prog.text = "확장 공사 진행 중  Lv.%d→%d   작업량 %d/%d" % [lvl, lvl + 1, GameState.construction_progress, cost]
		prog.add_theme_font_override("font", font_regular)
		prog.add_theme_font_size_override("font_size", FONT_MD)
		prog.add_theme_color_override("font_color", C_CYAN)
		cons.add_child(prog)
		var eta := Label.new()
		if eff > 0:
			var days_left := int(ceil(float(cost - GameState.construction_progress) / eff))
			eta.text = "하루 +%d 진행  ·  완료까지 앞으로 약 %d일" % [eff, days_left]
			eta.add_theme_color_override("font_color", C_TEXT_SOFT)
		else:
			eta.text = "노동자가 배정되지 않아 공사가 진행되지 않습니다!"
			eta.add_theme_color_override("font_color", C_YELLOW)
		eta.add_theme_font_override("font", font_regular)
		eta.add_theme_font_size_override("font_size", FONT_SM)
		cons.add_child(eta)
		var lrow := HBoxContainer.new()
		lrow.add_theme_constant_override("separation", 8)
		cons.add_child(lrow)
		var linfo := Label.new()
		linfo.text = "노동자 배정: %d명 (보유 %d명 · 1명=하루 1 작업)" % [GameState.construction_laborers, GameState.laborer_count()]
		linfo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		linfo.add_theme_font_override("font", font_regular)
		linfo.add_theme_font_size_override("font_size", FONT_SM)
		linfo.add_theme_color_override("font_color", C_TEXT_SOFT)
		lrow.add_child(linfo)
		var minus := _make_chip_button("-")
		minus.custom_minimum_size = Vector2(40, 40)
		minus.pressed.connect(func():
			GameState.construction_laborers = maxi(0, GameState.construction_laborers - 1)
			_refresh_training_popup()
			_refresh_day()
		)
		lrow.add_child(minus)
		var plus := _make_chip_button("+")
		plus.custom_minimum_size = Vector2(40, 40)
		plus.pressed.connect(func():
			GameState.construction_laborers = mini(GameState.laborer_count(), GameState.construction_laborers + 1)
			_refresh_training_popup()
			_refresh_day()
		)
		lrow.add_child(plus)
	elif GameState.construction_active:
		var busy := Label.new()
		busy.text = "다른 건물의 공사가 진행 중입니다."
		busy.add_theme_font_override("font", font_regular)
		busy.add_theme_font_size_override("font_size", FONT_SM)
		busy.add_theme_color_override("font_color", C_DIM)
		cons.add_child(busy)
	else:
		var req := Label.new()
		req.text = "Lv.%d→%d 확장 조건: 건강한 기술자 %d/%d명 · 필요 작업량 %d (노동자 1명이 하루 1씩 진행)" % [lvl, lvl + 1, GameState.tech_count(), GameState.upgrade_requirement(target), GameState.construction_cost(target)]
		req.add_theme_font_override("font", font_regular)
		req.add_theme_font_size_override("font_size", FONT_SM)
		req.add_theme_color_override("font_color", C_TEXT_SOFT if GameState.can_upgrade(target) else C_YELLOW)
		req.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cons.add_child(req)
		var up := _make_chip_button("확장 공사 시작하기" if GameState.can_upgrade(target) else "기술자가 부족해 시작할 수 없습니다")
		up.custom_minimum_size = Vector2(0, 36)
		up.disabled = not GameState.can_upgrade(target)
		up.pressed.connect(func():
			GameState.start_construction(target)
			_refresh_training_popup()
			_refresh_base_view()
			_refresh_day()
		)
		cons.add_child(up)
	return cons

func _training_section(text: String) -> Label:
	var head := Label.new()
	head.text = text
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.add_theme_font_override("font", font_bold)
	head.add_theme_font_size_override("font_size", FONT_MD)
	head.add_theme_color_override("font_color", C_YELLOW)
	return head

func _refresh_training_popup() -> void:
	if training_popup == null:
		return
	training_summary.text = "교육 시설 Lv.%d   훈련생 %d/%d명   ·   교육 중에는 본래 일을 하지 않으며 식량은 그대로 먹습니다" % [
		GameState.training_level, GameState.trainee_count(), GameState.training_capacity(),
	]
	_training_cons()
	var list := training_list
	for child in list.get_children():
		child.queue_free()
	# 훈련 중
	list.add_child(_training_section("— 훈련 중 —"))
	var trainees: Array = GameState.accepted.filter(func(v): return GameState.in_training(v))
	if trainees.is_empty():
		var none := Label.new()
		none.text = "교육 중인 주민이 없습니다."
		none.add_theme_font_override("font", font_regular)
		none.add_theme_font_size_override("font_size", FONT_SM)
		none.add_theme_color_override("font_color", C_DIM)
		list.add_child(none)
	for v in trainees:
		var row := _zebra_row(list)
		var info := Label.new()
		info.text = "%s   %d세   %s → %s   남은 %d일/%d일" % [
			v.name, v.age, v.job, v.get("train_job", ""),
			int(v.get("train_days", 0)), int(v.get("train_total", 0)),
		]
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_font_override("font", font_regular)
		info.add_theme_font_size_override("font_size", FONT_MD)
		info.add_theme_color_override("font_color", C_CYAN)
		row.add_child(info)
		var vv = v
		var stop := _make_chip_button("중단")
		stop.custom_minimum_size = Vector2(64, 40)
		stop.pressed.connect(func():
			var tname: String = vv.get("train_job", "")
			GameState.cancel_training(vv)
			_add_system_log("%s님의 %s 교육을 중단했습니다." % [vv.name, tname], C_YELLOW, false)
			_refresh_training_popup()
		)
		row.add_child(stop)
	var sec := _training_section("— 직업 변경 교육 —   의사 3일 · 간호사 2일 · 기술자 2일 · 요리사 2일 · 농부 1일 · 노동자 즉시")
	sec.autowrap_mode = TextServer.AUTOWRAP_OFF
	sec.add_theme_font_size_override("font_size", FONT_SM)
	list.add_child(sec)
	var free_slots: int = GameState.training_free_slot()
	if free_slots <= 0:
		var full := Label.new()
		full.text = "훈련 자리가 가득 찼습니다 (%d/%d명) — 시설을 확장하면 더 많은 인원을 교육할 수 있습니다." % [GameState.trainee_count(), GameState.training_capacity()]
		full.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		full.add_theme_font_override("font", font_regular)
		full.add_theme_font_size_override("font_size", FONT_SM)
		full.add_theme_color_override("font_color", C_YELLOW)
		list.add_child(full)
	var candidates: Array = GameState.accepted.filter(func(v): return not GameState.in_training(v))
	if candidates.is_empty():
		var empty := Label.new()
		empty.text = "교육을 보낼 수용자가 없습니다."
		empty.add_theme_font_override("font", font_regular)
		empty.add_theme_font_size_override("font_size", FONT_SM)
		empty.add_theme_color_override("font_color", C_DIM)
		list.add_child(empty)
	for v in candidates:
		var row := _zebra_row(list)
		var info := Label.new()
		var tag := ""
		var tag_color := C_TEXT_SOFT
		if v.get("manifested", false):
			tag = "   [증상 발현]"
			tag_color = C_RED
		elif v.get("hungry", false):
			tag = "   [배고픔]"
			tag_color = C_YELLOW
		info.text = "%s   %d세   %s%s" % [v.name, v.age, v.job, tag]
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_font_override("font", font_regular)
		info.add_theme_font_size_override("font_size", FONT_MD)
		info.add_theme_color_override("font_color", tag_color)
		row.add_child(info)
		var vv = v
		var can: bool = GameState.can_train(v)
		for job in GameState.training_choices(v):
			var days: int = int(GameState.TRAINING_JOBS[job])
			var job_label: String = "노동자" if job == "일반 노동자" else job
			var jb := _make_chip_button(job_label)
			jb.tooltip_text = "즉시 전환 — 훈련 자리 불필요" if days <= 0 else "%s 교육 — %d일 소요" % [job, days]
			jb.disabled = not can and days > 0
			var job_name: String = job
			jb.pressed.connect(func():
				if GameState.start_training(vv, job_name):
					if int(GameState.TRAINING_JOBS[job_name]) <= 0:
						_add_system_log("%s님이 %s(으)로 전환되었습니다." % [vv.name, job_name], C_CYAN, false)
					else:
						_add_system_log("%s님이 %s 교육을 시작했습니다. (%d일)" % [vv.name, job_name, int(GameState.TRAINING_JOBS[job_name])], C_CYAN, false)
					_refresh_training_popup()
			)
			row.add_child(jb)

func _show_item_popup(iname: String, info: Dictionary) -> void:
	if item_popup == null:
		_build_item_popup()
	item_popup_title.text = iname
	if info.has("icon") and ResourceLoader.exists(info.icon):
		item_popup_icon.texture = load(info.icon)
	item_popup_desc.text = info.get("desc", "")
	item_popup.visible = true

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
	item_detail.text = "[" + iname + "] " + info.get("desc", "").split(".")[0] + "."
	_show_item_popup(iname, info)

var endday_hint: PanelContainer = null

func _on_endday_pressed() -> void:
	if _day_work_done():
		if endday_hint != null:
			endday_hint.visible = false
		explore_pending_endday = true
		_open_exploration()
		return
	# 미완료 — 사유를 버튼 위에 표시 (모바일은 툴팁이 없으므로)
	if endday_hint == null:
		endday_hint = PanelContainer.new()
		endday_hint.custom_minimum_size = Vector2(280, 0)
		endday_hint.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		endday_hint.offset_left = -460
		endday_hint.offset_right = -20
		endday_hint.offset_top = -170
		endday_hint.offset_bottom = -86
		endday_hint.z_index = Z_HINT
		endday_hint.add_theme_stylebox_override("panel", _pixel_style(Color(0.08, 0.1, 0.1, 0.97), C_AMBER))
		var lbl := Label.new()
		lbl.name = "hint_label"
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.add_theme_font_override("font", font_regular)
		lbl.add_theme_font_size_override("font_size", FONT_MD)
		lbl.add_theme_color_override("font_color", C_YELLOW)
		endday_hint.add_child(lbl)
		add_child(endday_hint)
	var lbl2: Label = endday_hint.get_node("hint_label")
	lbl2.text = _endday_tooltip()
	endday_hint.visible = true
	get_tree().create_timer(3.5).timeout.connect(func():
		if endday_hint != null:
			endday_hint.visible = false
	)

func _day_work_done() -> bool:
	# 검문소 일과(방문자 전원 처리) + 미처리 발현 주민 없음
	if GameState.visitors_done < GameState.visitors_total:
		return false
	return not GameState.accepted.any(func(v): return v.get("manifested", false))

func _endday_tooltip() -> String:
	if _day_work_done():
		return "오늘의 일정을 마치고 다음 날로 넘어갑니다"
	var todo: Array = []
	var left: int = GameState.visitors_total - GameState.visitors_done
	if left > 0:
		todo.append("생존자 심사 %d명 남음" % left)
	var manifested: int = GameState.accepted.filter(func(v): return v.get("manifested", false)).size()
	if manifested > 0:
		todo.append("증상 발현 주민 %d명 격리·퇴출 필요" % manifested)
	return "아직 할 일:
• " + "
• ".join(todo)

func _check_resource_risk() -> void:
	# 고갈 위험 사전 경고 — 같은 문구는 같은 날 중복 등록되지 않음
	if GameState.ingredients <= 7:
		_add_system_log("고갈 위험 — 식재료가 7개 이하입니다. 농부가 하루 2개씩 생산합니다.", Color(0.95, 0.75, 0.4), false)
	if GameState.food <= 10:
		_add_system_log("고갈 위험 — 식량이 10개 이하입니다. 요리사는 식재료 1개를 식량 4개로 조리합니다.", Color(0.95, 0.75, 0.4), false)
	if GameState.med_supplies <= 10:
		_add_system_log("고갈 위험 — 의료물품이 10개 이하입니다. 간호사가 하루 3개씩 생산합니다.", Color(0.95, 0.75, 0.4), false)

func _refresh_day() -> void:
	day_label.text = "%d일차  ·  생존자 %d/%d" % [GameState.day, mini(GameState.visitors_done + 1, GameState.visitors_total), GameState.visitors_total]
	var left := maxi(0, GameState.deadline_days() - GameState.day)
	deadline_label.text = "D-%d" % left
	deadline_label.add_theme_color_override("font_color", Color(0.95, 0.45, 0.4) if left <= 20 else C_AMBER)
	cure_bar.value = GameState.cure_progress
	res_labels["res-cure"].text = "%.1f%%" % GameState.cure_progress
	res_labels["res-food"].text = str(GameState.food)
	res_labels["res-ingredient"].text = str(GameState.ingredients)
	res_labels["res-medsupply"].text = str(GameState.med_supplies)
	if GameState.construction_active:
		var bname: String = GameState.building_label(GameState.construction_target)
		cons_label.text = "확장 공사 진행 중: %s  %d/%d  ·  노동자 %d명" % [bname, GameState.construction_progress, GameState.construction_cost(), GameState.effective_laborers()]
		cons_label.visible = true
	else:
		cons_label.visible = false
	_check_resource_risk()
	accept_button.disabled = GameState.decision_made or GameState.accepted.size() >= GameState.resident_capacity()
	quarantine_button.disabled = GameState.decision_made or GameState.quarantined.size() >= GameState.quarantine_capacity()
	endday_button.modulate = Color(1, 1, 1) if _day_work_done() else Color(0.42, 0.45, 0.42)
	endday_button.tooltip_text = _endday_tooltip()
	for tb in tool_buttons:
		tb.disabled = GameState.decision_made or GameState.med_supplies <= 0 or tb.get_meta("tool") in GameState.tools_used

func _announce_day() -> void:
	notifications.clear()
	if GameState.last_day_report != "":
		notifications.append({"day": GameState.day, "text": "자원 보고 — " + GameState.last_day_report, "color": C_TEXT_SOFT, "cat": "정보"})
	_refresh_notif_button()
	_add_system_log("— %d일차 —" % GameState.day, Color(0.95, 0.85, 0.4))
	if GameState.bunker_upgraded_today:
		_add_system_log("벙커 확장 공사 완료 — 수용 용량이 %d명으로 늘었습니다." % GameState.capacity(), C_CYAN, false)
	if GameState.training_upgraded_today:
		_add_system_log("교육 시설 확장 공사 완료 — 훈련 정원이 %d명으로 늘었습니다." % GameState.training_capacity(), C_CYAN, false)
	for line in GameState.day_report:
		var report_color: Color = C_CYAN if "교육을 마쳤습니다" in line else (C_RED_SOFT if "증상" in line else Color(0.95, 0.75, 0.5))
		_add_system_log(line, report_color, false)
	_add_system_log("오늘은 %d명의 생존자가 찾아왔습니다." % GameState.visitors_total, Color(0.8, 0.95, 0.8))

var outbreak_popup: PanelContainer = null
var outbreak_list: VBoxContainer = null

func _in_accepted(v: Dictionary) -> bool:
	return GameState.accepted.any(func(a): return a.uid == v.uid)

func _build_outbreak_popup() -> void:
	outbreak_popup = PanelContainer.new()
	outbreak_popup.position = Vector2(430, 110)
	outbreak_popup.size = Vector2(700, 640)
	outbreak_popup.visible = false
	outbreak_popup.z_index = Z_POPUP_TOP
	outbreak_popup.add_theme_stylebox_override("panel", _pixel_style(Color(0.1, 0.08, 0.08, 0.97), Color(0.85, 0.45, 0.4)))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	outbreak_popup.add_child(vb)
	_title_bar(vb, "감염 발생 — 접촉자를 어떻게 할까요?", func(): outbreak_popup.visible = false, C_RED)
	_register_outside_close(outbreak_popup)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(scroll)
	outbreak_list = VBoxContainer.new()
	outbreak_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	outbreak_list.add_theme_constant_override("separation", 6)
	scroll.add_child(outbreak_list)
	_register_touch_scroll(scroll, outbreak_popup)
	add_child(outbreak_popup)

func _outbreak_row(v: Dictionary, note: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var info := Label.new()
	var tag := ""
	var tag_color := C_TEXT_SOFT
	if v.get("manifested", false):
		tag = "증상 발현"
		tag_color = C_RED
	info.text = "%s   %d세   %s%s%s" % [v.name, v.age, v.job, "   [" + tag + "]" if tag != "" else "", "   — " + note if note != "" else ""]
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_font_override("font", font_regular)
	info.add_theme_font_size_override("font_size", FONT_MD)
	info.add_theme_color_override("font_color", tag_color)
	row.add_child(info)
	var uid: int = int(v.get("uid", -1))
	var iso := _make_chip_button("격리")
	iso.custom_minimum_size = Vector2(84, 44)
	iso.disabled = GameState.quarantined.size() >= GameState.quarantine_capacity()
	iso.pressed.connect(func():
		var target: Dictionary = {}
		for a in GameState.accepted:
			if int(a.get("uid", -2)) == uid:
				target = a
				break
		if not target.is_empty() and GameState.isolate_resident(target):
			_refresh_outbreak_popup()
			_refresh_day()
	)
	row.add_child(iso)
	var exp := _make_chip_button("퇴출", C_RED)
	exp.custom_minimum_size = Vector2(84, 44)
	exp.pressed.connect(func():
		var target: Dictionary = {}
		for a in GameState.accepted:
			if int(a.get("uid", -2)) == uid:
				target = a
				break
		if not target.is_empty():
			GameState.expel_resident(target)
			_refresh_outbreak_popup()
			_refresh_day()
	)
	row.add_child(exp)
	return row

func _refresh_outbreak_popup() -> void:
	if outbreak_popup == null:
		_build_outbreak_popup()
	for child in outbreak_list.get_children():
		outbreak_list.remove_child(child)
		child.queue_free()
	for m in GameState.newly_manifested:
		# 발현자를 먼저 처리해도 접촉자는 남겨야 함 — 섹션을 통째로 건너뛰지 않고 행 단위로 걸러낸다
		var contacts: Array = m.get("contacts", []).filter(func(u): return _in_accepted(u))
		var m_active: bool = _in_accepted(m)
		if not m_active and contacts.is_empty():
			continue
		var head := Label.new()
		head.text = "%s — 벙커 수용 이후 총 %d명의 접촉자를 추려냈습니다." % [m.name, contacts.size()]
		head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		head.add_theme_font_override("font", font_bold)
		head.add_theme_font_size_override("font_size", FONT_LG)
		head.add_theme_color_override("font_color", Color(1.0, 0.8, 0.6))
		outbreak_list.add_child(head)
		if m_active:
			outbreak_list.add_child(_outbreak_row(m, "발현자"))
		for u in contacts:
			outbreak_list.add_child(_outbreak_row(u, "접촉자"))
		var sep := HSeparator.new()
		outbreak_list.add_child(sep)

func _show_outbreak_popup() -> void:
	_refresh_outbreak_popup()
	outbreak_popup.visible = true

# ===== 랜덤 사건 팝업 =====
var event_popup: PanelContainer = null
var event_title_label: Label = null
var event_body_label: Label = null
var event_choices_box: VBoxContainer = null
var event_choice_done := false

func _build_event_popup() -> void:
	event_popup = PanelContainer.new()
	event_popup.position = Vector2(330, 70)
	event_popup.size = Vector2(940, 760)
	event_popup.visible = false
	event_popup.z_index = Z_POPUP_TOP
	event_popup.add_theme_stylebox_override("panel", _pixel_style(Color(0.08, 0.1, 0.1, 0.97), C_BORDER))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	event_popup.add_child(vb)
	event_title_label = _title_bar(vb, "사건", Callable(), C_AMBER)
	var img := TextureRect.new()
	img.texture = load("res://assets/events/event-bunker.webp")
	img.custom_minimum_size = Vector2(0, 340)
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	vb.add_child(img)
	event_body_label = Label.new()
	event_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	event_body_label.add_theme_font_override("font", font_regular)
	event_body_label.add_theme_font_size_override("font_size", FONT_LG)
	event_body_label.add_theme_color_override("font_color", C_TEXT_SOFT)
	vb.add_child(event_body_label)
	event_choices_box = VBoxContainer.new()
	event_choices_box.add_theme_constant_override("separation", 8)
	vb.add_child(event_choices_box)
	add_child(event_popup)

func _show_event_popup() -> void:
	if GameState.pending_event.is_empty():
		return
	if event_popup == null:
		_build_event_popup()
	event_choice_done = false
	event_title_label.text = String(GameState.pending_event.get("title", "사건"))
	event_body_label.text = String(GameState.pending_event.get("body", ""))
	for child in event_choices_box.get_children():
		event_choices_box.remove_child(child)
		child.queue_free()
	var choices: Array = GameState.pending_event.get("choices", [])
	for i in range(choices.size()):
		var ci: int = i
		var c: Dictionary = choices[i]
		var btn := _make_chip_button(String(c.get("label", "선택")))
		btn.custom_minimum_size = Vector2(0, 52)
		btn.add_theme_font_size_override("font_size", FONT_LG)
		btn.pressed.connect(func(): _on_event_choice(ci))
		event_choices_box.add_child(btn)
	event_popup.visible = true
	move_child(event_popup, get_child_count() - 1)

func _on_event_choice(idx: int) -> void:
	if event_choice_done:
		return
	event_choice_done = true
	var result: String = GameState.apply_event_choice(idx)
	event_body_label.text = result
	for child in event_choices_box.get_children():
		event_choices_box.remove_child(child)
		child.queue_free()
	var ok := _make_chip_button("확인")
	ok.custom_minimum_size = Vector2(0, 52)
	ok.add_theme_font_size_override("font_size", FONT_LG)
	ok.pressed.connect(func():
		event_popup.visible = false
		_refresh_day()
	)
	event_choices_box.add_child(ok)
	_refresh_day()
	_add_system_log(result, C_AMBER, false)


func _portrait_with_symptoms(base_path: String, symptoms: Array) -> String:
	var suffix := ""
	if "fever" in symptoms:
		suffix = "fever"
	elif "sweating" in symptoms:
		suffix = "sweat"
	elif "fatigue" in symptoms or "dehydration" in symptoms:
		suffix = "pale"
	if suffix == "":
		return base_path
	var vp: String = base_path.replace(".png", "-%s.png" % suffix)
	return vp if ResourceLoader.exists(vp) else base_path

func _load_visitor() -> void:
	_refresh_day()
	var v: Dictionary = GameState.public_visitor()
	portrait.texture = load(_portrait_with_symptoms(v.portrait, GameState.visitor.get("symptoms", [])))
	measure_results = []
	_refresh_osd()
	var d: Dictionary = GameState.public_disease()
	var transmission: String = d.transmission if GameState.disease_field_unlocked("transmission") else "미확인"
	var incubation: String = d.incubationDays if GameState.disease_field_unlocked("incubationDays") else "미확인"
	var test_limit: String = d.testLimit if GameState.disease_field_unlocked("testLimit") else "검사 한계: 미확인"
	disease_info.text = "증상: %s\n전염경로: %s\n잠복기: %s\n%s" % [d.mainSymptoms, transmission, incubation, test_limit]
	var items: Array = GameState.visitor.get("items", [])
	_refresh_items(GameState.visitor.get("items", []))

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
	var style := StyleBoxTexture.new()
	if is_player:
		style.texture = load("res://assets/ui/bubble-player.png")
		style.texture_margin_left = 40
		style.texture_margin_right = 65
		style.texture_margin_top = 30
		style.texture_margin_bottom = 40
		style.content_margin_left = 68
		style.content_margin_right = 44
		style.content_margin_top = 32
		style.content_margin_bottom = 40
	else:
		style.texture = load("res://assets/ui/bubble-survivor.png")
		style.texture_margin_left = 55
		style.texture_margin_right = 40
		style.texture_margin_top = 55
		style.texture_margin_bottom = 35
		style.content_margin_left = 62
		style.content_margin_right = 44
		style.content_margin_top = 34
		style.content_margin_bottom = 40
	panel.add_theme_stylebox_override("panel", style)
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(440, 0)
	label.add_theme_font_override("font", font_large)
	label.add_theme_font_size_override("font_size", 18)
	label.add_theme_color_override("font_color", Color(0.90, 0.97, 0.94) if is_player else Color(0.96, 0.93, 0.84))
	panel.add_child(label)
	row.add_child(panel)
	var rpad := Control.new()
	rpad.custom_minimum_size = Vector2(14, 0)
	row.add_child(rpad)
	await get_tree().process_frame
	chat_scroll.scroll_vertical = chat_scroll.get_v_scroll_bar().max_value

func _refresh_osd() -> void:
	var v: Dictionary = GameState.public_visitor()
	var text := "이름  %s\n나이  %d세\n직업  %s\n\n인상\n%s" % [v.name, v.age, v.jobClaim, v.impression]
	if measure_results.size() > 0:
		text += "\n\n- 측정 -\n" + "\n".join(measure_results)
	osd_right.text = text

func _on_measure(tool: String) -> void:
	if GameState.decision_made or GameState.med_supplies <= 0:
		return
	var result: String = GameState.measure(tool)
	if result != "":
		measure_results.append(result)
		_refresh_osd()
		_refresh_day()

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

func _on_decision(choice: String) -> void:
	if GameState.decision_made:
		return
	GameState.decision_made = true
	var day_over: bool = GameState.complete_visitor()
	GameState.judge(choice)
	if day_over:
		_show_next_button(true)
	else:
		_on_next_visitor(false)

func _on_quarantine_pressed() -> void:
	if GameState.decision_made:
		return
	if room_popup != null and room_popup.visible:
		room_popup.visible = false
		return
	_build_room_picker()

func _build_room_picker() -> void:
	if room_popup != null:
		room_popup.queue_free()
	room_popup = PanelContainer.new()
	_register_outside_close(room_popup)
	room_popup.position = Vector2(1200, 640)
	room_popup.custom_minimum_size = Vector2(380, 0)
	room_popup.z_index = Z_POPUP
	room_popup.add_theme_stylebox_override("panel", _pixel_style(Color(0.08, 0.1, 0.1, 0.97), Color(0.7, 0.65, 0.4)))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	room_popup.add_child(vb)
	var title := Label.new()
	title.text = "어느 격리실로 보낼까?"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", font_bold)
	title.add_theme_font_size_override("font_size", FONT_LG)
	title.add_theme_color_override("font_color", C_YELLOW)
	vb.add_child(title)
	var room_names := ["A", "B", "C", "D", "E", "F"]
	for i in range(GameState.qroom_count()):
		var occ: int = GameState.qroom_occupants(i).size()
		var contaminated: bool = GameState.is_room_contaminated(i)
		var leaking := GameState.leak_active and GameState.leak_target == "qroom" and GameState.leak_room == i
		var btn := _make_chip_button("%s실   %d/2%s" % [room_names[i], occ, "   ※ 누수 — 수리 필요" if leaking else ("   ※ 오염됨 — 방역 필요" if contaminated else "")])
		btn.custom_minimum_size = Vector2(0, 44)
		btn.disabled = occ >= 2 or contaminated or leaking
		var idx := i
		btn.pressed.connect(func(): _on_room_chosen(idx))
		vb.add_child(btn)
	add_child(room_popup)

func _on_room_chosen(idx: int) -> void:
	room_popup.visible = false
	if GameState.decision_made:
		return
	GameState.decision_made = true
	var day_over: bool = GameState.complete_visitor()
	GameState.quarantine_visitor(idx)
	# 감염 증상 보유자는 격리 즉시 발현 확정이라 밤 정산 보고를 타지 않는다 — 여기서 직접 알림 (일반 질환은 manifested가 서지 않음)
	var qv: Dictionary = GameState.quarantined[-1] if not GameState.quarantined.is_empty() else {}
	if not qv.is_empty() and qv.get("manifested", false) and not qv.get("symptoms", []).is_empty():
		var room_names := ["A", "B", "C", "D", "E", "F"]
		var labels: Array = []
		for id in qv.symptoms:
			labels.append(GameState.symptom_label(id))
		_add_system_log("격리 %s실: %s에게 증상이 나타나 있습니다 (%s). 해당 실은 오염되었으니 완전히 비운 뒤 방역하십시오 (의료물품 2 소모)" % [room_names[qv.get("qroom", 0)], qv.name, ", ".join(labels)], C_RED_SOFT, false)
	if day_over:
		_show_next_button(true)
	else:
		_on_next_visitor(false)

func _build_ck_closed() -> void:
	ck_closed = Control.new()
	ck_closed.set_anchors_preset(Control.PRESET_FULL_RECT)
	ck_closed.z_index = Z_BASE
	ck_closed.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var exit_btn := _make_button("나가기", font_bold, 18)
	exit_btn.icon = load("res://assets/icons/exit.png")
	exit_btn.add_theme_constant_override("h_separation", 6)
	exit_btn.custom_minimum_size = Vector2(220, 60)
	exit_btn.position = Vector2(1360, 824)
	exit_btn.pressed.connect(func(): _set_base_view(true))
	ck_closed.add_child(exit_btn)
	ck_closed.visible = false
	add_child(ck_closed)

func _show_ck_closed() -> void:
	if ck_closed == null:
		_build_ck_closed()
	# 방문자 전원 처리 완료 — 도착 알림은 자동 소멸
	notifications = notifications.filter(func(n): return not ("생존자가 찾아왔습니다" in String(n.text)))
	_refresh_notif_button()
	if notif_popup != null and notif_popup.visible:
		_refresh_notif_popup()
	ck_closed.visible = true
	accept_button.visible = false
	quarantine_button.visible = false
	expel_button.visible = false
	for child in chat_log.get_children():
		child.queue_free()
	_add_system_log("— 오늘의 방문자 심사가 모두 끝났습니다 —", Color(0.95, 0.85, 0.4))
	portrait.visible = false
	osd_right.visible = false
	dis_title.visible = false
	disease_info.visible = false
	items_title.visible = false
	item_detail.visible = false
	for slot in item_slots:
		slot.visible = false

func _hide_ck_closed() -> void:
	if ck_closed != null:
		ck_closed.visible = false
	accept_button.visible = true
	quarantine_button.visible = true
	expel_button.visible = true
	portrait.visible = true
	osd_right.visible = true
	dis_title.visible = true
	disease_info.visible = true
	items_title.visible = true
	item_detail.visible = true

func _show_next_button(day_over: bool) -> void:
	accept_button.disabled = true
	expel_button.disabled = true
	quarantine_button.disabled = true
	_refresh_day()
	if day_over:
		_show_ck_closed()
		return
	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chat_log.add_child(btn_row)
	var next_btn := _make_button("하루 종료" if day_over else "다음 생존자", font_bold, 15)
	next_btn.custom_minimum_size = Vector2(220, 44)
	next_btn.pressed.connect(_on_next_visitor.bind(day_over))
	btn_row.add_child(next_btn)
	await get_tree().process_frame
	chat_scroll.scroll_vertical = chat_scroll.get_v_scroll_bar().max_value

func _refresh_notif_button() -> void:
	if notif_button == null:
		return
	var important := notifications.filter(func(n): return n.get("cat", "정보") == "중요").size()
	notif_button.text = "알림"
	if notif_badge != null:
		notif_badge.visible = important > 0
		notif_badge.text = str(important)

func _on_notif_toggle() -> void:
	if notif_popup == null:
		_build_notif_popup()
	if not notif_popup.visible:
		_refresh_notif_popup()
	notif_popup.visible = not notif_popup.visible
	if notif_backdrop != null:
		notif_backdrop.visible = notif_popup.visible
		move_child(notif_backdrop, get_child_count() - 2)
		move_child(notif_popup, get_child_count() - 1)
	if notif_popup.visible:
		notif_unread = 0
	_refresh_notif_button()

var notif_backdrop: Button = null

func _build_notif_popup() -> void:
	# 바깥 클릭 닫기용 투명 백드롭 — 팝업 아래 레이어
	notif_backdrop = Button.new()
	notif_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	notif_backdrop.flat = true
	notif_backdrop.modulate.a = 0.0
	notif_backdrop.visible = false
	notif_backdrop.z_index = Z_DROPDOWN_BACK
	notif_backdrop.pressed.connect(func():
		notif_popup.visible = false
		notif_backdrop.visible = false
		_refresh_notif_button()
	)
	add_child(notif_backdrop)
	notif_popup = PanelContainer.new()
	notif_popup.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	notif_popup.offset_left = -460
	notif_popup.offset_right = -10
	notif_popup.offset_top = 92
	notif_popup.offset_bottom = 580
	notif_popup.visible = false
	notif_popup.z_index = Z_DROPDOWN
	notif_popup.add_theme_stylebox_override("panel", _pixel_style(Color(0.08, 0.1, 0.1, 0.97), C_BORDER))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	notif_popup.add_child(vb)
	# 제목 줄 — 초록 박스 없이 텍스트만, 아래 구분선으로 리스트와 분리
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	vb.add_child(top)
	var tled := Label.new()
	tled.text = "●"
	tled.add_theme_font_override("font", font_regular)
	tled.add_theme_font_size_override("font_size", FONT_SM)
	tled.add_theme_color_override("font_color", C_ACCENT)
	tled.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(tled)
	var ntitle := Label.new()
	ntitle.text = "알림"
	ntitle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ntitle.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ntitle.add_theme_font_override("font", font_bold)
	ntitle.add_theme_font_size_override("font_size", FONT_TITLE)
	ntitle.add_theme_color_override("font_color", C_TEXT_BRIGHT)
	top.add_child(ntitle)
	var nclose := _make_chip_button("X 닫기")
	nclose.custom_minimum_size = Vector2(90, 40)
	nclose.pressed.connect(func():
		notif_popup.visible = false
		notif_backdrop.visible = false
		_refresh_notif_button()
	)
	top.add_child(nclose)
	var divider := ColorRect.new()
	divider.color = C_ACCENT
	divider.custom_minimum_size = Vector2(0, 2)
	divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(divider)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(scroll)
	notif_list = VBoxContainer.new()
	notif_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	notif_list.add_theme_constant_override("separation", 8)
	scroll.add_child(notif_list)
	_register_touch_scroll(scroll, notif_popup)
	add_child(notif_popup)

func _refresh_notif_popup() -> void:
	for child in notif_list.get_children():
		child.queue_free()
	if notifications.is_empty():
		var empty := Label.new()
		# 빈 상태 — 터미널 수신 대기 느낌의 카드
		var spacer := Control.new()
		spacer.custom_minimum_size = Vector2(0, 40)
		notif_list.add_child(spacer)
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _pixel_style(Color(0.1, 0.13, 0.12, 0.6), Color(0.35, 0.5, 0.4, 0.7)))
		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 8)
		card.add_child(cv)
		var pad_top := Control.new()
		pad_top.custom_minimum_size = Vector2(0, 6)
		cv.add_child(pad_top)
		var head := Label.new()
		head.text = "— 수신 대기 중 —"
		head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		head.add_theme_font_override("font", font_regular)
		head.add_theme_font_size_override("font_size", FONT_SM)
		head.add_theme_color_override("font_color", Color(C_DIM, 0.8))
		cv.add_child(head)
		empty.text = "아직 알림이 없습니다."
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty.add_theme_font_override("font", font_regular)
		empty.add_theme_font_size_override("font_size", FONT_LG)
		empty.add_theme_color_override("font_color", C_TEXT_SOFT)
		cv.add_child(empty)
		var sub := Label.new()
		sub.text = "새 보고가 도착하면 여기에 표시됩니다"
		sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sub.add_theme_font_override("font", font_regular)
		sub.add_theme_font_size_override("font_size", FONT_XS)
		sub.add_theme_color_override("font_color", Color(C_DIM, 0.75))
		cv.add_child(sub)
		var pad_bottom := Control.new()
		pad_bottom.custom_minimum_size = Vector2(0, 6)
		cv.add_child(pad_bottom)
		notif_list.add_child(card)
		return
	# 모바일 알림 스타일 — 등급 순(중요→경고→정보), 같은 등급 안에선 최신부터; 카드 하나당 알림 하나
	var sorted := notifications.duplicate()
	sorted.reverse()
	sorted.sort_custom(func(a, b):
		var order := { "중요": 0, "경고": 1, "정보": 2 }
		return order.get(a.get("cat", "정보"), 2) < order.get(b.get("cat", "정보"), 2))
	for i in range(sorted.size()):
		var n: Dictionary = sorted[i]
		var important: bool = n.get("cat", "정보") == "중요"
		var card := PanelContainer.new()
		var cs := StyleBoxFlat.new()
		# 중요 알림은 붉은 띠 — 어두운 붉은 배경 + 굵은 빨간 강조선
		cs.bg_color = Color(0.32, 0.09, 0.08, 1.0) if important else Color(0.13, 0.17, 0.15, 1.0)
		cs.set_corner_radius_all(7)
		cs.content_margin_left = 12
		cs.content_margin_right = 12
		cs.content_margin_top = 9
		cs.content_margin_bottom = 9
		# 왼쪽 강조선 — 중요는 빨강 고정, 경고는 주황, 정보는 회녹색
		var cat: String = n.get("cat", "정보")
		cs.border_color = C_RED_SOFT if important else (C_AMBER if cat == "경고" else Color(0.5, 0.55, 0.35))
		cs.border_width_left = 5 if important else 3
		card.add_theme_stylebox_override("panel", cs)
		notif_list.add_child(card)
		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 2)
		card.add_child(cv)
		var head_text: String = n.get("caption", "")
		if head_text == "":
			head_text = cat
		if head_text != "정보":
			var tag := Label.new()
			tag.text = head_text
			tag.add_theme_font_override("font", font_bold)
			tag.add_theme_font_size_override("font_size", FONT_XS)
			tag.add_theme_color_override("font_color", C_RED_SOFT if cat == "중요" else (C_AMBER if cat == "경고" else Color(0.5, 0.55, 0.35)))
			cv.add_child(tag)
		var item := Label.new()
		item.text = n.text
		item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		item.add_theme_font_override("font", font_regular)
		item.add_theme_font_size_override("font_size", FONT_LG)
		item.add_theme_color_override("font_color", Color(0.85, 0.92, 0.85))
		cv.add_child(item)

func _clear_notifications_for(v: Dictionary) -> void:
	# 주민을 격리/퇴출로 처리하면 그 주민의 증상 알림은 자동 소멸
	var before: int = notifications.size()
	notifications = notifications.filter(func(n): return not (String(n.text).contains(v.name) and "증상" in String(n.text)))
	if notifications.size() != before:
		_refresh_notif_button()
		if notif_popup != null and notif_popup.visible:
			_refresh_notif_popup()

func _add_system_log(text: String, color: Color, in_chat: bool = true, force_cat: String = "", caption: String = "") -> void:
	if in_chat:
		var wrap := MarginContainer.new()
		wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		wrap.add_theme_constant_override("margin_top", 16)
		wrap.add_theme_constant_override("margin_bottom", 14)
		chat_log.add_child(wrap)
		var row := HBoxContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		wrap.add_child(row)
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
		label.add_theme_font_size_override("font_size", FONT_NOTIF)
		label.add_theme_color_override("font_color", color)
		panel.add_child(label)
		row.add_child(panel)
		var rpad := Control.new()
		rpad.custom_minimum_size = Vector2(14, 0)
		row.add_child(rpad)
		await get_tree().process_frame
		chat_scroll.scroll_vertical = chat_scroll.get_v_scroll_bar().max_value
	# 알림 기록 — 드롭다운이 닫혀 있으면 미확인 카운트 증가
	var body := text
	var cap := caption
	if cap == "" and " — " in text:
		var parts := text.split(" — ", true, 1)
		cap = parts[0]
		body = parts[1]
	if text.begins_with("— ") or notifications.any(func(n): return n.text == body and n.day == GameState.day):
		return
	# 카테고리: 아사는 경고(이미 벌어진 일), 증상 발현·감염 가능성 등 행동 필요한 건 중요
	var cat := force_cat
	if cat == "":
		cat = "정보"
		if "아사" in text:
			cat = "경고"
		elif "증상" in text or "찾아왔습니다" in text or "식량 부족" in text or "고갈 위험" in text or "감염되었을 가능성" in text:
			cat = "중요"
	notifications.append({"day": GameState.day, "cat": cat, "caption": cap, "text": body})
	if notifications.size() > 60:
		notifications.pop_front()
	if notif_popup == null or not notif_popup.visible:
		notif_unread += 1
		_refresh_notif_button()

func _show_game_over() -> void:
	var overlay := ColorRect.new()
	overlay.color = Color(0, 0, 0, 0.92)
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.z_index = Z_OVERLAY
	add_child(overlay)
	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_CENTER)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 30)
	overlay.add_child(vb)
	vb.position = Vector2(400, 330)
	vb.size = Vector2(800, 240)
	var title := Label.new()
	title.text = "%d일이 지났습니다" % GameState.deadline_days()
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", font_large)
	title.add_theme_font_size_override("font_size", FONT_BIG)
	title.add_theme_color_override("font_color", Color(0.95, 0.4, 0.35))
	vb.add_child(title)
	var body := Label.new()
	body.text = "치료제 개발은 완료되지 못했습니다.\nZERONA-19는 돌연변이를 일으켰고, 인류는 멸망했습니다.\n\n치료제 개발 %.1f%%   수용자 %d명" % [GameState.cure_progress, GameState.accepted.size()]
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_font_override("font", font_regular)
	body.add_theme_font_size_override("font_size", 18)
	body.add_theme_color_override("font_color", Color(0.8, 0.85, 0.78))
	vb.add_child(body)
	var retry := _make_button("처음부터 다시", font_bold, 17)
	retry.custom_minimum_size = Vector2(220, 52)
	retry.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	retry.pressed.connect(func():
		GameState.start_new_game()
		get_tree().change_scene_to_file("res://scenes/title.tscn")
	)
	vb.add_child(retry)

func _show_victory() -> void:
	GameState.record_clear()
	var overlay := ColorRect.new()
	overlay.color = Color(0.02, 0.04, 0.03, 0.97)
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.z_index = Z_OVERLAY
	add_child(overlay)
	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_CENTER)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 30)
	overlay.add_child(vb)
	vb.position = Vector2(400, 300)
	vb.size = Vector2(800, 300)
	var title := Label.new()
	title.text = "치료제 개발 완료"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", font_large)
	title.add_theme_font_size_override("font_size", FONT_BIG)
	title.add_theme_color_override("font_color", C_TEXT)
	vb.add_child(title)
	var unlock_text := ""
	if GameState.difficulty < 5:
		unlock_text = "
난이도 %d. %s 해금 — 타이틀에서 선택할 수 있습니다" % [GameState.difficulty + 1, GameState.DIFFICULTIES[GameState.difficulty + 1].dname]
	var body := Label.new()
	body.text = "%d일 만에 치료제가 완성되었습니다.\n벙커의 생존자들은 치료제를 들고 바깥 세상으로 나갑니다.\n\n난이도: %s   수용자 %d명%s" % [
		GameState.day, GameState.diff().dname, GameState.accepted.size(), unlock_text]
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_font_override("font", font_regular)
	body.add_theme_font_size_override("font_size", 18)
	body.add_theme_color_override("font_color", Color(0.8, 0.85, 0.78))
	vb.add_child(body)
	var retry := _make_button("타이틀로", font_bold, 17)
	retry.custom_minimum_size = Vector2(220, 52)
	retry.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	retry.pressed.connect(func():
		GameState.start_new_game()
		get_tree().change_scene_to_file("res://scenes/title.tscn")
	)
	vb.add_child(retry)

var fade_rect: ColorRect = null

# ── 날짜 넘김 연출: 완전 검은 화면 위 터미널 타자 ─────────────────────────────
var day_overlay: Control = null
var day_black_rect: ColorRect = null
var day_line: Control = null
var day_text: Label = null
var day_cursor: Label = null
var day_label_pulse: Tween = null
var day_type_players: Array[AudioStreamPlayer] = []
var day_type_next := 0

func _ensure_day_overlay() -> void:
	if day_overlay != null and is_instance_valid(day_overlay):
		return
	day_overlay = Control.new()
	day_overlay.name = "dayOverlay"
	day_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	day_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	day_overlay.z_index = Z_CUTSCENE
	day_overlay.visible = false
	add_child(day_overlay)

	# 완전 검은 화면 — 판넬·틴트·태그 없이 검정만 남긴다
	day_black_rect = ColorRect.new()
	day_black_rect.color = Color(0, 0, 0, 0)
	day_black_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	day_black_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	day_overlay.add_child(day_black_rect)

	# 화면 중앙에서 시작해 한 글자씩 자라는 터미널 한 줄 (글자 + 커서)
	day_line = Control.new()
	day_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	day_overlay.add_child(day_line)

	day_text = Label.new()
	day_text.text = ""
	day_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	day_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	day_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	day_text.add_theme_font_override("font", font_large)
	day_text.add_theme_font_size_override("font_size", FONT_CUTSCENE)
	day_text.add_theme_color_override("font_color", DAY_TYPE_COLOR)
	day_line.add_child(day_text)

	day_cursor = Label.new()
	day_cursor.text = DAY_CURSOR_CH
	day_cursor.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	day_cursor.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	day_cursor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	day_cursor.add_theme_font_override("font", font_large)
	day_cursor.add_theme_font_size_override("font_size", FONT_CUTSCENE)
	day_cursor.add_theme_color_override("font_color", DAY_TYPE_COLOR)
	day_line.add_child(day_cursor)

func _day_text_width(s: String) -> float:
	return font_large.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_CUTSCENE).x

# 지금 찍힌 글자 + 커서 폭을 재서 줄 전체가 화면 중앙에 오도록 놓는다
func _layout_day_line() -> void:
	if day_line == null:
		return
	var area := size
	if area.x <= 1.0:
		area = get_viewport_rect().size
	var line_h := font_large.get_height(FONT_CUTSCENE)
	var tw := _day_text_width(day_text.text)
	var cw := _day_text_width(DAY_CURSOR_CH)
	day_line.size = Vector2(tw + cw, line_h)
	day_line.position = Vector2((area.x - day_line.size.x) * 0.5, (area.y - line_h) * 0.5)
	day_text.position = Vector2.ZERO
	day_text.size = Vector2(maxf(tw, 1.0), line_h)
	day_cursor.position = Vector2(tw, 0.0)
	day_cursor.size = Vector2(cw, line_h)

func _reset_day_overlay() -> void:
	if day_overlay == null or not is_instance_valid(day_overlay):
		return
	day_overlay.visible = false
	day_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	day_black_rect.color.a = 0.0
	day_text.text = ""
	day_cursor.modulate.a = 1.0
	day_line.modulate.a = 1.0

# 타자 효과음 — 소리가 겹쳐도 끊기지 않게 플레이어 3개를 돌려 쓴다
func _ensure_day_typer() -> void:
	if not day_type_players.is_empty():
		return
	if not ResourceLoader.exists(DAY_SFX_PATH):
		return
	var stream: AudioStream = load(DAY_SFX_PATH)
	if stream == null:
		return
	for i in 3:
		var p := AudioStreamPlayer.new()
		p.stream = stream
		add_child(p)
		day_type_players.append(p)

func _play_type_sfx() -> void:
	if day_type_players.is_empty() or GameState.sfx_volume <= 0.0:
		return
	var p := day_type_players[day_type_next]
	day_type_next = (day_type_next + 1) % day_type_players.size()
	p.volume_db = linear_to_db(DAY_SFX_GAIN * GameState.sfx_volume)
	p.pitch_scale = randf_range(0.95, 1.05)
	p.play(DAY_SFX_OFFSET)

# 커서만 깜빡인다 — 끝나면 켜진 상태로 둔다
func _blink_day_cursor(times: int) -> void:
	for i in times:
		day_cursor.modulate.a = 1.0
		await get_tree().create_timer(DAY_BLINK_ON).timeout
		day_cursor.modulate.a = 0.0
		await get_tree().create_timer(DAY_BLINK_OFF).timeout
	day_cursor.modulate.a = 1.0

# 하루 넘김 연출 전체 (약 4.5~5초) — 호출측에서 await로 기다린다
# first_day: 새 게임 1일차 진입 — 이미 검은 화면에서 시작하고, 날짜를 넘기지 않고 입장 문구를 찍는다
func _play_day_transition(first_day: bool = false) -> void:
	_ensure_day_overlay()
	_ensure_day_typer()
	var route_text := "DAY 1" if first_day else ("DAY %d  →  DAY %d" % [GameState.day, GameState.day + 1])

	day_overlay.visible = true
	day_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	# GUI 픽킹은 트리 순서를 따르므로 입력을 막으려면 항상 맨 위(마지막 자식)로
	move_child(day_overlay, get_child_count() - 1)

	day_text.text = ""
	day_cursor.modulate.a = 1.0
	day_line.modulate.a = 1.0
	_layout_day_line()

	# 1) 완전 검은 화면으로 — 새 게임 1일차는 이미 검정 위에서 시작한다
	if first_day:
		day_black_rect.color.a = 1.0
		if fade_rect != null:
			fade_rect.color.a = 0.0
	else:
		day_black_rect.color.a = 0.0
		var t_in := create_tween()
		t_in.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		t_in.tween_property(day_black_rect, "color:a", 1.0, DAY_FADE_IN)
		await t_in.finished
	_layout_day_line()

	# 2) 글자가 나오기 전에 커서만 2~3번 깜빡인다
	await _blink_day_cursor(DAY_PRE_BLINKS)

	# 3) 한 글자씩 찍는다 — 커서가 끝을 따라가고 줄은 중앙을 유지한다 (공백은 소리 없이)
	var interval := clampf(DAY_TYPE_TOTAL / float(route_text.length()), DAY_TYPE_MIN, DAY_TYPE_MAX)
	for i in route_text.length():
		var ch := route_text.substr(i, 1)
		day_text.text = route_text.substr(0, i + 1)
		_layout_day_line()
		if ch != " ":
			_play_type_sfx()
		await get_tree().create_timer(interval).timeout

	# 4) 완성된 문구를 읽는 동안 커서가 한두 번 더 깜빡인다
	await _blink_day_cursor(DAY_HOLD_BLINKS)
	await get_tree().create_timer(DAY_HOLD_TAIL).timeout

	if not first_day:
		# 5) 암전 상태에서 실제로 날짜를 넘긴다
		GameState.start_next_day()
		# 공사 완료·교육 시설 레벨업이 바로 보이도록 기지 뷰를 다시 그린다
		if base_view != null and base_view.visible:
			_refresh_base_view()

		# 승리 — 연출을 걷고 승리 화면으로 (기존 분기 유지)
		if GameState.cure_progress >= 100.0:
			var t_win := create_tween()
			t_win.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			t_win.tween_property(day_black_rect, "color:a", 0.0, 0.35)
			await t_win.finished
			_reset_day_overlay()
			_show_victory()
			return

		accept_button.disabled = false
		expel_button.disabled = false
		quarantine_button.disabled = false
		for child in chat_log.get_children():
			child.queue_free()
		_load_visitor()
		_announce_day()
		if GameState.newly_manifested.size() > 0:
			_show_outbreak_popup()
		_show_event_popup()
		_show_opening()

	# 6) 검은 화면이 서서히 걷히며 게임 화면으로 전환된다
	# 새로 뜬 팝업이 연출 위로 올라오지 않게 다시 최상단으로
	move_child(day_overlay, get_child_count() - 1)
	_pulse_day_label()
	# 문구는 밝아지기 시작하며 빠르게 사라진다 — 끝까지 남기지 않음
	day_line.modulate.a = 1.0
	var t_text := create_tween()
	t_text.tween_property(day_line, "modulate:a", 0.0, 0.25)
	var t_out := create_tween()
	t_out.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t_out.tween_property(day_black_rect, "color:a", 0.0, DAY_FADE_OUT)
	await t_out.finished
	_reset_day_overlay()

# 상단 HUD 날짜 라벨: 검은 화면이 걷히는 동안 잠깐 확대 + 새벽색 반짝임
func _pulse_day_label() -> void:
	if day_label == null:
		return
	var base: Color = Color(0.85, 0.95, 0.8)
	day_label.pivot_offset = day_label.size * 0.5
	day_label.scale = Vector2.ONE
	day_label.add_theme_color_override("font_color", base)
	if day_label_pulse != null and day_label_pulse.is_valid():
		day_label_pulse.kill()
	day_label_pulse = create_tween()
	day_label_pulse.tween_property(day_label, "scale", Vector2(1.12, 1.12), 0.30).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	day_label_pulse.tween_property(day_label, "scale", Vector2.ONE, 0.90).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var t_color := create_tween()
	t_color.tween_method(
		func(c: Color) -> void: day_label.add_theme_color_override("font_color", c),
		base, DAY_DAWN_TEXT, 0.30)
	t_color.tween_method(
		func(c: Color) -> void: day_label.add_theme_color_override("font_color", c),
		DAY_DAWN_TEXT, base, 0.90)

func _ensure_fade_rect() -> void:
	if fade_rect != null:
		return
	fade_rect = ColorRect.new()
	fade_rect.color = Color(0, 0, 0, 0)
	fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade_rect.z_index = Z_OVERLAY
	add_child(fade_rect)

func _on_next_visitor(day_over: bool = false) -> void:
	if day_over and GameState.accepted.any(func(v): return v.get("manifested", false)):
		_add_system_log("증상이 발현한 주민을 방치한 채 하루를 끝낼 수 없습니다 — 격리하거나 퇴출시키세요.", C_RED_SOFT)
		_show_outbreak_popup()
		return
	if day_over and GameState.day >= GameState.deadline_days():
		_show_game_over()
		return
	_hide_ck_closed()
	# 하루 종료 — 밤→터미널→새벽 연출 (방문자 전환은 기존처럼 빠르게)
	if day_over:
		await _play_day_transition()
		return
	_ensure_fade_rect()
	var t := create_tween()
	t.tween_property(fade_rect, "color:a", 1.0, 0.18)
	await t.finished
	GameState.start_new_visitor()
	accept_button.disabled = false
	expel_button.disabled = false
	quarantine_button.disabled = false
	for child in chat_log.get_children():
		child.queue_free()
	_load_visitor()
	_show_opening()
	var t2 := create_tween()
	t2.tween_property(fade_rect, "color:a", 0.0, 0.35)

func _check_llm_status() -> void:
	if OS.has_feature("web"):
		llm_probe.request("http://127.0.0.1:3000/api/llm-status")
	else:
		llm_probe.request("http://127.0.0.1:8085/v1/models")

func _on_llm_probe_done(result: int, code: int, headers: PackedStringArray, body: PackedByteArray) -> void:
	if OS.has_feature("web") and code == 200:
		var parsed = JSON.parse_string(body.get_string_from_utf8())
		llm_running = parsed is Dictionary and bool(parsed.get("running", false))
	else:
		llm_running = code == 200
	llm_button.text = "서버 끄기" if llm_running else "서버 켜기"

func _on_llm_toggle() -> void:
	if OS.has_feature("web"):
		var action := "stop" if llm_running else "start"
		llm_button.text = "종료 중..." if llm_running else "시작 중..."
		var req := HTTPRequest.new()
		add_child(req)
		req.request_completed.connect(func(_r, _c, _h, _b):
			req.queue_free()
			_check_llm_status())
		req.request("http://127.0.0.1:3000/api/llm-" + action, PackedStringArray(), HTTPClient.METHOD_POST)
		return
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
var _shot_taken := false
var _chat_tested := false
var _autochat_sent := false

func _apply_rain() -> void:
	var want := rain_on or GameState.weather == "rain"
	var nodes := [base_dorm, base_quar, base_train, base_gate, base_dorm_tarp, base_quar_tarp, base_train_tarp]
	if want and base_rain_frames.is_empty():
		for i in range(1, 13):
			base_rain_frames.append(load("res://assets/base/rain/base-rainfx-%d.webp" % i))
			base_raino_frames.append(load("res://assets/base/rain/base-rainfxo-%d.webp" % i))
	if want and rain_player == null:
		rain_player = AudioStreamPlayer.new()
		rain_player.stream = load("res://assets/audio/rain-bgm.mp3")
		rain_player.volume_db = -10.5
		if rain_player.stream is AudioStreamMP3:
			rain_player.stream.loop = true
		add_child(rain_player)
		rain_player.play()
		rain_player.stream_paused = not base_view.visible
	raining_now = want
	if want:
		base_bg_rect.texture = base_rain_frames[base_rain_index]
		base_rain_over.texture = base_raino_frames[base_rain_index]
		base_rain_over.visible = true
		for b in nodes:
			b.modulate = Color(0.80, 0.84, 0.92)
	else:
		base_bg_rect.texture = load("res://assets/base/base-bg-empty.png")
		base_rain_over.visible = false
		for b in nodes:
			b.modulate = Color.WHITE

func _process(delta: float) -> void:
	if raining_now and not base_rain_frames.is_empty() and base_view != null and base_view.visible:
		base_rain_t += delta
		if base_rain_t >= 0.09:
			base_rain_t = 0.0
			base_rain_index = (base_rain_index + 1) % base_rain_frames.size()
			base_bg_rect.texture = base_rain_frames[base_rain_index]
			if base_rain_over != null:
				base_rain_over.texture = base_raino_frames[base_rain_index]
	if "--autochat" in OS.get_cmdline_args() and not _autochat_sent and _shot_elapsed > 1.0:
		_autochat_sent = true
		_on_send("어디서 오셨나요?")
	if "--testaccept" in OS.get_cmdline_args():
		await get_tree().create_timer(1.0).timeout
		accept_button.grab_focus()
	if "--testitem" in OS.get_cmdline_args():
		await get_tree().create_timer(1.0).timeout
		if GameState.visitor.get("items", []).size() > 0:
			_on_item_selected(0)
	if "--testbunker" in OS.get_cmdline_args() and not _autochat_sent:
		_autochat_sent = true
		await get_tree().create_timer(1.0).timeout
		GameState.judge("accept")
		GameState.start_new_visitor()
		GameState.judge("accept")
		GameState.start_new_visitor()
		_on_bunker_info("residents")
	if "--testquar" in OS.get_cmdline_args() and not _autochat_sent:
		_autochat_sent = true
		await get_tree().create_timer(1.0).timeout
		GameState.quarantine_visitor(0)
		GameState.start_new_visitor()
		GameState.quarantine_visitor(1)
		GameState.start_new_visitor()
		_on_bunker_info("quarantine")
	if "--testfever" in OS.get_cmdline_args() and not _autochat_sent:
		_autochat_sent = true
		await get_tree().create_timer(1.0).timeout
		GameState.visitor["symptoms"] = ["fever"]
		_load_visitor()
	if "--testclose" in OS.get_cmdline_args() and not _autochat_sent:
		_autochat_sent = true
		await get_tree().create_timer(0.8).timeout
		for i in range(8):
			if GameState.visitors_done >= GameState.visitors_total:
				break
			GameState.decision_made = false
			_on_decision("accept")
			await get_tree().create_timer(0.6).timeout
	if "--testhelp" in OS.get_cmdline_args() and not _autochat_sent:
		_autochat_sent = true
		await get_tree().create_timer(1.0).timeout
		for i in range(3):
			GameState.judge("accept")
			GameState.start_new_visitor()
		_on_help_toggle()
	if "--testsave" in OS.get_cmdline_args() and not _autochat_sent:
		_autochat_sent = true
		await get_tree().create_timer(1.0).timeout
		GameState.save_slot(2)
		_on_save_menu()
	if "--testload" in OS.get_cmdline_args() and not _autochat_sent:
		_autochat_sent = true
		await get_tree().create_timer(1.0).timeout
		var out := []
		GameState.save_slot(3)
		var food_before: int = GameState.food
		var day_before: int = GameState.day
		var res_before: int = GameState.accepted.size()
		GameState.food = 999
		GameState.day = 99
		GameState.accepted.clear()
		var ok: bool = GameState.load_slot(3)
		out.append("load ok=%s food %d->%d day %d->%d residents %d->%d" % [ok, food_before, GameState.food, day_before, GameState.day, res_before, GameState.accepted.size()])
		out.append("visitor name=%s contacts=%d" % [GameState.visitor.get("name", "없음"), GameState.accepted[0].get("contacts", []).size() if GameState.accepted.size() > 0 else -1])
		var f := FileAccess.open("C:/Work/ZERONA19/testload-result.txt", FileAccess.WRITE)
		f.store_string("\n".join(out))
		f.close()
	if "--testoutbreak" in OS.get_cmdline_args() and not _autochat_sent:
		_autochat_sent = true
		await get_tree().create_timer(1.0).timeout
		var v0: Dictionary = GameState.accepted[0]
		v0.infected = true
		v0.incubation_total = 3
		v0.infected_days = 1
		GameState.start_next_day()
		GameState.start_next_day()
		_announce_day()
		if GameState.newly_manifested.size() > 0:
			_show_outbreak_popup()
	if "--testhover" in OS.get_cmdline_args() and not _autochat_sent:
		_autochat_sent = true
		await get_tree().create_timer(1.5).timeout
		Input.warp_mouse(Vector2(1560, 32))
		await get_tree().create_timer(0.3).timeout
		var h := get_viewport().gui_get_hovered_control()
		var path := []
		while h != null:
			path.append(h.name if h.name != "" else h.get_class())
			h = h.get_parent() as Control
		var f := FileAccess.open("C:/Work/ZERONA19/hover-result.txt", FileAccess.WRITE)
		f.store_string(" > ".join(path))
		f.close()
	if "--testnotif" in OS.get_cmdline_args() and not _autochat_sent:
		_autochat_sent = true
		await get_tree().create_timer(1.5).timeout
		notifications.append({"day": 2, "cat": "정보", "caption": "벙커 확장 공사 완료", "text": "수용 용량이 17명으로 늘었습니다."})
		notifications.append({"day": 2, "cat": "중요", "caption": "", "text": "격리 B실: 김철수에게 증상이 나타났습니다 (발열)"})
		notifications.append({"day": 3, "cat": "경고", "caption": "식량 부족", "text": "수용자 1명이 아사했습니다."})
		notifications.append({"day": 3, "cat": "중요", "caption": "", "text": "오늘은 4명의 생존자가 찾아왔습니다."})
		notifications.append({"day": 3, "cat": "정보", "caption": "자원 보고", "text": "식량 -2 식재료 +1 의료물품 +3 치료제 +1.3%"})
		_on_notif_toggle()
	if "--testqsym" in OS.get_cmdline_args() and not _autochat_sent:
		_autochat_sent = true
		await get_tree().create_timer(1.5).timeout
		# 증상 보유 방문자 격리 — 즉시 발현 케이스의 알림 재현
		GameState.visitor["symptoms"] = ["fever"]
		_build_room_picker()
		_on_room_chosen(0)
		if notif_popup == null or not notif_popup.visible:
			_on_notif_toggle()
	if "--testqout" in OS.get_cmdline_args() and not _autochat_sent:
		_autochat_sent = true
		await get_tree().create_timer(1.5).timeout
		# 감염자를 격리하고 하루를 넘겨 격리실 발현 알림이 오는지 재현
		GameState.visitor["infected"] = true
		GameState.visitor["infected_days"] = 0
		GameState.visitor["incubation_total"] = 1
		GameState.visitor["symptoms"] = []
		GameState.quarantine_visitor(0)
		GameState.start_next_day()
		_announce_day()
		if notif_popup == null or not notif_popup.visible:
			_on_notif_toggle()
	if "--testreport" in OS.get_cmdline_args() and not _autochat_sent:
		_autochat_sent = true
		await get_tree().create_timer(1.5).timeout
		# 1일차 마감 후 2일차 알림 상태를 그대로 재현 — 연출 없이 로직만
		GameState.start_next_day()
		_announce_day()
		if notif_popup == null or not notif_popup.visible:
			_on_notif_toggle()
	if "--testnotifempty" in OS.get_cmdline_args() and not _autochat_sent:
		_autochat_sent = true
		await get_tree().create_timer(1.5).timeout
		notifications.clear()
		_on_notif_toggle()
	if "--testtrain" in OS.get_cmdline_args() and not _autochat_sent:
		_autochat_sent = true
		await get_tree().create_timer(1.2).timeout
		var out: Array = []
		# 초기 수용자는 숙련직만 있음 — 일반 노동자를 한 명 만들어 넣는다
		var laborer: Dictionary = GameState.create_visitor()
		laborer.job = "일반 노동자"
		laborer.jobClaim = "일반 노동자"
		laborer.infected = false
		laborer.symptoms = []
		GameState.accepted.append(laborer)
		_set_base_view(true)
		_on_training_info()
		out.append("popup visible=%s level=%d trainees=%d/%d" % [training_popup.visible, GameState.training_level, GameState.trainee_count(), GameState.training_capacity()])
		var doctor_res: Dictionary = GameState.accepted.filter(func(v): return v.job == "의사")[0]
		out.append("before doctors=%d cooks=%d laborers=%d techs=%d" % [GameState.doctor_count(), GameState.cook_count(), GameState.laborer_count(), GameState.tech_count()])
		# 1) 자리 1개(Lv.1) — 노동자 배정 성공, 다음 사람은 자리 없음
		out.append("assign laborer->의사 %s" % GameState.start_training(laborer, "의사"))
		out.append("assign doctor->요리사 (자리 없음이어야 함) %s" % GameState.start_training(doctor_res, "요리사"))
		out.append("during trainees=%d/%d doctors=%d cooks=%d laborers=%d" % [GameState.trainee_count(), GameState.training_capacity(), GameState.doctor_count(), GameState.cook_count(), GameState.laborer_count()])
		# 2) 교육 중인 노동자는 공사에 동원되지 않는다 — 공사 진행이 0이어야 함
		GameState.construction_active = true
		GameState.construction_target = "training"
		GameState.construction_progress = 2
		GameState.construction_laborers = 1
		GameState.start_next_day()
		out.append("day %d construction: level=%d progress=%d/%d (교육 중 노동자 제외)" % [GameState.day, GameState.training_level, GameState.construction_progress, GameState.construction_cost("training")])
		# 3) 교육 중단 → 다시 노동자로 공사 진행 → 교육 시설 Lv.2
		GameState.cancel_training(laborer)
		GameState.construction_laborers = GameState.laborer_count()
		GameState.start_next_day()
		out.append("day %d construction: level=%d upgraded_today=%s capacity=%d" % [GameState.day, GameState.training_level, str(GameState.training_upgraded_today), GameState.training_capacity()])
		# 4) Lv.2 — 두 사람 동시 교육 (의사→요리사 1일, 노동자→의사 3일)
		out.append("assign doctor->요리사 %s / laborer->의사 %s" % [GameState.start_training(doctor_res, "요리사"), GameState.start_training(laborer, "의사")])
		out.append("during trainees=%d/%d doctors=%d cooks=%d" % [GameState.trainee_count(), GameState.training_capacity(), GameState.doctor_count(), GameState.cook_count()])
		GameState.start_next_day()
		out.append("day %d doctor job=%s cooks=%d doctors=%d | laborer train=%s days=%s" % [GameState.day, doctor_res.job, GameState.cook_count(), GameState.doctor_count(), laborer.get("train_job", "-"), str(laborer.get("train_days", "-"))])
		GameState.start_next_day()
		out.append("day %d laborer job=%s doctors=%d | train=%s" % [GameState.day, laborer.job, GameState.doctor_count(), laborer.get("train_job", "-")])
		# 5) 세이브/로드 — 훈련 중 상태와 시설 레벨이 함께 복원되는지
		var tech: Dictionary = GameState.accepted.filter(func(v): return v.job == "기술자" and not GameState.in_training(v))[0]
		out.append("assign tech->간호사(2일) %s" % GameState.start_training(tech, "간호사"))
		GameState.start_next_day()
		GameState.save_slot(5)
		var lvl_before: int = GameState.training_level
		var days_before: int = int(tech.get("train_days", -1))
		GameState.training_level = 5
		GameState.cancel_training(tech)
		var ok: bool = GameState.load_slot(5)
		var loaded: Dictionary = {}
		for r in GameState.accepted:
			if int(r.get("uid", -1)) == int(tech.get("uid", -2)):
				loaded = r
		out.append("load ok=%s level %d->%d saved_days=%d restored=%s job=%s days=%s total=%s" % [
			ok, lvl_before, GameState.training_level, days_before, loaded.get("name", "-"),
			loaded.get("train_job", "-"), str(loaded.get("train_days", "-")), str(loaded.get("train_total", "-")),
		])
		# 6) 교육 중 격리되면 교육 상태가 정리되는지
		var iso_ok: bool = GameState.isolate_resident(loaded)
		out.append("isolate trainee ok=%s train=%s" % [iso_ok, loaded.get("train_job", "-")])
		out.append("upgrade training: need techs %d have %d cost %d" % [GameState.upgrade_requirement("training"), GameState.tech_count(), GameState.construction_cost("training")])
		var f := FileAccess.open("user://train-test.txt", FileAccess.WRITE)
		f.store_string("\n".join(out))
		f.close()
		for line in out:
			print("TRAIN: " + line)
		get_tree().quit()
	if "--shot" in OS.get_cmdline_args():
		_shot_elapsed += delta
		var wait := 14.0 if "--autochat" in OS.get_cmdline_args() or "--testclose" in OS.get_cmdline_args() else 7.5  # 1일차 인트로 연출(약 5초)이 끝난 뒤 캡처
		if "--testchat" in OS.get_cmdline_args() and _shot_elapsed > wait - 1.0 and not _chat_tested:
			_chat_tested = true
			_add_bubble("네, 알겠습니다. 들어가도 될까요?", true)
			_add_bubble("감사합니다. 밖은 정말 위험해요.", false)
			_add_bubble("증상은 없으신가요?", true)
		if _shot_elapsed > wait and not _shot_taken:
			_shot_taken = true
			var img := get_viewport().get_texture().get_image()
			img.save_png("C:/Work/ZERONA19/shot-game.png")
			if "--keepopen" not in OS.get_cmdline_args():
				get_tree().quit()

func _on_save_menu() -> void:
	if save_popup == null:
		_build_save_popup()
	if not save_popup.visible:
		_refresh_save_popup()
		# 레이아웃 후 실제 높이로 스냅 — 10슬롯에 딱 맞게
		save_popup.visible = true
		await get_tree().process_frame
		await get_tree().process_frame
		var chrome := 108.0  # 제목+안내문+구분선+여백
		save_popup.size.y = save_list.size.y + chrome
		save_popup.visible = false
	save_popup.visible = not save_popup.visible
	if save_popup.visible and input != null and input.has_focus():
		input.release_focus()

var _save_confirm := ""

func _build_save_popup() -> void:
	save_popup = PanelContainer.new()
	_register_outside_close(save_popup)
	save_popup.position = Vector2(480, 100)
	save_popup.size = Vector2(640, 640)
	save_popup.visible = false
	save_popup.z_index = Z_POPUP_TOP
	save_popup.add_theme_stylebox_override("panel", _pixel_style(Color(0.08, 0.1, 0.1, 0.97), C_BORDER))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	save_popup.add_child(vb)
	_title_bar(vb, "저장 / 불러오기", func(): save_popup.visible = false)
	var note := Label.new()
	note.text = "저장은 항상 그날 시작 시점의 상태로 기록됩니다. 슬롯 1은 매일 자동으로 덮어씌워집니다."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_font_override("font", font_regular)
	note.add_theme_font_size_override("font_size", FONT_SM)
	note.add_theme_color_override("font_color", C_CYAN_SOFT)
	vb.add_child(note)
	var sep := ColorRect.new()
	sep.color = Color(0.35, 0.42, 0.38, 0.6)
	sep.custom_minimum_size = Vector2(0, 1)
	vb.add_child(sep)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(scroll)
	save_list = VBoxContainer.new()
	save_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	save_list.add_theme_constant_override("separation", 6)
	scroll.add_child(save_list)
	_register_touch_scroll(scroll, save_popup)
	add_child(save_popup)

func _refresh_save_popup() -> void:
	_save_confirm = ""
	for child in save_list.get_children():
		child.queue_free()
	for n in range(1, GameState.SAVE_SLOTS + 1):
		var data: Dictionary = GameState.slot_info(n)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		save_list.add_child(row)
		var info := Label.new()
		var head := "슬롯 %d" % n
		if n == 1:
			head += " [자동]"
		if data.is_empty():
			info.text = "%s   — 비어 있음 —" % head
			info.add_theme_color_override("font_color", C_DIM)
		else:
			var dname: String = GameState.DIFFICULTIES[int(data.get("difficulty", 1))].dname
			var when: String = str(data.get("saved_at", "")).substr(5, 11).replace("T", " ")
			info.text = "%s   %d일차 · %s · %s" % [head, int(data.get("day", 0)), dname, when]
			info.add_theme_color_override("font_color", Color(0.75, 0.95, 0.7) if n > 1 else C_YELLOW)
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_font_override("font", font_regular)
		info.add_theme_font_size_override("font_size", FONT_LG)
		row.add_child(info)
		if n > 1:
			var sbtn := _make_chip_button("저장" if data.is_empty() else "덮어쓰기")
			sbtn.custom_minimum_size = Vector2(84, 32)
			sbtn.pressed.connect(_on_slot_save.bind(n, sbtn))
			row.add_child(sbtn)
		if not data.is_empty():
			var lbtn := _make_chip_button("불러오기")
			lbtn.custom_minimum_size = Vector2(84, 32)
			lbtn.pressed.connect(_on_slot_load.bind(n, lbtn))
			row.add_child(lbtn)

func _on_slot_save(n: int, btn: Button) -> void:
	var key := "s%d" % n
	if GameState.slot_info(n).is_empty() or _save_confirm == key:
		GameState.save_slot(n)
		_refresh_save_popup()
	else:
		_save_confirm = key
		btn.text = "정말?"

func _on_slot_load(n: int, btn: Button) -> void:
	var key := "l%d" % n
	if _save_confirm == key:
		if GameState.load_slot(n):
			get_tree().reload_current_scene()
	else:
		_save_confirm = key
		btn.text = "정말?"


# ===== 탐사 시스템 =====
var explore_layer: Control = null
var explore_choice_open := false
var explore_pending_endday := false
const EXPLORE_CITIES := [
	{"id": "north", "name": "북부도시", "pos": Vector2(650, 190), "scene": "res://assets/exploration/scene-north.png", "desc": "민가 내부. 조사할 곳을 눌러보자.", "reward": "med"},
	{"id": "west", "name": "서부도시", "pos": Vector2(360, 400), "scene": "res://assets/exploration/scene-west.png", "desc": "대피소 내부. 조사할 곳을 눌러보자.", "reward": "food"},
	{"id": "east", "name": "동부도시", "pos": Vector2(1200, 340), "scene": "res://assets/exploration/scene-east.png", "desc": "연구시설 내부. 조사할 곳을 눌러보자.", "reward": "cure"},
	{"id": "south", "name": "남부도시", "pos": Vector2(820, 740), "scene": "res://assets/exploration/scene-south.png", "desc": "식량 창고 내부. 조사할 곳을 눌러보자.", "reward": "ing"},
	{"id": "port", "name": "항구도시", "pos": Vector2(1250, 650), "scene": "res://assets/exploration/scene-port.png", "desc": "화물 보관 시설 내부. 조사할 곳을 눌러보자.", "reward": "food"},
	{"id": "central", "name": "중앙도시", "pos": Vector2(800, 450), "scene": "res://assets/exploration/scene-central.png", "desc": "봉쇄 구역 내부. 조사할 곳을 눌러보자.", "reward": "cure"},
]


const EXPLORE_EVENTS := {
	"north": [
		{"title": "민가 발견", "desc": "최근까지 사람이 생활했던 흔적이 남아 있는 민가를 발견했다.", "choices": ["내부를 조사한다", "주변을 먼저 살핀다"], "results": ["집 안에서 수상한 일지를 발견했다. 공식 발생 시점보다 약 2년 앞선 연구 기록이다.", "주변에 다른 생존자의 흔적은 없었다. 민가로 들어갔다."]},
		{"title": "수상한 일지", "desc": "일지에는 처음 보는 연구팀 이름이 적혀 있다.", "choices": ["일지를 챙긴다", "잠긴 보관함을 찾는다"], "results": ["연구팀 이름 'ARCA'를 확인했다. 전염병을 만든 조직일까?", "잠긴 보관함을 발견했다."]},
		{"title": "잠긴 보관함", "desc": "보관함 안에 무언가 들어 있다.", "choices": ["보관함을 연다", "의료물품을 써서 안전하게 연다"], "results": ["연구소 카드키를 발견했다. ARCA라고 적혀 있다.", "의료물품 -1. 카드키를 안전하게 회수했다."]},
	],
	"west": [
		{"title": "대피소 조사", "desc": "주민들이 갑작스럽게 사라진 흔적이 남아 있다.", "choices": ["주택가를 조사한다", "대피소 기록을 찾는다"], "results": ["정부 발표를 믿고 대피를 기다리던 주민들의 흔적을 발견했다.", "구조가 오지 않았다는 기록을 발견했다."]},
		{"title": "주민들의 기록", "desc": "서로 다른 주민들의 기록이 남아 있다.", "choices": ["기록을 비교한다", "식량을 챙긴다"], "results": ["정부가 발표한 감염 상황과 실제 상황이 일치하지 않는다.", "식량 +3을 획득했다."]},
		{"title": "사라진 주민들", "desc": "전염병 초기부터 이미 심각한 상황이었을 가능성이 드러난다.", "choices": ["기록을 챙긴다", "생존자를 찾는다"], "results": ["정부의 발표를 의심하기 시작했다.", "생존자는 찾지 못했지만 기록을 회수했다."]},
	],
	"east": [
		{"title": "연구시설 접근", "desc": "북부에서 발견한 카드키로 연구시설에 접근할 수 있다.", "choices": ["카드키로 들어간다", "주변을 살핀다"], "results": ["시설 내부로 들어갔다.", "습격의 흔적이 남아 있다."]},
		{"title": "ARCA의 기록", "desc": "연구팀의 기록을 발견했다.", "choices": ["기록을 읽는다", "샘플을 찾는다"], "results": ["ARCA는 백신 개발을 담당하던 소규모 연구팀이었다.", "치료제 샘플을 회수했다. 연구가 진전됐다."]},
		{"title": "마지막 기록", "desc": "연구 자료가 외부로 반출되었다는 내용이 남아 있다.", "choices": ["기록을 챙긴다", "연구원 흔적을 찾는다"], "results": ["정체를 알 수 없는 연구원 한 명의 흔적이 반복해서 나타난다.", "그 연구원이 자료를 빼낸 것으로 보인다."]},
	],
	"south": [
		{"title": "농장 조사", "desc": "식량 생산은 가능했지만 외부 반출이 중단된 흔적이 있다.", "choices": ["저장 시설을 조사한다", "식재료를 챙긴다"], "results": ["특정 지역으로만 식량이 우선 공급된 기록을 발견했다.", "식재료 +3을 획득했다."]},
		{"title": "물자 통제 기록", "desc": "전염병 확산과 동시에 물자 통제가 강화됐다.", "choices": ["기록을 읽는다", "창고를 뒤진다"], "results": ["정부의 통제와 대응 실패가 피해를 키웠다.", "식량 +3을 획득했다."]},
		{"title": "무너진 공급망", "desc": "생존자와 식량을 둘러싼 갈등의 흔적이 남아 있다.", "choices": ["기록을 챙긴다", "생존자를 찾는다"], "results": ["사회가 무너진 과정을 이해하게 됐다.", "생존자의 흔적을 발견했다. 내일 검문소에 찾아올지도 모른다."]},
	],
	"port": [
		{"title": "폐쇄된 항만", "desc": "연구소 습격 전후로 정체불명의 화물이 이동한 기록이 있다.", "choices": ["화물 시설을 조사한다", "기록을 찾는다"], "results": ["연구 자료를 외부로 반출하려던 인물이 있었다.", "화물 기록을 발견했다."]},
		{"title": "화물 기록", "desc": "중앙도시로 향한 물품이 기록에 남아 있다.", "choices": ["기록을 비교한다", "컨테이너를 뒤진다"], "results": ["누군가 일부 자료를 연구소 밖으로 빼내는 데 성공했다.", "식량 +3을 획득했다."]},
		{"title": "사라진 자료의 행방", "desc": "자료를 옮긴 사람이 누구인지 궁금해진다.", "choices": ["기록을 챙긴다", "항구를 떠난다"], "results": ["자료는 중앙도시로 향했다.", "중앙도시를 조사할 단서를 얻었다."]},
	],
	"central": [
		{"title": "봉쇄 구역 개방", "desc": "벙커를 제외하고 봉쇄되어 있던 중앙도시 구역이 열렸다.", "choices": ["구역으로 들어간다", "기록을 다시 살펴본다"], "results": ["이상한 기시감이 든다.", "발견한 자료들이 하나로 연결되기 시작했다."]},
		{"title": "잃어버린 기억", "desc": "특정 장소를 마주하자 잊었던 기억이 되살아난다.", "choices": ["기억을 떠올린다", "자료를 찾는다"], "results": ["자신이 과거 연구원이었다는 사실을 기억했다.", "자료를 숨겨둔 장소가 떠올랐다."]},
		{"title": "최종 연구 자료", "desc": "중앙도시 깊숙한 곳에 숨겨둔 자료가 있다.", "choices": ["자료를 회수한다", "자료를 확인한다"], "results": ["최종 연구 자료를 회수했다. 치료제 연구가 크게 진전됐다.", "치료제 완성에 필요한 마지막 단서를 얻었다."]},
	],
}
const EXPLORE_REPEAT := [
	{"title": "보급 발견", "desc": "쓸 만한 보급품을 발견했다.", "choices": ["챙긴다", "주변을 더 뒤진다"], "results": ["자원을 획득했다.", "추가 자원을 획득했다."]},
	{"title": "생존자의 흔적", "desc": "최근까지 사람이 머물렀던 흔적이 있다.", "choices": ["흔적을 따라간다", "메모를 남긴다"], "results": ["생존자가 내일 검문소에 찾아올지도 모른다.", "벙커 위치를 알리는 메모를 남겼다."]},
	{"title": "위험한 구역", "desc": "감염 위험이 있어 보이는 구역이다.", "choices": ["의료물품을 써서 안전하게 조사한다", "돌아간다"], "results": ["의료물품 -1. 안전하게 자원을 회수했다.", "위험을 피하고 돌아왔다."]},
]

func _explore_unlocked(id: String) -> bool:
	if id == "central":
		for c in ["north", "west", "east", "south", "port"]:
			if int(GameState.explore_progress[c]) < 3:
				return false
		return true
	var order := ["north", "west", "east", "south", "port"]
	var idx := order.find(id)
	if idx <= 0:
		return true
	return int(GameState.explore_progress[order[idx - 1]]) >= 1

func _open_exploration() -> void:
	if explore_layer != null:
		explore_layer.queue_free()
	explore_layer = Control.new()
	explore_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	explore_layer.z_index = Z_DROPDOWN
	add_child(explore_layer)
	explore_layer.modulate.a = 0.0
	create_tween().tween_property(explore_layer, "modulate:a", 1.0, 0.25)
	var bg := TextureRect.new()
	bg.texture = load("res://assets/exploration/map-exploration.png")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	explore_layer.add_child(bg)
	var title := Label.new()
	title.text = "탐사" + ("  ·  오늘 탐사 완료" if GameState.explore_last_day == GameState.day else "  ·  오늘 탐사 가능")
	title.position = Vector2(48, 28)
	title.add_theme_font_override("font", font_bold)
	title.add_theme_font_size_override("font_size", 36)
	title.add_theme_color_override("font_color", C_TEXT)
	explore_layer.add_child(title)
	var close_btn := _make_chip_button("X 닫기")
	close_btn.position = Vector2(1440, 24)
	close_btn.custom_minimum_size = Vector2(120, 48)
	close_btn.pressed.connect(func(): explore_layer.queue_free())
	explore_layer.add_child(close_btn)
	if explore_pending_endday:
		var skip_btn := _make_chip_button("탐사 건너뛰기")
		skip_btn.position = Vector2(1260, 24)
		skip_btn.custom_minimum_size = Vector2(170, 48)
		skip_btn.pressed.connect(_finish_exploration_day)
		explore_layer.add_child(skip_btn)
	for city in EXPLORE_CITIES:
		var id: String = city["id"]
		var unlocked := _explore_unlocked(id)
		if id == "central" and not unlocked:
			continue  # 중앙도시는 이름만 (지도 이미지에 표시), 마커는 조건 달성 후
		var pos: Vector2 = city["pos"]
		var btn := _make_chip_button(city["name"] if unlocked else city["name"] + " (잠김)")
		btn.position = pos - Vector2(70, 20)
		btn.custom_minimum_size = Vector2(140, 44)
		btn.disabled = not unlocked or GameState.explore_last_day == GameState.day
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.tooltip_text = city["name"] + (" · 특별 사건 %d/3" % mini(int(GameState.explore_progress[id]), 3) if int(GameState.explore_progress[id]) < 3 else " · 반복 탐사") if unlocked else "이전 지역을 먼저 탐사하세요"
		var c = city
		btn.pressed.connect(func(): _open_explore_scene(c))
		explore_layer.add_child(btn)

func _explore_fade(mid: Callable) -> void:
	var fade := ColorRect.new()
	fade.color = Color(0, 0, 0, 0)
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.z_index = 100
	fade.mouse_filter = Control.MOUSE_FILTER_STOP
	explore_layer.add_child(fade)
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 1.0, 0.3)
	tw.tween_callback(mid)
	tw.tween_property(fade, "color:a", 0.0, 0.35)
	tw.tween_callback(fade.queue_free)

func _open_explore_scene(city: Dictionary) -> void:
	_explore_fade(func(): _build_explore_scene(city))

func _build_explore_scene(city: Dictionary) -> void:
	explore_choice_open = false
	for child in explore_layer.get_children():
		child.queue_free()
	var bg := TextureRect.new()
	bg.texture = load(city["scene"])
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	explore_layer.add_child(bg)
	var bar := PanelContainer.new()
	bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bar.offset_left = 20
	bar.offset_right = -20
	bar.offset_top = -144
	bar.offset_bottom = -16
	bar.add_theme_stylebox_override("panel", _pixel_style(Color(0.05,0.1,0.1), C_ACCENT))
	explore_layer.add_child(bar)
	var vb := VBoxContainer.new()
	bar.add_child(vb)
	var stage: int = int(GameState.explore_progress[city["id"]])
	var mode := "특별 사건 %d단계" % (stage + 1) if stage < 3 else "반복 탐사"
	var ev: Dictionary = EXPLORE_EVENTS[city["id"]][stage] if stage < 3 else EXPLORE_REPEAT[randi() % EXPLORE_REPEAT.size()]
	city["event"] = ev
	var desc := Label.new()
	desc.text = "%s · %s — %s\n%s" % [city["name"], mode, ev["title"], ev["desc"]]
	desc.add_theme_font_override("font", font_regular)
	desc.add_theme_font_size_override("font_size", 24)
	desc.add_theme_color_override("font_color", C_TEXT)
	vb.add_child(desc)
	var spots := [Vector2(520, 520), Vector2(1080, 600), Vector2(820, 380)]
	for i in spots.size():
		var spot := Button.new()
		spot.text = "◎"
		spot.position = spots[i] - Vector2(24, 24)
		spot.custom_minimum_size = Vector2(48, 48)
		spot.pivot_offset = Vector2(24, 24)
		spot.add_theme_font_size_override("font_size", 28)
		spot.add_theme_color_override("font_color", Color(0.63, 0.96, 0.92, 0.9))
		spot.add_theme_color_override("font_hover_color", Color.WHITE)
		spot.add_theme_color_override("font_pressed_color", Color(0.63, 0.96, 0.92))
		spot.add_theme_color_override("font_disabled_color", Color(0.5, 0.55, 0.55, 0.5))
		var empty := StyleBoxEmpty.new()
		spot.add_theme_stylebox_override("normal", empty)
		spot.add_theme_stylebox_override("hover", empty)
		spot.add_theme_stylebox_override("pressed", empty)
		spot.add_theme_stylebox_override("disabled", empty)
		spot.add_theme_stylebox_override("focus", empty)
		spot.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		spot.tooltip_text = "조사하기"
		var pulse := create_tween().set_loops()
		pulse.tween_property(spot, "scale", Vector2(1.18, 1.18), 0.7).set_trans(Tween.TRANS_SINE)
		pulse.tween_property(spot, "scale", Vector2.ONE, 0.7).set_trans(Tween.TRANS_SINE)
		spot.mouse_entered.connect(func():
			pulse.pause()
			create_tween().tween_property(spot, "scale", Vector2(1.45, 1.45), 0.12))
		spot.mouse_exited.connect(func():
			create_tween().tween_property(spot, "scale", Vector2.ONE, 0.12)
			pulse.play())
		var idx := i
		spot.pressed.connect(func():
			spot.disabled = true
			spot.text = "●"
			_explore_result(city, idx, desc))
		explore_layer.add_child(spot)
	var back := _make_chip_button("지도로")
	back.position = Vector2(1440, 24)
	back.custom_minimum_size = Vector2(120, 48)
	back.pressed.connect(func(): _explore_fade(_open_exploration))
	explore_layer.add_child(back)

func _explore_result(city: Dictionary, spot: int, desc: Label) -> void:
	if GameState.explore_last_day == GameState.day or explore_choice_open:
		return
	explore_choice_open = true
	var ev: Dictionary = city.get("event", {})
	if ev.is_empty():
		return
	desc.text = "%s — %s\n%s" % [city["name"], ev["title"], ev["desc"]]
	var vb: VBoxContainer = desc.get_parent()
	for i in ev["choices"].size():
		var cb := _make_chip_button(ev["choices"][i])
		cb.custom_minimum_size = Vector2(0, 44)
		var ci: int = i
		cb.pressed.connect(func(): _explore_apply(city, ci, spot, desc))
		vb.add_child(cb)

func _explore_apply(city: Dictionary, choice: int, _spot: int, desc: Label) -> void:
	if GameState.explore_last_day == GameState.day:
		return
	GameState.explore_last_day = GameState.day
	var ev: Dictionary = city.get("event", {})
	var vb: VBoxContainer = desc.get_parent()
	for child in vb.get_children():
		if child is Button:
			child.queue_free()
	var id: String = city["id"]
	var stage: int = int(GameState.explore_progress[id])
	if stage < 3:
		GameState.explore_progress[id] = stage + 1
	var result := ""
	match city["reward"]:
		"food":
			GameState.food += 3
			result = "식량 +3을 획득했다."
		"ing":
			GameState.ingredients += 3
			result = "식재료 +3을 획득했다."
		"med":
			GameState.med_supplies += 2
			result = "의료물품 +2를 획득했다."
		"cure":
			GameState.cure_progress = minf(100.0, GameState.cure_progress + 2.0)
			result = "치료제 연구가 진전됐다. (+2%)"
	if stage >= 3 and ev.get("title", "") == "생존자의 흔적":
		GameState.explore_pending_visitor = true
		result += "\n생존자의 흔적을 발견했다. 내일 검문소에 찾아올 것이다."
	var ev_result: String = ev["results"][choice] if not ev.is_empty() else ""
	if ev_result.contains("의료물품 -1"):
		GameState.med_supplies = maxi(0, GameState.med_supplies - 1)
	desc.text = "%s 탐사 완료\n%s\n%s" % [city["name"], ev_result, result]
	_refresh_day()
	if explore_pending_endday:
		var done_btn := _make_chip_button("하루 마치기")
		done_btn.position = Vector2(1280, 24)
		done_btn.custom_minimum_size = Vector2(150, 48)
		done_btn.pressed.connect(_finish_exploration_day)
		explore_layer.add_child(done_btn)

func _finish_exploration_day() -> void:
	explore_pending_endday = false
	if explore_layer != null:
		_explore_fade(func():
			explore_layer.queue_free()
			explore_layer = null
			_on_next_visitor(true))
	else:
		_on_next_visitor(true)
