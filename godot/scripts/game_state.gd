extends Node

const LLM_BASE_DESKTOP := "http://127.0.0.1:8085/v1"
const LLM_BASE_WEB := "http://127.0.0.1:3000/llm/v1"

static func llm_base() -> String:
	return LLM_BASE_WEB if OS.has_feature("web") else LLM_BASE_DESKTOP
const LLM_EXE := "C:\\Work\\llm\\cuda-bin\\llama-server.exe"
const LLM_MODEL_PATH := "C:\\Work\\llm\\gemma-4-E2B-it-UD-Q4_K_XL.gguf"
const LLM_PORT := "8085"

var config: Dictionary
var visitor_config: Dictionary
var disease: Dictionary
var visitor: Dictionary
var messages: Array = []
var decision_made := false
var rng := RandomNumberGenerator.new()

# 난이도: 1 이지 ~ 5 헬. 치료제 속도는 기한에 비례해 자동 스케일 (30일 기준 의사 1.0%/일)
var difficulty := 1
var bgm_saved_volume := 0.5
var sfx_saved_volume := 0.5
const DIFFICULTIES := {
	1: {"dname": "이지", "deadline": 30, "asymptomatic": false, "false_negative": false,
		"curve": [0.30, 0.45, 0.55], "spread": 0.33,
		"food": 20, "ingredients": 5, "meds": 14, "quar_cost": 1.0},
	2: {"dname": "노멀", "deadline": 45, "asymptomatic": true, "false_negative": false,
		"curve": [0.30, 0.45, 0.55], "spread": 0.40,
		"food": 12, "ingredients": 6, "meds": 14, "quar_cost": 0.6},
	3: {"dname": "하드", "deadline": 60, "asymptomatic": true, "false_negative": false,
		"curve": [0.35, 0.50, 0.60], "spread": 0.50,
		"food": 10, "ingredients": 5, "meds": 10, "quar_cost": 1.0},
	4: {"dname": "베리하드", "deadline": 80, "asymptomatic": true, "false_negative": true,
		"curve": [0.40, 0.55, 0.65], "spread": 0.60,
		"food": 8, "ingredients": 4, "meds": 8, "quar_cost": 1.0},
	5: {"dname": "헬", "deadline": 100, "asymptomatic": true, "false_negative": true,
		"curve": [0.45, 0.60, 0.70], "spread": 0.70,
		"food": 7, "ingredients": 3, "meds": 7, "quar_cost": 1.3},
}

func diff() -> Dictionary:
	return DIFFICULTIES[difficulty]

# 난이도별 대표증상 발현율 [A, B] — 높을수록 증상이 잘 드러나 추론이 쉬워짐
const SIGNATURE_RATES := {
	1: [1.0, 0.8], 2: [0.9, 0.65], 3: [0.8, 0.5], 4: [0.75, 0.45], 5: [0.7, 0.4],
}

func _set_disease(v: Dictionary) -> void:
	disease = v.duplicate(true)
	var rates: Array = SIGNATURE_RATES.get(difficulty, [0.8, 0.5])
	# config에는 시그니처 2개만 정의 — 실제 발현율은 난이도로 계산해 주입
	var sc := {}
	sc[v.signatures[0]] = rates[0]
	sc[v.signatures[1]] = rates[1]
	disease["symptomChances"] = sc

func deadline_days() -> int:
	return int(diff().deadline)

func doctor_rate() -> float:
	return 30.0 / deadline_days()

func nurse_rate() -> float:
	return doctor_rate() * 0.3

# 난이도 해금 진행 — 클리어할 때마다 다음 단계 오픈
var max_unlocked := 1

func record_clear() -> int:
	# 새로 해금된 난이도를 반환, 없으면 0
	if difficulty >= max_unlocked and max_unlocked < 5:
		max_unlocked = min(5, difficulty + 1)
		save_settings()
		return max_unlocked
	return 0

var bgm_volume := 0.8
var sfx_volume := 0.8
var fullscreen := false
var language := "ko"

const SETTINGS_PATH := "user://settings.cfg"

func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "bgm", bgm_volume)
	cfg.set_value("audio", "sfx", sfx_volume)
	cfg.set_value("video", "fullscreen", fullscreen)
	cfg.set_value("game", "language", language)
	cfg.set_value("progress", "max_unlocked", max_unlocked)
	cfg.save(SETTINGS_PATH)

func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		return
	bgm_volume = cfg.get_value("audio", "bgm", 0.8)
	sfx_volume = cfg.get_value("audio", "sfx", 0.8)
	fullscreen = cfg.get_value("video", "fullscreen", false)
	language = cfg.get_value("game", "language", "ko")
	max_unlocked = int(cfg.get_value("progress", "max_unlocked", 1))

var _http: HTTPRequest
var _pending_callback: Callable
var llm_busy := false

func _ready() -> void:
	rng.randomize()
	load_settings()
	var file := FileAccess.open("res://game-config.json", FileAccess.READ)
	config = JSON.parse_string(file.get_as_text())
	visitor_config = config.visitor
	_http = HTTPRequest.new()
	add_child(_http)
	_http.request_completed.connect(_on_request_completed)
	start_new_game()
	ensure_llm_running()

func pick(list: Array) -> Variant:
	return list[rng.randi_range(0, list.size() - 1)]

func symptom_label(id: String) -> String:
	return visitor_config.symptoms.get(id, {}).get("label", id)

var _next_uid := 1

# 게임당 이름 주머니 — 비복원 추출이라 같은 게임에서 이름 중복 없음
var name_bag: Array = []

func draw_name() -> String:
	if name_bag.is_empty():
		name_bag = visitor_config.names_male + visitor_config.names_female
		name_bag.shuffle()
	return name_bag.pop_back()

const JOB_WEIGHTS := {"의사": 12, "간호사": 14, "기술자": 14, "요리사": 17, "농부": 20, "일반 노동자": 23}

const EARLY_DAYS := 5  # 초반 구간 — 부스트 없이 기술자만 살짝 우대

func pick_job() -> String:
	# 상황 따라 필요 직업의 출현 가중치를 올림 — 감염자면 못 뽑으니 '일단 나타나는' 기회를 보장
	var weights := JOB_WEIGHTS.duplicate()
	if day > EARLY_DAYS:
		var mouths: int = accepted.size() + quarantined.size() + 1 # +1: 관리자(플레이어)
		if food < mouths * 2:
			weights["요리사"] *= 2.5
			weights["농부"] *= 2.5
		if med_supplies < 8:
			weights["간호사"] *= 2.0
		# 치료제: day에 비례한 선형 기대치보다 10%p 이상 뒤처지면 의료진 부스트
		if cure_progress < day * (100.0 / deadline_days()) - 10:
			weights["의사"] *= 3.0
			weights["간호사"] *= 1.5
	var total := 0.0
	for j in weights:
		total += weights[j]
	var roll: float = rng.randf() * total
	for j in weights:
		roll -= weights[j]
		if roll <= 0.0:
			return j
	return "일반 노동자"

const CITIES := ["북부도시", "서부도시", "중앙도시", "동부도시", "남부도시", "항구도시"]

func create_visitor() -> Dictionary:
	var uid := _next_uid
	_next_uid += 1
	var chances: Dictionary = visitor_config.chances
	var curve: Array = diff().curve
	var t1: int = int(deadline_days() / 3.0)
	var t2: int = int(deadline_days() * 2.0 / 3.0)
	var infected_rate: float = curve[0] if day <= t1 else (curve[1] if day <= t2 else curve[2])
	var infected: bool = rng.randf() < infected_rate
	var symptoms: Array = []
	var sym_infected: float = disease.symptomaticWhenInfected if diff().asymptomatic else 1.0
	var symptomatic_chance: float = sym_infected if infected else chances.symptomaticWhenNotInfected
	if rng.randf() < symptomatic_chance:
		var table: Dictionary = disease.symptomChances if infected else chances.commonIllness
		for id in table:
			if rng.randf() < table[id]:
				symptoms.append(id)
	if infected and symptoms.is_empty() and not diff().asymptomatic:
		symptoms.append(pick(disease.symptomChances.keys()))
	# 감염자는 감염 경과일과 총 잠복기를 가짐 — 경과가 잠복기를 넘었으면 이미 발현 상태
	var infected_days := 0
	var incubation_total := 0
	if infected:
		incubation_total = rng.randi_range(int(disease.incubationDays.min), int(disease.incubationDays.max))
		infected_days = rng.randi_range(0, incubation_total)
	var job: String = pick_job()
	# 초반 매일 기술자 1명 방문 보장 — 그날 마지막 방문자까지 안 왔으면 강제로 보낸다
	if day >= 1 and day <= EARLY_DAYS and not tech_appeared_today and visitors_done >= visitors_total - 1:
		job = "기술자"
	if job == "기술자" and day >= 1:
		tech_appeared_today = true
	var other_jobs: Array = visitor_config.jobs.filter(func(item): return item != job)
	var lies: bool = rng.randf() < chances.liesAboutJob
	var vname: String = draw_name()
	var personality: String = pick(visitor_config.personalities)
	var age := rng.randi_range(int(visitor_config.age.min), int(visitor_config.age.max))
	var picked: Dictionary = pick_portrait_for(vname, age, personality)
	var item_pool := ["낡은 배낭", "손전등", "통조림", "가족 사진", "빈 물통", "약품 상자", "낡은 담요", "손목시계", "지도 조각", "라이터", "소형 라디오", "빵 조각"]
	var items: Array = []
	var item_count := rng.randi_range(1, 3)
	for n in range(item_count):
		var item: String = pick(item_pool)
		if item not in items:
			items.append(item)
	return {
		"name": vname,
		"portrait": picked.path,
		"age": age,
		"origin": pick(CITIES),
		"job": job,
		"jobClaim": pick(other_jobs) if lies else job,
		"personality": personality,
		"infected": infected,
		"infected_days": infected_days,
		"incubation_total": incubation_total,
		"knowsInfection": infected and rng.randf() < chances.knowsInfection,
		"symptoms": symptoms,
		"secret": pick(visitor_config.secrets),
		"items": items,
		"photoFamily": pick(PHOTO_FAMILIES) if "가족 사진" in items else "",
		"uid": uid,
	}

