extends SceneTree
## Run Godot --headless --single-threaded-scene --path game --script <absolute path to this file>.
## Each encounter runs synchronously on the main thread. No imports or game saves.
const World := preload("res://battle/world.gd")
const Pilot := preload("res://battle/pilot.gd")
const Build := World.Build
const Gun := Build.Gun
const SEEDS := [41037,42744,44451,46158,47865,49572,51279,52986,54693,56400]
const BASE := [3,4,1,2,3,0,1,0,0,0,0,0]
const CAP := 324
const DT := 1.0/60.0
const RACKS := {
	"laser":[Gun.LASER,Gun.LASER,Gun.LASER,Gun.LASER,Gun.LASER,Gun.LASER],
	"discs":[Gun.LASER,Gun.BLADE,Gun.LASER,Gun.LASER,Gun.BLADE,Gun.LASER],
	"rays":[Gun.LASER,Gun.FAN,Gun.LASER,Gun.ARC,Gun.LASER,Gun.GRAVITY],
	"fan":[Gun.FAN,Gun.FAN,Gun.FAN,Gun.FAN,Gun.FAN,Gun.FAN],
	"fans":[Gun.FAN,Gun.FAN,Gun.ARC,Gun.FAN,Gun.FAN,Gun.ROCKET],
	"kinetic":[Gun.WHEEL,Gun.RAIL,Gun.FAN,Gun.BLADE,Gun.WHEEL,Gun.LASER],
	"barrage":[Gun.ROCKET,Gun.ARC,Gun.MORTAR,Gun.ROCKET,Gun.GRAVITY,Gun.FROST],
	"blast":[Gun.ROCKET,Gun.MORTAR,Gun.ROCKET,Gun.MORTAR,Gun.ROCKET,Gun.MORTAR]
}
const LABELS := {
	"laser":"纯激光", "discs":"激光双轮", "rays":"激光控场", "fan":"纯金翎",
	"fans":"四铳混合", "kinetic":"近战混合", "barrage":"爆破混合", "blast":"纯爆破"
}
const SUFFIX := ["基础","聚变","复燃","双芯"]
var failures := 0
var rows := 0

func _trial(id: String, cores: int, seed_id: int) -> Dictionary:
	var w := World.new(seed_id)
	var b := w.gear
	b.guns.clear()
	b.coins = CAP
	for kind in RACKS[id]:
		var g := Build.Mount.new(kind)
		g.rank = 1
		b.guns.append(g)
		b.coins -= 2*b.price(kind)
	# Substitute the core for one level-up prism each. Shop modifiers are absent.
	var mods := PackedInt32Array(BASE)
	mods[5] = cores & 1
	mods[10] = cores >> 1
	mods[1] -= mods[5]+mods[10]
	for i in mods.size():
		for n in mods[i]:
			if not b.allowed(i):
				failures += 1
			b.choices.assign([i])
			b.xp = b.needed
			if not b.choose(0):
				failures += 1
	var spent := CAP-b.coins
	b.needed = 99999
	w.wave = World.DURATION.size()-1
	w.start_wave()
	var entered := -1.0
	var phases := []
	var peak := 0
	for frame in 60*180:
		w.step(DT,Pilot.steer(w))
		peak = maxi(peak,w.enemies.size())
		if w.boss:
			if entered<0:
				entered = w.time
			if w.boss.tier==phases.size():
				phases.append(snappedf(w.time-entered,0.001))
		if w.phase!=World.Phase.FIGHT:
			break
	var win := w.phase==World.Phase.CLEARED
	if (b.level!=15 or b.modules!=mods or b.max_hp!=18 or b.guns.size()!=6 or spent>CAP
			or entered<0 or w.last_boss!=World.Campaign.champion(w.station,14) or (win and (b.hp<=0 or phases.size()!=3))
			or (not win and (w.phase!=World.Phase.LOST or b.hp>0))):
		failures += 1
		push_error("Invalid finale %s %d %d" % [id,cores,seed_id])
	return {
		"id":id,"seed":seed_id,"cores":cores,"rack":RACKS[id],"spent":spent,"budget":CAP,
		"level":b.level,"rank":2,"modules":Array(b.modules),"phase":World.Phase.keys()[w.phase],
		"seconds":snappedf(w.time,0.001),"entry":snappedf(entered,0.001),"phase_starts":phases,
		"win":win,"kill_sec":snappedf(w.time-entered,0.001) if win else null,
		"hp":b.hp,"max_hp":b.max_hp,"peak":peak,"kills":b.kills,"damage":b.dealt,
		"boss_hp":snappedf(w.boss.hp,0.1) if w.boss else 0.0,
		"last_hit":World.Encounter.NAMES[w.last_hit] if w.last_hit>=0 else ""
	}

