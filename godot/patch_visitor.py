# -*- coding: utf-8 -*-
import io
q = r"C:\Work\ZERONA19\godot\scripts\game_state.gd"
g = io.open(q, encoding="utf-8").read()

# 1) create_visitor: 나이를 먼저 뽑고 초상화는 매칭으로
old = '''	var job: String = pick(visitor_config.jobs)
	var other_jobs: Array = visitor_config.jobs.filter(func(item): return item != job)
	var lies: bool = rng.randf() < chances.liesAboutJob
	var vname: String = pick(visitor_config.names)
	var picked: Dictionary = pick_portrait(vname)
	var band: Array = picked.age_range'''
assert old in g
new = '''	var job: String = pick(visitor_config.jobs)
	var other_jobs: Array = visitor_config.jobs.filter(func(item): return item != job)
	var lies: bool = rng.randf() < chances.liesAboutJob
	var vname: String = pick(visitor_config.names)
	var personality: String = pick(visitor_config.personalities)
	var age := rng.randi_range(int(visitor_config.age.min), int(visitor_config.age.max))
	var picked: Dictionary = pick_portrait_for(vname, age, personality)'''
g = g.replace(old, new, 1)

# personality, age 반영
old2 = '''		"age": rng.randi_range(band[0], band[1]),
		"job": job,
		"jobClaim": pick(other_jobs) if lies else job,
		"personality": pick(visitor_config.personalities),'''
assert old2 in g
new2 = '''		"age": age,
		"job": job,
		"jobClaim": pick(other_jobs) if lies else job,
		"personality": personality,'''
g = g.replace(old2, new2, 1)

# 2) 초상화 매칭 함수 + 태그
old3 = '''func pick_portrait(vname: String) -> Dictionary:
	var gender := "female" if vname in FEMALE_NAMES else "male"
	var index := rng.randi_range(1, 12)
	return {
		"path": "res://assets/portraits/portrait-%s-%d.png" % [gender, index],
		"age_range": PORTRAIT_AGES[gender][index],
	}'''
assert old3 in g
new3 = '''# 초상화별 성격 태그 (생성 시 설정 기준)
const PORTRAIT_PERS := {
	"male": {1: ["급하고 불안함"], 2: ["경계심이 많음"], 3: ["친절하지만 거리를 둠"], 4: ["경계심이 많음", "말수가 적음"], 5: ["친절하지만 거리를 둠", "급하고 불안함"], 6: ["경계심이 많음"], 7: ["말수가 적음"], 8: ["급하고 불안함"], 9: ["차분함"], 10: ["차분함"], 11: ["말수가 적음", "차분함"], 12: ["말수가 적음"]},
	"female": {1: ["경계심이 많음"], 2: ["친절하지만 거리를 둠"], 3: ["차분함", "경계심이 많음"], 4: ["경계심이 많음"], 5: ["차분함"], 6: ["급하고 불안함"], 7: ["친절하지만 거리를 둠", "차분함"], 8: ["차분함", "말수가 적음"], 9: ["차분함"], 10: ["차분함"], 11: ["경계심이 많음", "말수가 적음"], 12: ["급하고 불안함"]},
}

func pick_portrait_for(vname: String, age: int, personality: String) -> Dictionary:
	# 랜덤으로 정해진 나이/성격에 가장 어울리는 초상화를 고른다
	var gender := "female" if vname in FEMALE_NAMES else "male"
	var best: Array = []
	var best_score := 9999.0
	for index in range(1, 13):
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
	return {"path": "res://assets/portraits/portrait-%s-%d.png" % [gender, chosen]}'''
g = g.replace(old3, new3, 1)
io.open(q, "w", encoding="utf-8", newline="\n").write(g)
print("visitor matching added")