const ITEM_INFO := {
	"낡은 배낭": {"icon": "res://assets/items/item-backpack.png", "desc": "여기저기 기워낸 낡은 배낭. 어깨끈이 닳아 있고, 겉포켓 지퍼는 고장 나 열려 있다.

안쪽에서 하얀 가루가 묻어 있다. 밀가루인지 약품인지 알 수 없다. 주인은 급하게 챙겨 온 듯하다."},
	"손전등": {"icon": "res://assets/items/item-flashlight.png", "desc": "작은 금속 손전등. 배럴에 흠집이 많다.

스위치를 눌러보면 희미하게 불이 들어온다. 배터리가 얼마 남지 않은 모양이다. 대피소까지 밤길을 걸어온 흔적이다."},
	"통조림": {"icon": "res://assets/items/item-can.png", "desc": "찌그러진 통조림. 라벨이 반쯤 벗겨져 내용물을 알 수 없고 유통기한 표시는 지워져 있다.

흔들어보면 묵직한 소리가 난다. 요즘같이 먹을 게 귀한 때에 이런 걸 가진 사람은 죽어도 안 놓는다."},
	"가족 사진": {"icon": "res://assets/items/item-photo.png", "desc": "여러 번 접힌 가족 사진. 모서리가 닳을 대로 닳아 있다.

사진 속 가족은 환하게 웃고 있다. 촬영 시기는 사태 이전으로 보인다. 주인이 이걸 버리지 않고 지니고 다닌 이유는 묻지 않아도 안다."},
	"빈 물통": {"icon": "res://assets/items/item-bottle.png", "desc": "비어있는 플라스틱 물통. 바닥에 물기만 조금 남아 있다.

안쪽 벽에 옅은 탁한 얼룩이 있다. 어디서 물을 떠 마셨는지 물어볼 필요가 있다. 오염된 수원은 감염 경로가 될 수 있다."},
	"약품 상자": {"icon": "res://assets/items/item-medkit.png", "desc": "간단한 응급약품이 든 플라스틱 상자. 붕대와 소독약, 그리고 몇 알의 알약.

알약 중에 해열제가 있다. 해열제를 상비하고 다닌다는 건... 열이 난 적이 있다는 뜻일 수도, 그냥 대비일 수도 있다."},
	"낡은 담요": {"icon": "res://assets/items/item-blanket.png", "desc": "여러 번 빨아 해진 담요. 한 귀퉁이가 찢어져 있다.

젖었다 마른 흔적이 있다. 밖에서 밤을 지새운 사람의 물건이다. 추위에 떨었다면 단순히 날씨 때문이었을까."},
	"손목시계": {"icon": "res://assets/items/item-watch.png", "desc": "가죽줄의 낡은 손목시계. 아직 정확하게 작동한다.

유리에 금이 가 있지만 소중히 관리된 흔적이 보인다. 누군가에게 물려받은 것일지도 모른다."},
	"지도 조각": {"icon": "res://assets/items/item-map.png", "desc": "찢어진 지도 조각. 어느 지역인지 알아보기 어렵다.

볼펜으로 X 표시가 여러 개 그어져 있다. 봉쇄 구역을 피해 이동한 흔적으로 보인다. 이 사람이 어디를 거쳐 왔는지 물어볼 가치가 있다."},
	"라이터": {"icon": "res://assets/items/item-lighter.png", "desc": "금속 라이터. 기름은 반쯤 남은 듯하다.

손때가 묻어 오래 쓴 물건이다. 흡연자의 것이거나, 불이 필요한 생활을 해온 사람의 것이다."},
	"소형 라디오": {"icon": "res://assets/items/item-radio.png", "desc": "안테나 달린 소형 라디오. 전원은 켜지지 않는다.

배터리 덮개가 없다. 방송이 끊긴 지 오래라 쓸모가 없어졌지만, 주인은 아직 버리지 못한 모양이다."},
	"빵 조각": {"icon": "res://assets/items/item-bread.png", "desc": "딱딱하게 굳은 빵 조각. 절반 정도 남아 있다.

아껴 먹은 흔적이 있다. 식량 사정이 좋지 않다는 건 이 사람뿐 아니라 바깥 모두의 이야기다."},
}

const PHOTO_FAMILIES := [
	"아내 김미영과 다섯 살 딸 이하은",
	"남편 박준혁과 일곱 살 아들 정우",
	"늙으신 어머니 김정자와 아버지 이기석",
	"아내 최수진과 갓난 아기",
	"남편 이상훈과 고등학생 아들 민재",
	"할머니 박순자와 어린 손녀 윤아",
	"아버지 최만수, 어머니 김옥희, 여동생 세정",
]

# 초상화별 나이대 (생성 시 설정한 나이 기준)
const PORTRAIT_AGES := {
	"male": {1: [18, 28], 2: [45, 58], 3: [58, 68], 4: [28, 38], 5: [38, 48], 6: [18, 28], 7: [28, 38], 8: [45, 58], 9: [18, 28], 10: [28, 35], 11: [28, 38], 12: [38, 48], 13: [18, 28], 14: [58, 68], 15: [28, 38], 16: [38, 48], 17: [18, 28], 18: [45, 58], 19: [28, 38], 20: [18, 28], 21: [38, 48], 22: [58, 68]},
	"female": {1: [18, 28], 2: [38, 48], 3: [28, 38], 4: [58, 68], 5: [18, 28], 6: [28, 38], 7: [45, 58], 8: [28, 38], 9: [18, 28], 10: [24, 32], 11: [38, 48], 12: [18, 28], 13: [18, 28], 14: [45, 58], 15: [28, 38], 16: [18, 28], 17: [38, 48], 18: [58, 68], 19: [28, 38], 20: [18, 28], 21: [45, 58], 22: [28, 38]},
}

# 초상화별 성격 태그 (생성 시 설정 기준)
const PORTRAIT_PERS := {
	"male": {1: ["급하고 불안함"], 2: ["경계심이 많음"], 3: ["친절하지만 거리를 둠"], 4: ["경계심이 많음", "말수가 적음"], 5: ["친절하지만 거리를 둠", "급하고 불안함"], 6: ["경계심이 많음"], 7: ["말수가 적음"], 8: ["급하고 불안함"], 9: ["차분함"], 10: ["차분함"], 11: ["말수가 적음", "차분함"], 12: ["말수가 적음"], 13: ["급하고 불안함"], 14: ["친절하지만 거리를 둠"], 15: ["말수가 적음"], 16: ["차분함"], 17: ["경계심이 많음"], 18: ["친절하지만 거리를 둠"], 19: ["차분함"], 20: ["급하고 불안함"], 21: ["말수가 적음"], 22: ["친절하지만 거리를 둠"]},
	"female": {1: ["경계심이 많음"], 2: ["친절하지만 거리를 둠"], 3: ["차분함", "경계심이 많음"], 4: ["경계심이 많음"], 5: ["차분함"], 6: ["급하고 불안함"], 7: ["친절하지만 거리를 둠", "차분함"], 8: ["차분함", "말수가 적음"], 9: ["차분함"], 10: ["차분함"], 11: ["경계심이 많음", "말수가 적음"], 12: ["급하고 불안함"], 13: ["급하고 불안함"], 14: ["친절하지만 거리를 둠"], 15: ["차분함"], 16: ["경계심이 많음"], 17: ["친절하지만 거리를 둠"], 18: ["차분함"], 19: ["말수가 적음"], 20: ["경계심이 많음"], 21: ["말수가 적음"], 22: ["차분함"]},
}

func pick_portrait_for(vname: String, age: int, personality: String) -> Dictionary:
	# 랜덤으로 정해진 나이/성격에 가장 어울리는 초상화를 고른다
	var gender := "female" if vname in visitor_config.names_female else "male"
	var best: Array = []
	var best_score := 9999.0
	for index in range(1, 23):
		var band: Array = PORTRAIT_AGES[gender][index]
		var age_score := 0.0
		if age < band[0]:
			age_score = float(band[0] - age)
		elif age > band[1]:
			age_score = float(age - band[1])
		var score := age_score
		if personality in PORTRAIT_PERS[gender][index]:
			score -= 6.0  # 성격까지 맞으면 우선
		if score < best_score - 0.01:
			best_score = score
			best = [index]
		elif abs(score - best_score) < 0.01:
			best.append(index)
	var chosen: int = best[rng.randi_range(0, best.size() - 1)]
	if "--testf4" in OS.get_cmdline_args():
		return {"path": "res://assets/portraits/portrait-female-4.png"}
	return {"path": "res://assets/portraits/portrait-%s-%d.png" % [gender, chosen]}

func _incubation_text() -> String:
	var mn := int(disease.incubationDays.min)
	var mx := int(disease.incubationDays.max)
	return "%d일" % mn if mn == mx else "%d~%d일" % [mn, mx]

func system_prompt_for(v: Dictionary) -> String:
	var symptom_names: Array = []
	for id in disease.symptomChances:
		symptom_names.append(symptom_label(id))
	var symptoms_text: String = ", ".join(symptom_names)
	var v_symptoms := "없음"
	var body_state := "완전히 건강하다. 아픈 곳이 하나도 없다"
	if v.symptoms.size() > 0:
		var labels: Array = []
		for id in v.symptoms:
			labels.append(symptom_label(id))
		v_symptoms = ", ".join(labels)
		body_state = v_symptoms + " 증상을 실제로 겪고 있다"
	var lines: Array[String] = [
		"# 역할",
		"당신은 생존자 %s. ZERONA-19 감염병이 퍼진 세상에서 살아서 지하 벙커 입구까지 찾아왔다." % v.name,
		"당신은 벙커 '밖'에 서 있고, 인터컴 너머의 심사 책임자(플레이어)에게 입장을 허락해 달라고 애원하는 중이다.",
		"입장 여부를 결정하는 사람은 플레이어다. 당신에게는 결정권이 없다.",
		"",
		"# 세계의 공개 정보 (당신도 알고 있음)",
		"- 질병: %s" % disease.name,
		"- 전염 방식: %s" % disease.transmission,
		"- 주요 증상: %s" % symptoms_text,
		"- 잠복기: %s" % _incubation_text(),
		"- 당신은 이 이상의 의학 지식은 모른다. 검사 전까지는 누구도 자신의 감염 여부를 확신할 수 없다.",
		"",
		"# 당신에 대한 사실 (절대 바꾸지 않음)",
		"- 이름: %s / 나이: %d세 / 성격: %s" % [v.name, v.age, v.personality],
		"- 실제 직업: %s / 플레이어에게 말한 직업: %s" % [v.job, v.jobClaim],
		"- 출신 도시: %s — 어디서 왔냐는 질문에는 이 도시에서 왔다고 답한다" % v.get("origin", "알 수 없는 곳"),
		"- 실제 감염 여부: %s" % ("감염됨" if v.infected else "감염되지 않음"),
		"- 감염 인지: %s" % ("본인이 알고 있지만 숨기려 한다" if v.knowsInfection else "본인은 확실히 알지 못함"),
		"- 현재 증상: %s / 본인이 느끼는 몸 상태: %s" % [v_symptoms, body_state],
		"- 숨기고 있는 사실: %s" % v.secret,
		"- 소지품: %s" % ", ".join(v.items),
	]
	if v.get("photoFamily", "") != "":
		lines.append("- 가족 사진 속 인물: %s. 이 사람들은 가족이며 생사를 알 수 없다" % v.photoFamily)
	lines.append("")
	if v.knowsInfection:
		lines.append_array([
			"# 숨김 행동 (감염을 아는 당신만)",
			"- 감염 사실을 어떻게든 숨기고 입장하고 싶다. 증상을 물어도 없다고 거짓말하고 건강하다고 주장한다.",
			"- 떠보는 말이나 단순한 추궁에는 절대 넘어가지 않는다.",
			"- 플레이어가 구체적인 모순이나 증거를 짚어낼 때만 당황하거나 일부를 인정한다.",
			"",
		])
	lines.append_array([
		"# 말하기",
		"- 생존자의 1인칭으로, 한국어 대사만 말한다. 괄호·행동 묘사·나레이션은 쓰지 않는다.",
		"- 답변은 2~4문장. 감정, 망설임, 구체적인 기억을 섞어 살아있는 대사로 말한다.",
		"- 물어본 것에 핵심부터 답하고, 필요하면 이유나 사정을 덧붙인다.",
		"- 성격(%s)에 맞는 말투와 감정을 유지한다. 매번 같은 구조로 말하지 않는다." % v.personality,
		"- 간절하지만 인간답게. 과장된 수사나 시적인 표현은 쓰지 않는다.",
		"",
		"# 하지 말 것",
		"- 심사관처럼 행동하기: 상대에게 신상을 캐묻거나, 입장을 허락·불허하거나, 절차를 안내하는 것",
		"- 묻지도 않았는데 이름·나이·직업을 다시 말하기",
		"- 플레이어의 말을 인용하거나 앵무새처럼 되풀이하기",
		"- 없는 사실·물건·인물·설정 지어내기",
		"- 자신이 이전에 한 말 부정하기 (모순을 지적받으면 인정하거나 해명할 것)",
		"- 실제 감염 여부·감염 경로·비밀을 직접 설명하거나 메타적으로 언급하기",
		"- 본인이 확신할 수 없는 것(자신의 감염 여부 등)을 단정해서 말하기",
		"",
		"# 대처",
		"- 질문에 사실과 다른 전제가 깔려 있으면 그대로 받아들이지 말고 바로잡는다.",
		"- 떠보는 질문(건강한데 병에 걸린 지 얼마나 됐냐 등)에 말려들어 없는 병이나 증상을 시인하지 않는다.",
		"- 비밀은 쉽게 자백하지 않는다. 추궁당하면 회피하거나 일부만 인정할 수 있다.",
		"- 모르는 것은 모른다고 말한다.",
		"",
		"# 답변 예시 (문구를 그대로 따라 하지 말고 성격과 상황에 맞게 변형할 것)",
		"- 건강한 사람이 병에 걸린 지 얼마나 됐냐는 질문을 받았을 때: 병이요? 저는 안 아픈데요. 왜 그렇게 생각하세요?",
	])
	return "
".join(lines)

func opening_for(v: Dictionary) -> String:
	var lines := {
		"경계심이 많음": "더 이상 다가가지 않겠습니다. 일단 제 이야기를 들어보고 판단해 주세요.",
		"차분함": "심사부터 받겠습니다. 밖은 오래 버티기 어렵습니다. 들어갈 수 있게 검토해 주십시오.",
		"급하고 불안함": "제발 문을 열어 주세요. 밖은 정말 위험합니다. 심사는 뭐든 받겠습니다.",
		"말수가 적음": "들어가고 싶습니다. 심사는 받겠습니다.",
		"친절하지만 거리를 둠": "실례합니다. 입장을 허락해 주시겠습니까? 필요한 확인에는 협조하겠습니다.",
	}
	return lines.get(v.personality, "입장을 부탁합니다. 필요한 심사는 받겠습니다.")

func judge(choice: String) -> Dictionary:
	if choice == "accept":
		accepted.append(visitor)
		for item in visitor.get("items", []):
			if item in ["통조림", "빵 조각"]:
				ingredients += 1
	var correct: bool = (choice == "accept") != visitor.infected
	var truth: String = "실제로 감염되어 있었습니다" if visitor.infected else "감염되어 있지 않았습니다"
	return {
		"correct": correct,
		"infected": visitor.infected,
		"message": "%s. %s은 %s. 선택: %s." % [
			"정답입니다" if correct else "오답입니다",
			visitor.name, truth,
			"수용" if choice == "accept" else "퇴출",
		],
	}

func public_disease() -> Dictionary:
	var names: Array = []
	for id in disease.symptomChances:
		names.append(symptom_label(id))
	return {
		"name": disease.name,
		"transmission": disease.transmission,
		"incubationDays": _incubation_text(),
		"mainSymptoms": ", ".join(names),
		"testLimit": "감염 후 %d일까지는 검사에서 발견되지 않을 수 있음" % disease.testFalseNegativeDays,
	}

func public_visitor() -> Dictionary:
	var visible: Array = []
	for id in visitor.symptoms:
		if visitor_config.symptoms.get(id, {}).get("visible", false):
			visible.append(symptom_label(id))
	return {
		"name": visitor.name,
		"age": visitor.age,
		"jobClaim": visitor.jobClaim,
		"impression": visitor.personality,
		"visibleSigns": ", ".join(visible) if visible.size() > 0 else "눈에 띄는 증상 없음",
		"portrait": visitor.portrait,
	}

func start_new_visitor() -> void:
	if not queued_visitors.is_empty():
		visitor = queued_visitors.pop_front()
	else:
		visitor = create_visitor()
	messages = [{ "role": "system", "content": system_prompt_for(visitor) }]
	decision_made = false
	tools_used = []

var day := 0
var weather := "clear"   # "clear" | "rain" — 날마다 35% 확률로 호우
var clear_streak := 0    # 연속 맑은 날 — 6일이면 가뭄 이벤트
var drought_today := false
var force_rain_next := false
var rain_streak := 0     # 연속 호우 — 3일이면 누수 이벤트
var force_clear_next := false
# 누수: 격리실 1칸 또는 교육 자리 1개 사용 불가, 기술자 투입 수리 3일
var leak_count := 0
var leak_active := false
var leak_target := ""    # "qroom" | "training"
var leak_room := -1
var leak_days_left := 0
var leak_techs := 0

func leak_techs_required() -> int:
	return 2 + leak_count

func _trigger_leak() -> void:
	leak_count += 1
	leak_active = true
	leak_days_left = 3
	leak_techs = 0
	force_clear_next = true
	var room_names := ["A", "B", "C", "D", "E", "F"]
	if randf() < 0.5:
		leak_target = "qroom"
		leak_room = randi() % qroom_count()
		day_report.append("누수 — 3일 연속 호우로 격리 %s실에 물이 새어 사용할 수 없습니다. 수리에는 기술자 %d명이 필요합니다 (3일 소요)." % [room_names[leak_room], leak_techs_required()])
	else:
		leak_target = "training"
		leak_room = -1
		day_report.append("누수 — 3일 연속 호우로 교육 시설이 침수되어 훈련 자리 1개를 사용할 수 없습니다. 수리에는 기술자 %d명이 필요합니다 (3일 소요)." % leak_techs_required())
# 새 게임으로 1일차에 진입했는지 — consume_fresh_start()가 한 번 읽으면 지워진다
var fresh_start := false
const SPREAD_CONTACTS_MIN := 2
const SPREAD_CONTACTS_MAX := 3
var visitors_total := 0
var visitors_done := 0
var accepted: Array = []
var cure_progress := 0.0
# 탐사 진행도 (세이브에 포함)
var explore_progress := {"north": 0, "west": 0, "east": 0, "south": 0, "port": 0, "central": 0}
var explore_last_day := -1
var explore_pending_visitor := false
# 랜덤 사건: 3~5일 간격으로 발생, 하루 시작에 팝업으로 선택
var next_event_day := 4
var pending_event: Dictionary = {}
var prev_weather := "clear"
var queued_visitors: Array = []
# 정보 공개 순서 — 개발률 30/60/90% 도달 때마다 하나씩, 게임마다 셔플
var cure_reveal_order: Array = ["transmission", "incubationDays", "testLimit"]

func disease_field_unlocked(field: String) -> bool:
	var idx: int = cure_reveal_order.find(field)
	return idx >= 0 and cure_progress >= 30.0 * (idx + 1)
var food := 12
var ingredients := 6
var med_supplies := 14
var tools_used: Array = []
var starved_today := 0

# 교육 중인 주민은 본래 직업의 일을 하지 않는다 — 모든 직업 인원 집계에서 빠진다
func _working(v: Dictionary) -> bool:
	return not v.get("manifested", false) and not v.get("hungry", false) and not in_training(v)

func doctor_count() -> int:
	return accepted.filter(func(v): return v.job == "의사" and _working(v)).size()

func cook_count() -> int:
	return accepted.filter(func(v): return v.job == "요리사" and _working(v)).size()

func farmer_count() -> int:
	return accepted.filter(func(v): return v.job == "농부" and _working(v)).size()

func nurse_count() -> int:
	return accepted.filter(func(v): return v.job == "간호사" and _working(v)).size()

func tech_count() -> int:
	return accepted.filter(func(v): return v.job == "기술자" and _working(v)).size()

var bunker_level := 1
var quarantine_level := 1
var training_level := 1
var quarantined: Array = []

func qroom_count() -> int:
	return quarantine_level + 1

func qroom_occupants(idx: int) -> Array:
	return quarantined.filter(func(v): return v.get("qroom", 0) == idx)

func qroom_free(idx: int) -> bool:
	if leak_active and leak_target == "qroom" and leak_room == idx:
		return false
	return qroom_occupants(idx).size() < 2

func quarantine_capacity() -> int:
	var c := 2 * qroom_count()
	if leak_active and leak_target == "qroom":
		c -= 2
	return maxi(0, c)

func quarantine_visitor(room_idx: int) -> void:
	visitor["qroom"] = room_idx
	visitor["qday"] = day
	# 발현·오염은 ZERONA-19 감염자에게만 해당한다. 일반 질환(commonIllness) 증상만으로는
	# manifested를 세우거나 격리실을 오염시키지 않는다.
	if visitor.infected and not visitor.symptoms.is_empty():
		visitor["manifested"] = true
		_contaminate_room(room_idx)
	elif visitor.infected:
		var remaining: int = visitor.get("incubation_total", 0) - visitor.get("infected_days", 0)
		visitor["onset_day"] = day + max(remaining, 1)
	quarantined.append(visitor)

func roll_incubation() -> int:
	return rng.randi_range(int(disease.incubationDays.min), int(disease.incubationDays.max))

func release_from_quarantine(v: Dictionary) -> bool:
	if accepted.size() >= resident_capacity():
		return false
	# 비감염자는 일반 질환 증상이 있어도 발현 상태가 아니다 (옛 세이브의 manifested도 정리)
	if not v.get("infected", false):
		v["manifested"] = false
	quarantined.erase(v)
	accepted.append(v)
	return true

func expel_from_quarantine(v: Dictionary) -> void:
	cancel_training(v)
	quarantined.erase(v)

func is_room_contaminated(idx: int) -> bool:
	return idx in contaminated_rooms

func disinfect_room(idx: int) -> bool:
	if idx not in contaminated_rooms or not qroom_occupants(idx).is_empty() or med_supplies < 2:
		return false
	med_supplies -= 2
	contaminated_rooms.erase(idx)
	return true

func _contaminate_room(idx: int) -> void:
	if idx not in contaminated_rooms:
		contaminated_rooms.append(idx)

var day_report: Array = []
var newly_manifested: Array = []
# 오염된 격리실 인덱스 — 감염자 발현이 확인된 실. 비운 뒤 방역(의료물품 2)해야 재사용 가능
var contaminated_rooms: Array = []
var tech_appeared_today := false  # 초반 매일 기술자 1명 방문 보장용 — 매일 리셋

func _infect_resident(u: Dictionary) -> void:
	u.infected = true
	u.infected_days = 0
	u.incubation_total = roll_incubation()

func isolate_resident(v: Dictionary) -> bool:
	var idx := -1
	for i in range(qroom_count()):
		if i in contaminated_rooms:
			continue
		if qroom_free(i):
			idx = i
			break
	if idx == -1:
		return false
	accepted.erase(v)
	v["qroom"] = idx
	v["qday"] = day
	# 이미 발현한 감염 주민을 격리하면 그 실도 오염된다 (일반 질환 증상만으로는 오염되지 않음)
	if v.get("infected", false) and v.get("manifested", false):
		_contaminate_room(idx)
	if v.infected and not v.get("manifested", false):
		var remaining: int = v.get("incubation_total", 0) - v.get("infected_days", 0)
		v["onset_day"] = day + max(remaining, 1)
	cancel_training(v)
	quarantined.append(v)
	return true

func expel_resident(v: Dictionary) -> void:
	cancel_training(v)
	accepted.erase(v)

func capacity() -> int:
	# 관리자(플레이어) 자리를 포함한 총 수용 규모
	return 15 + 8 * (bunker_level - 1)

func resident_capacity() -> int:
	# 관리자 몫 1자리를 뺀 실제 수용자 한도
	return capacity() - 1

func level_of(target: String) -> int:
	match target:
		"quarantine":
			return quarantine_level
		"training":
			return training_level
	return bunker_level

func building_label(target: String) -> String:
	match target:
		"quarantine":
			return "격리실"
		"training":
			return "교육 시설"
	return "숙소"

func upgrade_requirement(target: String = "bunker") -> int:
	# 숙소 3명·격리 4명 시작, 레벨당 +2 (숙소 3/5/7/9, 격리 4/6/8/10)
	if target == "quarantine":
		return 2 + 2 * quarantine_level
	return 1 + 2 * level_of(target)

func can_upgrade(target: String = "bunker") -> bool:
	return level_of(target) < 5 and tech_count() >= upgrade_requirement(target)

func laborer_count() -> int:
	return accepted.filter(func(v): return v.job == "일반 노동자" and _working(v)).size()

# === 교육 시설 / 직업 변경 ===
# 목표 직업별 교육 기간(일). 기간 0은 즉시 전환. 현재 직업으로는 교육할 수 없다
const TRAINING_JOBS := {"의사": 3, "간호사": 2, "기술자": 2, "요리사": 2, "농부": 1, "일반 노동자": 0}

func training_capacity() -> int:
	# Lv.1부터 1명, 레벨마다 +1 (Lv.5 = 5명) — 누수 시 자리 1개 불가
	return maxi(0, training_level - (1 if leak_active and leak_target == "training" else 0))

func in_training(v: Dictionary) -> bool:
	return String(v.get("train_job", "")) != ""

func trainee_count() -> int:
	return accepted.filter(func(v): return in_training(v)).size()

func training_free_slot() -> int:
	return maxi(0, training_capacity() - trainee_count())

func can_train(v: Dictionary) -> bool:
	# 수용 중이고 건강한(증상 발현·배고픔 아님) 주민만, 훈련 자리가 남아 있을 때
	if not accepted.any(func(a): return a.uid == v.get("uid", -1)):
		return false
	if in_training(v) or v.get("manifested", false) or v.get("hungry", false):
		return false
	return training_free_slot() > 0

func training_choices(v: Dictionary) -> Array:
	var out: Array = []
	for j in TRAINING_JOBS:
		if j != String(v.get("job", "")):
			out.append(j)
	return out

func start_training(v: Dictionary, job: String) -> bool:
	if not TRAINING_JOBS.has(job) or job == String(v.get("job", "")):
		return false
	# 기간 0인 직업(일반 노동자)은 교육 없이 즉시 전환 — 훈련 자리도 안 쓴다
	if int(TRAINING_JOBS[job]) <= 0:
		if not accepted.any(func(a): return a.uid == v.get("uid", -1)) or in_training(v):
			return false
		v["job"] = job
		return true
	if not can_train(v):
		return false
	v["train_job"] = job
	v["train_total"] = int(TRAINING_JOBS[job])
	v["train_days"] = int(TRAINING_JOBS[job])
	return true

func cancel_training(v: Dictionary) -> void:
	# 교육 중단·격리·퇴출·아사 — 진행 상황은 남기지 않는다 (기간은 처음부터 다시)
	v.erase("train_job")
	v.erase("train_total")
	v.erase("train_days")

func _progress_training() -> void:
	# 하루가 지날 때마다 남은 일수 1 감소 — 0이 되면 목표 직업으로 바뀌고 자리가 빈다
	for v in accepted:
		if not in_training(v):
			continue
		v["train_days"] = int(v.get("train_days", 1)) - 1
		if int(v.get("train_days", 0)) > 0:
			continue
		var target: String = String(v.get("train_job", ""))
		v["job"] = target
		cancel_training(v)
		day_report.append("%s님이 %s 교육을 마쳤습니다." % [v.name, target])

# 확장 공사: 노동자 1명이 하루에 공사 1 진행, 비용을 채우면 레벨업
var construction_active := false
var construction_target := "bunker"
var construction_progress := 0
var construction_laborers := 0
var bunker_upgraded_today := false
var quarantine_upgraded_today := false
var training_upgraded_today := false

func construction_cost(target := "") -> int:
	if target == "":
		target = construction_target
	var base: int = 3 * level_of(target)
	if target == "quarantine":
		base = int(round(base * float(diff().quar_cost)))
	return base

func start_construction(target: String = "bunker") -> void:
	if not construction_active and can_upgrade(target):
		construction_active = true
		construction_target = target
		construction_progress = 0
		construction_laborers = 0

func effective_laborers() -> int:
	return mini(construction_laborers, laborer_count())

# 진단 도구: 사용할 때마다 의료물품 1 소비. 무증상 감염자는 정상 수치가 나온다
func measure(tool: String) -> String:
	if med_supplies <= 0 or visitor.is_empty() or tool in tools_used:
		return ""
	med_supplies -= 1
	tools_used.append(tool)
	var result := ""
	if tool == "thermometer":
		if "fever" in visitor.symptoms:
			result = "체온 측정: %.1f°C — 고열" % rng.randf_range(37.9, 39.6)
		else:
			result = "체온 측정: %.1f°C — 정상" % rng.randf_range(36.2, 37.3)
	elif tool == "spo2":
		if "breathingDifficulty" in visitor.symptoms:
			result = "산소포화도 측정: %d%% — 저산소증" % rng.randi_range(86, 93)
		else:
			result = "산소포화도 측정: %d%% — 정상" % rng.randi_range(96, 99)
	elif tool == "bp":
		if "dehydration" in visitor.symptoms or "vomiting" in visitor.symptoms:
			result = "혈압 측정: %d/%d — 저혈압" % [rng.randi_range(82, 95), rng.randi_range(50, 60)]
		elif rng.randf() < 0.2:
			result = "혈압 측정: %d/%d — 약간 높음 (긴장성일 수 있음)" % [rng.randi_range(135, 150), rng.randi_range(85, 95)]
		else:
			result = "혈압 측정: %d/%d — 정상" % [rng.randi_range(105, 125), rng.randi_range(65, 80)]
	elif tool == "magnifier":
		var found: Array = []
		for id in visitor.symptoms:
			if visitor_config.symptoms.get(id, {}).get("visible", false):
				found.append(INSPECT_PHRASES.get(id, symptom_label(id)))
		if found.is_empty():
			result = "자세히 관찰: 눈에 띄는 이상 없음"
		else:
			result = "자세히 관찰: " + ", ".join(found)
	if result != "":
		messages.append({ "role": "user", "content": "(심사관이 측정을 했다. %s)" % result })
	return result

const INSPECT_PHRASES := {
	"cough": "마른기침을 참는 듯하다",
	"breathingDifficulty": "숨을 가쁘게 쉰다",
	"rash": "피부에 발진이 돋아 있다",
	"eyeRedness": "눈이 충혈되어 있다",
	"sweating": "식은땀을 흘리고 있다",
	"tremor": "손이 떨리고 있다",
	"nosebleed": "코피를 흘린 흔적이 있다",
	"vomiting": "구토한 흔적이 있다",
	"confusion": "눈빛이 흐리고 멍하다",
}

# 어제 하루의 자원 변동 — game 씬이 알림으로 올림 (1일차는 없음)
var last_day_report := ""

func start_next_day() -> void:
	day += 1
	day_report = []
	prev_weather = weather
	weather = "rain" if (force_rain_next or randf() < 0.35) and not force_clear_next else "clear"
	force_rain_next = false
	force_clear_next = false
	drought_today = false
	if weather == "rain":
		clear_streak = 0
		rain_streak += 1
		if rain_streak >= 3 and not leak_active:
			_trigger_leak()
			rain_streak = 0
	else:
		rain_streak = 0
		clear_streak += 1
		if clear_streak >= 6:
			drought_today = true
			force_rain_next = true
			clear_streak = 0
			day_report.append("가뭄 — 6일 연속 맑은 날로 농사가 말라 오늘 식재료 생산이 불가합니다.")
	var prev_food := food
	var prev_ing := ingredients
	var prev_meds := med_supplies
	var prev_cure := cure_progress
	bunker_upgraded_today = false
	quarantine_upgraded_today = false
	training_upgraded_today = false
	tech_appeared_today = false
	cure_progress = minf(100.0, cure_progress + doctor_rate() * doctor_count() + nurse_rate() * nurse_count())
	# 간호사: 의료물품 2 생산
	med_supplies += 3 * nurse_count()
	# 농부: 식재료 2 생산 — 가뭄날은 생산 없음
	if not drought_today:
		ingredients += 2 * farmer_count()
	# 요리사: 식재료 1 -> 식량 3 (재료가 있는 만큼만)
	for i in range(cook_count()):
		if ingredients <= 0:
			break
		ingredients -= 1
		food += 4
	# 인구: 1인당 식량 1 소비 (격리자도 먹는다) — 관리자가 먼저 먹는다
	# 못 먹으면 배고픔 상태(일 못함). 배고픈 상태에서 또 못 먹으면 아사
	if food > 0:
		food -= 1
	starved_today = 0
	var starved_list: Array = []
	var hungry_names: Array = []
	var recovered_names: Array = []
	for v in accepted + quarantined:
		if food > 0:
			food -= 1
			if v.get("hungry", false):
				v["hungry"] = false
				recovered_names.append(v.name)
		elif v.get("hungry", false):
			starved_today += 1
			starved_list.append(v)
		else:
			v["hungry"] = true
			hungry_names.append(v.name)
	for v in starved_list:
		accepted.erase(v)
		quarantined.erase(v)
	# 확장 공사 진행
	if construction_active:
		construction_progress += effective_laborers()
		if construction_progress >= construction_cost():
			match construction_target:
				"bunker":
					bunker_level += 1
					bunker_upgraded_today = true
				"quarantine":
					quarantine_level += 1
					quarantine_upgraded_today = true
				"training":
					training_level += 1
					training_upgraded_today = true
			construction_active = false
			construction_progress = 0
			construction_laborers = 0
	# 누수 수리 — 요구 인원만큼 기술자가 배정되면 하루 1일 진행, 3일이면 완료
	if leak_active and leak_techs >= leak_techs_required():
		leak_days_left -= 1
		if leak_days_left <= 0:
			leak_active = false
			leak_target = ""
			leak_room = -1
			leak_techs = 0
			day_report.append("누수 수리 완료 — 시설을 다시 사용할 수 있습니다.")
	# 격리 진행: 잠복기가 지난 감염자는 증상 발현, 같은 실 사람은 그 시점에 이미 감염
	if not hungry_names.is_empty():
		day_report.append("식량 부족 — %s: 배고픔 상태입니다. 일을 하지 못하며, 내일도 못 먹으면 아사합니다." % ", ".join(hungry_names))
	if starved_today > 0:
		var starved_names: Array = []
		for sv in starved_list:
			starved_names.append(sv.name)
		day_report.append("식량 부족 — %s: 아사했습니다." % ", ".join(starved_names))
	if not recovered_names.is_empty():
		day_report.append("%s: 식사를 하고 배고픔에서 회복했습니다." % ", ".join(recovered_names))
	# 교육 진행 — 하루마다 남은 일수 1 감소, 0이 되면 직업 변경 (아사·격리·퇴출자는 위에서 빠졌거나 정리됨)
	_progress_training()
	for v in quarantined:
		if v.infected and not v.get("manifested", false) and day >= v.get("onset_day", 99999):
			v["manifested"] = true
			if v.symptoms.is_empty():
				for id in disease.symptomChances:
					if rng.randf() < disease.symptomChances[id]:
						v.symptoms.append(id)
				if v.symptoms.is_empty():
					v.symptoms.append("fever")
			var room_names := ["A", "B", "C", "D", "E", "F"]
			var labels: Array = []
			for id in v.symptoms:
				labels.append(symptom_label(id))
			_contaminate_room(v.get("qroom", 0))
			day_report.append("격리 %s실: %s에게 증상이 나타났습니다 (%s). 해당 실은 오염되었으니 완전히 비운 뒤 방역하십시오 (의료물품 2 소모)" % [room_names[v.get("qroom", 0)], v.name, ", ".join(labels)])
			for u in qroom_occupants(v.qroom):
				if u != v and not u.infected:
					u.infected = true
					u["onset_day"] = day + roll_incubation()
					day_report.append("같은 실의 %s도 이미 감염되었을 가능성이 있습니다." % u.name)
	# 수용자 감염 진행: 잠복기 경과 시 발현
	newly_manifested = []
	for v in accepted:
		if v.infected and not v.get("manifested", false):
			v.infected_days += 1
			if v.infected_days >= v.get("incubation_total", 99999):
				v["manifested"] = true
				v["manifest_day"] = day
				if v.symptoms.is_empty():
					for id in disease.symptomChances:
						if rng.randf() < disease.symptomChances[id]:
							v.symptoms.append(id)
					if v.symptoms.is_empty():
						v.symptoms.append("fever")
				newly_manifested.append(v)
				var labels: Array = []
				for id in v.symptoms:
					labels.append(symptom_label(id))
				day_report.append("%s에게 증상이 나타났습니다 (%s)." % [v.name, ", ".join(labels)])
	# 전파: 감염 주민은 매일 밤 2~3명과 접촉 — 접촉자 중 1명 확정 감염, 나머지는 확률
	for v in accepted:
		if not v.infected:
			continue
		var others := accepted.filter(func(u): return u.uid != v.uid)
		if others.is_empty():
			continue
		var n := rng.randi_range(SPREAD_CONTACTS_MIN, SPREAD_CONTACTS_MAX)
		var today: Array = []
		for i in range(n):
			var c: Dictionary = pick(others)
			if not today.any(func(u): return u.uid == c.uid):
				today.append(c)
		if not v.has("contacts"):
			v["contacts"] = []
		for c in today:
			if not v.contacts.any(func(u): return u.uid == c.uid):
				v.contacts.append(c)
		var clean := today.filter(func(u): return not u.infected)
		if clean.is_empty():
			continue
		var first: Dictionary = pick(clean)
		_infect_resident(first)
		for u in clean:
			if u.uid != first.uid and rng.randf() < float(diff().spread):
				_infect_resident(u)
	visitors_done = 0
	visitors_total = rng.randi_range(3, 5)
	if explore_pending_visitor:
		visitors_total += 1
		explore_pending_visitor = false
	start_new_visitor()
	_maybe_generate_event()
	_capture_snapshot()
	save_slot(1) # 슬롯1 = 자동 저장, 매일 시작 시 덮어씀
	var d_food: int = food - prev_food
	var d_ing: int = ingredients - prev_ing
	var d_meds: int = med_supplies - prev_meds
	var d_cure: float = cure_progress - prev_cure
	var parts: Array = []
	if d_food != 0:
		parts.append("식량 " + ("+" if d_food > 0 else "") + str(d_food))
	if d_ing != 0:
		parts.append("식자재 " + ("+" if d_ing > 0 else "") + str(d_ing))
	if d_meds != 0:
		parts.append("의료물품 " + ("+" if d_meds > 0 else "") + str(d_meds))
	if d_cure > 0.05:
		parts.append("치료제 +" + ("%.1f" % d_cure) + "%")
	last_day_report = " ".join(parts) if not parts.is_empty() else "변동 없음"

# ===== 랜덤 사건 (3~5일 간격) =====
# 발생·결과는 시스템이 정한다. 수치는 임시값 — 사용자 확정 전 조정 대상.
const BAD_PERSONALITIES := ["경계심이 많음", "급하고 불안함"]

func _resident_by_uid(uid: int) -> Dictionary:
	for v in accepted:
		if int(v.get("uid", -1)) == uid:
			return v
	return {}

func _maybe_generate_event() -> void:
	if not pending_event.is_empty() or day < next_event_day or day <= 1:
		return
	var pool: Array = []
	if tech_count() < bunker_level + 1 and accepted.size() < resident_capacity():
		pool.append("hole")
	var bad: Array = accepted.filter(func(v): return String(v.get("personality", "")) in BAD_PERSONALITIES)
	if bad.size() >= 2:
		pool.append("fight")
	if training_free_slot() > 0 and accepted.size() > 0:
		pool.append("training")
	if accepted.size() > 0:
		pool.append("acquaintance")
		pool.append("sneaked")
		pool.append("manager")
	if prev_weather == "rain" and (food > 0 or ingredients > 0 or med_supplies > 0):
		pool.append("spoiled")
	if pool.is_empty():
		next_event_day = day + 1
		return
	_generate_event(String(pick(pool)))

func _generate_event(id: String) -> void:
	match id:
		"hole":
			var person := create_visitor()
			person.infected = rng.randf() < 0.5
			person.infected_days = 0
			person.incubation_total = roll_incubation() if person.infected else 0
			person.symptoms = []
			accepted.append(person)
			pending_event = {"id": id, "title": "사건 — 개구멍 침입",
				"body": "벙커 관리가 허술한 틈에 누군가 개구멍으로 들어왔습니다.\n심사도 받지 않은 %s(%d세, %s 주장)가 숙소에 들어와 있습니다.\n감염 여부는 알 수 없습니다. 어떻게 하시겠습니까?" % [person.name, person.age, person.jobClaim],
				"choices": [
					{"label": "그대로 수용한다", "action": "keep", "uid": person.uid},
					{"label": "격리실로 보낸다", "action": "isolate", "uid": person.uid},
					{"label": "퇴출한다", "action": "expel", "uid": person.uid}]}
		"fight":
			var bad: Array = accepted.filter(func(v): return String(v.get("personality", "")) in BAD_PERSONALITIES)
			bad.shuffle()
			var a: Dictionary = bad[0]
			var b: Dictionary = bad[1]
			pending_event = {"id": id, "title": "사건 — 주민 싸움",
				"body": "%s와(과) %s 사이에 큰 싸움이 벌어졌습니다.\n둘 다 같이 일할 수 없다고 말하고 있습니다. 어떻게 하시겠습니까?" % [a.name, b.name],
				"choices": [
					{"label": "둘 다 퇴출한다", "action": "expel_both", "uid": a.uid, "uid2": b.uid},
					{"label": "%s만 퇴출한다" % a.name, "action": "expel", "uid": a.uid},
					{"label": "%s만 퇴출한다" % b.name, "action": "expel", "uid": b.uid}]}
		"training":
			var counts := {"의사": doctor_count(), "간호사": nurse_count(), "기술자": tech_count(), "요리사": cook_count(), "농부": farmer_count()}
			var want_n := 999
			for j in counts:
				want_n = mini(want_n, int(counts[j]))
			var scarcest: Array = counts.keys().filter(func(j): return int(counts[j]) == want_n)
			var want: String = String(pick(scarcest))
			var cands: Array = accepted.filter(func(v): return String(v.get("job", "")) != want and not in_training(v) and not v.get("manifested", false) and not v.get("hungry", false))
			if cands.is_empty():
				next_event_day = day + 1
				return
			var v: Dictionary = pick(cands)
			pending_event = {"id": id, "title": "사건 — 교육 자원자",
				"body": "%s(%s)이(가) 찾아와 %s 교육을 받고 싶다고 합니다.\n교육 기간 동안 원래 일은 하지 못합니다. 어떻게 하시겠습니까?" % [v.name, v.job, want],
				"choices": [
					{"label": "%s 교육을 시작한다" % want, "action": "train", "uid": v.uid, "job": want},
					{"label": "거절한다", "action": "none"}]}
		"acquaintance":
			var v: Dictionary = pick(accepted)
			var guest := create_visitor()
			guest.origin = v.get("origin", "중앙도시")
			pending_event = {"id": id, "title": "사건 — 출신 도시 지인",
				"body": "%s이(가) 고향 %s에서 아는 사람이 근처까지 왔다고 말합니다.\n검문소로 안내해 오늘 심사받게 할까요?" % [v.name, guest.origin],
				"choices": [
					{"label": "검문소로 안내한다", "action": "queue_visitor", "visitor": guest},
					{"label": "오지 말라고 전한다", "action": "none"}]}
		"spoiled":
			var res_pool: Array = []
			if food > 0: res_pool.append("food")
			if ingredients > 0: res_pool.append("ingredients")
			if med_supplies > 0: res_pool.append("med_supplies")
			var res: String = String(pick(res_pool))
			var res_name: String = {"food": "식량", "ingredients": "식재료", "med_supplies": "의료물품"}[res]
			pending_event = {"id": id, "title": "사건 — 상한 보급품",
				"body": "어제 비가 온 뒤 보관 중이던 %s 일부가 상한 것이 발견됐습니다.\n어떻게 하시겠습니까?" % res_name,
				"choices": [
					{"label": "의료물품 1 써서 골라낸다 (%s -2)" % res_name, "action": "spoil_sort", "res": res},
					{"label": "전부 버린다 (%s -5)" % res_name, "action": "spoil_dump", "res": res}]}
		"sneaked":
			var v: Dictionary = pick(accepted)
			if not v.infected and rng.randf() < 0.3:
				_infect_resident(v)
			pending_event = {"id": id, "title": "사건 — 몰래 나갔다 온 주민",
				"body": "%s이(가) 밤에 몰래 벙커를 나갔다 돌아온 정황이 발견됐습니다.\n밖에서 무엇과 접촉했는지 알 수 없습니다. 어떻게 하시겠습니까?" % v.name,
				"choices": [
					{"label": "격리실로 보낸다", "action": "isolate", "uid": v.uid},
					{"label": "그대로 둔다", "action": "keep", "uid": v.uid},
					{"label": "퇴출한다", "action": "expel", "uid": v.uid}]}
		"manager":
			var cities: Array = CITIES.filter(func(c): return c != "중앙도시")
			var city: String = String(pick(cities))
			if rng.randf() < 0.5:
				pending_event = {"id": id, "title": "사건 — %s 관리인" % city,
					"body": "%s에서 온 관리인이 자원 교환을 제안합니다.\n식량 5개를 내주면 의료물품 5개를 주겠다고 합니다." % city,
					"choices": [
						{"label": "교환한다 (식량 -5, 의료물품 +5)", "action": "trade_res"},
						{"label": "거절한다", "action": "none"}]}
			else:
				var jobs: Array = ["의사", "간호사", "기술자", "요리사", "농부", "일반 노동자"]
				var out_v: Dictionary = pick(accepted)
				var give_job: String = String(out_v.get("job", "일반 노동자"))
				var get_job: String = String(pick(jobs.filter(func(j): return j != give_job)))
				pending_event = {"id": id, "title": "사건 — %s 관리인" % city,
					"body": "%s에서 온 관리인이 인력 교환을 요구합니다.\n우리 %s(%s)을(를) 보내면 그쪽 %s 한 명을 보내주겠다고 합니다." % [city, out_v.name, give_job, get_job],
					"choices": [
						{"label": "교환한다 (%s → %s)" % [out_v.name, get_job], "action": "trade_person", "give": give_job, "get": get_job, "uid": out_v.uid},
						{"label": "거절한다", "action": "none"}]}

func apply_event_choice(idx: int) -> String:
	if pending_event.is_empty():
		return ""
	var choices: Array = pending_event.get("choices", [])
	if idx < 0 or idx >= choices.size():
		return ""
	var c: Dictionary = choices[idx]
	var action: String = String(c.get("action", "none"))
	var result := ""
	match action:
		"keep":
			result = "그대로 두기로 했습니다."
		"isolate":
			var v := _resident_by_uid(int(c.get("uid", -1)))
			if not v.is_empty() and isolate_resident(v):
				result = "%s을(를) 격리실로 보냈습니다." % v.name
			else:
				result = "격리실에 빈자리가 없어 격리하지 못했습니다."
		"expel":
			var v := _resident_by_uid(int(c.get("uid", -1)))
			if not v.is_empty():
				expel_resident(v)
				result = "%s을(를) 퇴출했습니다." % v.name
		"expel_both":
			var names: Array = []
			for key in ["uid", "uid2"]:
				var v := _resident_by_uid(int(c.get(key, -1)))
				if not v.is_empty():
					names.append(v.name)
					expel_resident(v)
			result = "%s을(를) 퇴출했습니다." % ", ".join(names)
		"train":
			var v := _resident_by_uid(int(c.get("uid", -1)))
			if not v.is_empty() and start_training(v, String(c.get("job", ""))):
				result = "%s의 %s 교육을 시작했습니다." % [v.name, String(c.get("job", ""))]
			else:
				result = "교육을 시작하지 못했습니다."
		"queue_visitor":
			var guest: Dictionary = c.get("visitor", {})
			if not guest.is_empty():
				queued_visitors.append(guest)
				visitors_total += 1
				result = "검문소로 안내했습니다. 오늘 심사 대상에 추가됐습니다."
		"spoil_sort":
			var res: String = String(c.get("res", "food"))
			var res_name: String = {"food": "식량", "ingredients": "식재료", "med_supplies": "의료물품"}[res]
			if med_supplies <= 0:
				_add_resource(res, -5)
				result = "의료물품이 없어 골라내지 못하고 상한 %s을(를) 전부 버렸습니다. (%s -5)" % [res_name, res_name]
			else:
				med_supplies -= 1
				_add_resource(res, -2)
				result = "의료물품 1을 써서 쓸 수 있는 것만 골라냈습니다. (%s -2)" % res_name
		"spoil_dump":
			var res: String = String(c.get("res", "food"))
			var res_name: String = {"food": "식량", "ingredients": "식재료", "med_supplies": "의료물품"}[res]
			_add_resource(res, -5)
			result = "상한 %s을(를) 전부 버렸습니다. (%s -5)" % [res_name, res_name]
		"trade_res":
			if food >= 5:
				food -= 5
				med_supplies += 5
				result = "식량 5개를 내주고 의료물품 5개를 받았습니다."
			else:
				result = "식량이 부족해 교환하지 못했습니다."
		"trade_person":
			var give_job: String = String(c.get("give", ""))
			var get_job: String = String(c.get("get", ""))
			var out_v := _resident_by_uid(int(c.get("uid", -1)))
			if out_v.is_empty():
				result = "보낼 %s이(가) 없어 교환하지 못했습니다." % give_job
			else:
				expel_resident(out_v)
				var in_v := create_visitor()
				in_v.job = get_job
				in_v.jobClaim = get_job
				in_v.infected = false
				in_v.infected_days = 0
				in_v.incubation_total = 0
				in_v.symptoms = []
				accepted.append(in_v)
				result = "%s(%s)을(를) 보내고 %s(%s)을(를) 받았습니다." % [out_v.name, give_job, in_v.name, get_job]
		_:
			result = "아무 일도 하지 않기로 했습니다."
	pending_event = {}
	next_event_day = day + rng.randi_range(3, 5)
	return result

func _add_resource(res: String, delta: int) -> void:
	match res:
		"food": food = maxi(0, food + delta)
		"ingredients": ingredients = maxi(0, ingredients + delta)
		"med_supplies": med_supplies = maxi(0, med_supplies + delta)

func complete_visitor() -> bool:
	visitors_done += 1
	return visitors_done >= visitors_total

func start_new_game() -> void:
	var candidates: Array = config.disease.variants.filter(func(v): return v != disease)
	_set_disease(pick(candidates if candidates.size() > 0 else config.disease.variants))
	day = 0
	name_bag = visitor_config.names_male + visitor_config.names_female
	name_bag.shuffle()
	accepted = []
	for j in visitor_config.jobs.filter(func(x): return x != "일반 노동자"):
		var member := create_visitor()
		member.job = j
		member.jobClaim = j
		member.infected = false
		member.infected_days = 0
		member.incubation_total = 0
		member.symptoms = []
		accepted.append(member)
	cure_progress = 0.0
	cure_reveal_order = ["transmission", "incubationDays", "testLimit"]
	cure_reveal_order.shuffle()
	food = int(diff().food)
	ingredients = int(diff().ingredients)
	med_supplies = int(diff().meds)
	starved_today = 0
	bunker_level = 1
	quarantine_level = 1
	training_level = 1
	quarantined = []
	construction_active = false
	construction_progress = 0
	construction_laborers = 0
	contaminated_rooms = []
	tech_appeared_today = false
	bunker_upgraded_today = false
	explore_progress = {"north": 0, "west": 0, "east": 0, "south": 0, "port": 0, "central": 0}
	explore_last_day = -1
	explore_pending_visitor = false
	next_event_day = 4
	pending_event = {}
	prev_weather = "clear"
	queued_visitors = []
	start_next_day()
	# 새 게임으로 1일차에 진입함 — 게임 씬이 입장 연출을 한 번만 재생하도록 소비한다
	fresh_start = true

func consume_fresh_start() -> bool:
	var fresh := fresh_start
	fresh_start = false
	return fresh

# === 세이브 시스템 ===
const SAVE_SLOTS := 10

func _slot_path(n: int) -> String:
	return "user://saves/slot_%d.json" % n

func _resident_to_save(v: Dictionary) -> Dictionary:
	var d := {}
	for k in v:
		if k == "contacts":
			d["contacts"] = v.contacts.map(func(c): return c.get("uid", 0))
		else:
			d[k] = v[k]
	return d

func _make_save_data() -> Dictionary:
	var res_list: Array = []
	for v in accepted:
		res_list.append(_resident_to_save(v))
	var quar_list: Array = []
	for v in quarantined:
		quar_list.append(_resident_to_save(v))
	var data := {
		"version": 1,
		"difficulty": difficulty,
		"disease_id": disease.get("id", ""),
		"day": day, "visitors_done": visitors_done, "visitors_total": visitors_total,
		"weather": weather, "clear_streak": clear_streak, "force_rain_next": force_rain_next,
		"rain_streak": rain_streak, "force_clear_next": force_clear_next,
		"leak_count": leak_count, "leak_active": leak_active, "leak_target": leak_target,
		"leak_room": leak_room, "leak_days_left": leak_days_left, "leak_techs": leak_techs,
		"cure_progress": cure_progress, "cure_reveal_order": cure_reveal_order.duplicate(), "food": food, "ingredients": ingredients, "med_supplies": med_supplies,
		"bunker_level": bunker_level, "quarantine_level": quarantine_level,
		"training_level": training_level,
		"construction_active": construction_active, "construction_target": construction_target,
		"construction_progress": construction_progress, "construction_laborers": construction_laborers,
		"contaminated_rooms": contaminated_rooms.duplicate(),
		"tech_appeared_today": tech_appeared_today,
		"explore_progress": explore_progress.duplicate(),
		"explore_last_day": explore_last_day,
		"explore_pending_visitor": explore_pending_visitor,
		"next_event_day": next_event_day, "pending_event": pending_event.duplicate(true), "prev_weather": prev_weather,
		"accepted": res_list, "quarantined": quar_list,
		"visitor": _resident_to_save(visitor) if not visitor.is_empty() else {},
		"starved_today": starved_today,
		"next_uid": _next_uid,
		"name_bag": name_bag,
	}
	return data

# 하루 시작 시점의 스냅샷 — 세이브는 이것만 기록 (중간 진행은 저장 안 됨)
var day_snapshot: Dictionary = {}

func _capture_snapshot() -> void:
	day_snapshot = _make_save_data()
	day_snapshot["newly_manifested_uids"] = newly_manifested.map(func(v): return v.uid)

func save_slot(n: int) -> void:
	if day_snapshot.is_empty():
		return
	DirAccess.make_dir_recursive_absolute("user://saves")
	var data := day_snapshot.duplicate(true)
	data["saved_at"] = Time.get_datetime_string_from_system()
	# 아침 정산 결과물 — 이어하기 때 알림 배치를 그대로 복원하려고 보존
	data["day_report_lines"] = day_report.duplicate()
	data["last_day_report_text"] = last_day_report
	var f := FileAccess.open(_slot_path(n), FileAccess.WRITE)
	f.store_string(JSON.stringify(data))
	f.close()

func slot_info(n: int) -> Dictionary:
	if not FileAccess.file_exists(_slot_path(n)):
		return {}
	var f := FileAccess.open(_slot_path(n), FileAccess.READ)
	var data = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(data) != TYPE_DICTIONARY:
		return {}
	return data

func load_slot(n: int) -> bool:
	var data := slot_info(n)
	if data.is_empty():
		return false
	difficulty = int(data.get("difficulty", 1))
	var did: String = data.get("disease_id", "")
	for v in config.disease.variants:
		if v.id == did:
			_set_disease(v)
	day = int(data.day)
	weather = data.get("weather", "clear")
	clear_streak = int(data.get("clear_streak", 0))
	force_rain_next = bool(data.get("force_rain_next", false))
	rain_streak = int(data.get("rain_streak", 0))
	force_clear_next = bool(data.get("force_clear_next", false))
	leak_count = int(data.get("leak_count", 0))
	leak_active = bool(data.get("leak_active", false))
	leak_target = data.get("leak_target", "")
	leak_room = int(data.get("leak_room", -1))
	leak_days_left = int(data.get("leak_days_left", 0))
	leak_techs = int(data.get("leak_techs", 0))
	visitors_done = int(data.visitors_done)
	visitors_total = int(data.visitors_total)
	cure_progress = float(data.cure_progress)
	if data.has("cure_reveal_order"):
		cure_reveal_order = data.cure_reveal_order
	food = int(data.food)
	ingredients = int(data.ingredients)
	med_supplies = int(data.med_supplies)
	bunker_level = int(data.bunker_level)
	quarantine_level = int(data.quarantine_level)
	training_level = int(data.get("training_level", 1))
	construction_active = bool(data.construction_active)
	construction_target = data.get("construction_target", "bunker")
	construction_progress = int(data.construction_progress)
	construction_laborers = int(data.construction_laborers)
	contaminated_rooms = data.get("contaminated_rooms", [])
	tech_appeared_today = data.get("tech_appeared_today", false)
	explore_progress = {"north": 0, "west": 0, "east": 0, "south": 0, "port": 0, "central": 0}
	var saved_explore: Dictionary = data.get("explore_progress", {})
	for cid in explore_progress:
		explore_progress[cid] = int(saved_explore.get(cid, 0))
	explore_last_day = int(data.get("explore_last_day", -1))
	explore_pending_visitor = bool(data.get("explore_pending_visitor", false))
	next_event_day = int(data.get("next_event_day", day + 3))
	pending_event = data.get("pending_event", {})
	prev_weather = data.get("prev_weather", "clear")
	accepted = data.accepted
	quarantined = data.quarantined
	# contacts는 uid로 저장되어 있음 — 같은 배열 안의 주민 객체로 다시 연결
	var everyone: Array = accepted + quarantined
	for v in everyone:
		if v.has("contacts"):
			var rebuilt: Array = []
			for uid in v.contacts:
				for r in everyone:
					if int(r.get("uid", -1)) == int(uid):
						rebuilt.append(r)
			v["contacts"] = rebuilt
	starved_today = int(data.get("starved_today", 0))
	_next_uid = int(data.get("next_uid", 1000))
	name_bag = []
	for nm in data.get("name_bag", []):
		name_bag.append(nm)
	# 하루 초기 상태로 복원 — 그날 진행은 처음부터 다시 (첫 방문자는 스냅샷 그대로)
	visitors_done = 0
	visitor = data.get("visitor", {})
	messages = []
	tools_used = []
	decision_made = false
	day_report = []
	for line in data.get("day_report_lines", []):
		day_report.append(line)
	last_day_report = data.get("last_day_report_text", "")
	newly_manifested = []
	for uid in data.get("newly_manifested_uids", []):
		for r in accepted:
			if int(r.get("uid", -1)) == int(uid):
				newly_manifested.append(r)
	# 이어하기는 이미 진행 중인 하루 — 1일차 입장 연출을 겹치지 않게 한다
	fresh_start = false
	return true

func ensure_llm_running() -> void:
	var probe := HTTPRequest.new()
	add_child(probe)
	probe.request_completed.connect(func(result, code, headers, body):
		if code != 200 and not OS.has_feature("web"):
			OS.create_process(LLM_EXE, ["-m", LLM_MODEL_PATH, "--port", LLM_PORT, "-ngl", "99", "--ctx-size", "4096"])
		probe.queue_free()
	)
	probe.request(llm_base() + "/models")

func ask_llm(user_text: String, callback: Callable) -> void:
	messages.append({ "role": "user", "content": user_text })
	_pending_callback = callback
	llm_busy = true
	var payload := {
		"model": "local-model",
		"messages": messages,
		"temperature": config.ai.temperature,
		"chat_template_kwargs": { "enable_thinking": false },
		"max_tokens": 350,
		"frequency_penalty": 0.25,
	}
	var err := _http.request(llm_base() + "/chat/completions", ["Content-Type: application/json"], HTTPClient.METHOD_POST, JSON.stringify(payload))
	if err != OK:
		llm_busy = false
		messages.pop_back()
		callback.call("")

func _on_request_completed(result: int, code: int, headers: PackedStringArray, body: PackedByteArray) -> void:
	print("llm response code:", code, "result:", result)
	llm_busy = false
	var answer := ""
	if code == 200:
		var data = JSON.parse_string(body.get_string_from_utf8())
		if data and data.has("choices") and data.choices.size() > 0:
			answer = data.choices[0].message.content.strip_edges()
	if answer == "":
		messages.pop_back()
		answer = "(응답 없음)"
	else:
		messages.append({ "role": "assistant", "content": answer })
	var cb := _pending_callback
	_pending_callback = Callable()
	cb.call(answer)