func _distribution(values: Array) -> String:
	if values.is_empty():
		return "—"
	values.sort()
	var mid: float = (values[values.size() >> 1]+values[(values.size()-1) >> 1])*0.5
	return "%.2f（%.2f–%.2f）" % [mid,values.front(),values.back()]

func _initialize() -> void:
	var folder := ProjectSettings.globalize_path("res://../output/finale-matrix/")
	DirAccess.make_dir_recursive_absolute(folder)
	var raw := FileAccess.open(folder.path_join("runs.jsonl"),FileAccess.WRITE)
	var report := FileAccess.open(folder.path_join("金乌终战.txt"),FileAccess.WRITE)
	if not raw or not report:
		push_error("Cannot open output files")
		quit(1)
		return
	report.store_line("金乌终战固定装备复测")
	report.store_line("Godot %s，无窗口，主线程串行，60 Hz 模拟，World 第 15 波，Pilot.steer 走位。" % Engine.get_version_info().string)
	report.store_line("每组固定种子 %s。前两项沿用构筑横评。" % str(SEEDS))
	report.store_line("人为装配 6 把Ⅱ阶枪，统一 324 电池预算。每把按两支Ⅰ阶原价计，不扣免费开局枪，不计刷新。未用余额留存。")
	report.store_line("等级 15，14 次指定免费升级，无商店强化。18 生命，超频 3、棱镜 4、磁吸 1、装甲 2、鹰眼 3、反推 1。")
	report.store_line("爆破系每装一枚芯就换下一层棱镜。聚变为聚变火芯，复燃为复燃芯，双芯各一枚。终战不升级。")
	report.store_line("下表依次为组合、标价、通过数与比例、胜局击破秒数、全部余血、胜局余血、全部在场敌人峰值。分布列均列中位数（最小–最大）。")
	report.store_line("击破时间从金乌登场至生命归零，不计暂停、演出和命中停顿。失利余血按 0 计，无胜局以横线表示。\n")
	for id in RACKS:
		var variants := 4 if id in ["blast","barrage"] else 1
		for cores in variants:
			var times := []
			var hp := []
			var preserved := []
			var peaks := []
			var price := 0
			for seed_id in SEEDS:
				var data := _trial(id,cores,seed_id)
				raw.store_line(JSON.stringify(data))
				raw.flush()
				rows += 1
				price = data.spent
				hp.append(data.hp)
				peaks.append(data.peak)
				if data.win:
					times.append(data.kill_sec)
					preserved.append(data.hp)
			var label: String = LABELS[id]+(SUFFIX[cores] if variants>1 else "")
			var line := "%s  %d  %d/%d（%.0f%%）  %s  %s  %s  %s" % [
				label,price,times.size(),SEEDS.size(),100.0*times.size()/SEEDS.size(),
				_distribution(times),_distribution(hp),_distribution(preserved),_distribution(peaks)]
			print(line)
			report.store_line(line)
			report.flush()
	report.store_line("\n枪架按实际顺序列出")
	for id in RACKS:
		var names := PackedStringArray()
		for kind in RACKS[id]:
			names.append(Build.WEAPONS[kind][0])
		report.store_line(LABELS[id]+"  "+"、".join(names))
	report.store_line("\n限制")
	report.store_line("激光三组等价，近战混合与四铳混合等价，每套爆破枪架的四组也分别等价。其余跨组只统一预算上限。")
	report.store_line("一次替换同时放弃一层通用增伤，反映同等级下强化选择的取舍。没有估计商店成型概率或刷新成本。")
	report.store_line("固定种子并不固定每次暴击和后续出怪。各组的射击次数和走位会改变后续随机序列。")
	report.store_line("每组只有一种脚本走位和十个种子。通过比例仅描述本次终战样本，不能推断真人胜率、全流程难度或所有构筑的平衡。")
	report.store_line("原始记录 runs.jsonl。cores 依次为 0 基础、1 聚变、2 复燃、3 双芯。phase_starts 为各阶段距登场秒数。")
	report.store_line("复测命令为 godot --headless --single-threaded-scene --path game --script <tools/finale_matrix.gd 的绝对路径>。")
	raw.close()
	report.close()
	print("FINALE trials=",rows," invalid=",failures)
	quit(1 if failures or rows!=(RACKS.size()+6)*SEEDS.size() else 0)
