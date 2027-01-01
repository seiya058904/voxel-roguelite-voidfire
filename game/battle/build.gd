extends RefCounted
## Item collection, gear slots and all transactions. Views never change stats directly.

# Combat and HUD share fixed gun IDs. Content order is independent of shop layout.
enum Gun { WHEEL = 0, RAIL = 1, ROCKET = 2, FAN = 3, LASER = 4, ARC = 5, FROST = 6,
	GRAVITY = 7, MORTAR = 8, BLADE = 9,
	TWIN = 10, BOW = 11, BANK = 12, RAM = 13, FUSE = 14, CLUSTER = 15, HOOK = 16, SHEAR = 17,
	DRAGON = 18, PRISM = 19, THUNDER = 20, SPIRE = 21, GONG = 22, DEW = 23, SOLAR = 24, AEGIS = 25,
	KITE = 26, FORT = 27, MINE = 28, GATE = 29, CLOCK = 30, DAWN = 31, LAMP = 32, LOOM = 33 }
# Name, action, cost, damage per primary hit, cooldown, persistent stats key, icon.
const WEAPONS := {
	Gun.WHEEL: ["焰轮机炮", "连射动能弹，命中会推开小怪", 23, 4.0, 0.120, &"wheel", "gun0"],
	Gun.RAIL: ["翠玉贯轨", "蓄能后开火，贯穿沿线敌人", 25, 28.0, 0.83, &"rail", "gun1"],
	Gun.ROCKET: ["爆竹飞弹", "追踪远处目标，炸开一片敌群", 27, 26.0, 1.18, &"rocket", "gun2"],
	Gun.FAN: ["金翎铳", "扇形齐射，击退扇面内所有敌人", 23, 16.5, 0.54, &"fan", "gun3"],
	Gun.LASER: ["曙光束", "持续照射同一目标，最高增伤 80%", 26, 3.0, 0.10, &"laser", "gun4"],
	Gun.ARC: ["雷鼓弧", "电弧逐跳衰减，追击邻近敌人", 27, 12.0, 0.57, &"arc", "gun5"],
	Gun.FROST: ["冰魄炮", "成片冻结小怪，压制重型敌人", 24, 12.0, 0.79, &"frost", "gun6"],
	Gun.GRAVITY: ["星涡仪", "引力井拉拢小怪，连续伤害 5 次", 28, 5.0, 1.85, &"gravity", "gun7"],
	Gun.MORTAR: ["熔炉炮", "锁定落点，延迟大范围爆破", 27, 42.0, 1.37, &"mortar", "gun8"],
	Gun.BLADE: ["月牙轮", "旋刃穿敌折返，来回各伤害一次", 26, 19.0, 0.92, &"blade", "gun9"],
	Gun.TWIN: ["双响铳", "双管轮流点射，击破后转向新目标", 23, 7.4, 0.68, &"twin", "gun10"],
	Gun.BOW: ["朱弦弩", "穿透越多，后方敌人受伤越重", 25, 24.0, 0.82, &"bow", "gun11"],
	Gun.BANK: ["跳星弹", "在邻近敌人之间来回弹射", 24, 15.0, 0.70, &"bank", "gun12"],
	Gun.RAM: ["震山锤", "轰退近处敌群，迎面冲锋威力更强", 26, 35.0, 0.99, &"ram", "gun13"],
	Gun.FUSE: ["连环爆竹", "黏住目标，倒计时或击破时连爆", 26, 27.0, 0.97, &"fuse", "gun14"],
	Gun.CLUSTER: ["蜂巢雷", "中央爆破，飞刺追击外围敌人", 28, 32.0, 1.32, &"cluster", "gun15"],
	Gun.HOOK: ["回潮锚", "回收锚链，拖拽沿线小怪", 25, 25.0, 0.79, &"hook", "gun16"],
	Gun.SHEAR: ["螳螂剪", "两刀交叉剪切，中心可受两次伤", 24, 13.0, 0.71, &"shear", "gun17"],
	Gun.DRAGON: ["赤龙吐息", "点燃前方敌群，遇到冰冻引发汽爆", 26, 6.0, 0.53, &"dragon", "gun18"],
	Gun.PRISM: ["霓光棱镜", "命中后分光，扫向侧后方的敌人", 25, 17.0, 0.54, &"prism", "gun19"],
	Gun.THUNDER: ["引雷针", "标记两处目标，落雷连成电网", 28, 27.0, 0.93, &"thunder", "gun20"],
	Gun.SPIRE: ["霜脊锥", "冰棱沿直线突起，冻结沿途小怪", 25, 22.0, 0.82, &"spire", "gun21"],
	Gun.GONG: ["响云钟", "声浪环绕自身扩散，推退四周敌人", 26, 20.0, 1.02, &"gong", "gun22"],
	Gun.DEW: ["蚀露壶", "洒下腐蚀液，削弱护甲并持续伤敌", 27, 7.0, 1.18, &"dew", "gun23"],
	Gun.SOLAR: ["双日仪", "双星环绕目标旋转，收拢时夹击", 28, 18.0, 1.21, &"solar", "gun24"],
	Gun.AEGIS: ["白鹤盾", "开火后展开护盾，拦截并反击飞弹", 27, 18.0, 0.83, &"aegis", "gun25"],
	Gun.KITE: ["朱燕匣", "放出一对机燕，分头俯冲追击", 26, 14.0, 0.78, &"kite", "gun26"],
	Gun.FORT: ["云楼哨", "在前方架起炮楼，自动瞄准近敌", 28, 13.0, 1.52, &"fort", "gun27"],
	Gun.MINE: ["福袋雷", "埋下铜钱雷，敌人靠近提前引爆", 24, 32.0, 1.08, &"mine", "gun28"],
	Gun.GATE: ["双阙门", "打开一对星门，把近身小怪送远", 27, 25.0, 0.92, &"gate", "gun29"],
	Gun.CLOCK: ["寸阴盘", "刻下时间印，重放一部分集火伤害", 27, 20.0, 0.91, &"clock", "gun30"],
	Gun.DAWN: ["破晓卫星", "从轨道横扫敌群，灼穿整条划线", 29, 34.0, 1.16, &"dawn", "gun31"],
	Gun.LAMP: ["流萤灯", "萤火击敌后带回电池，充能再开火", 25, 24.0, 0.87, &"lamp", "gun32"],
	Gun.LOOM: ["织星梭", "飞针连成三角，收紧丝线切开敌群", 28, 24.0, 0.94, &"loom", "gun33"],
}
const TONES := {
	Gun.WHEEL: Color("ffa43e"), Gun.RAIL: Color("42f4b8"), Gun.ROCKET: Color("ff6650"),
	Gun.FAN: Color("ffe154"), Gun.LASER: Color("ff76b3"), Gun.ARC: Color("b9a4ff"),
	Gun.FROST: Color("62eaff"), Gun.GRAVITY: Color("ce74ff"),
	Gun.MORTAR: Color("ff912d"), Gun.BLADE: Color("9cf47a"),
	Gun.TWIN: Color("ffd565"), Gun.BOW: Color("ff6d79"), Gun.BANK: Color("4ce4db"),
	Gun.RAM: Color("ff9840"), Gun.FUSE: Color("ff5244"), Gun.CLUSTER: Color("ffde40"),
	Gun.HOOK: Color("7ccaff"), Gun.SHEAR: Color("8fffaa"),
	Gun.DRAGON: Color("ff6631"), Gun.PRISM: Color("ff9bff"), Gun.THUNDER: Color("938aff"),
	Gun.SPIRE: Color("b7f2ff"), Gun.GONG: Color("ffca68"), Gun.DEW: Color("a1fa5a"),
	Gun.SOLAR: Color("ff8129"), Gun.AEGIS: Color("77ffed"),
	Gun.KITE: Color("ff5051"), Gun.FORT: Color("ffbe47"), Gun.MINE: Color("ff9727"),
	Gun.GATE: Color("5bc7ff"), Gun.CLOCK: Color("53f6e6"), Gun.DAWN: Color("ff572e"),
	Gun.LAMP: Color("cbfc34"), Gun.LOOM: Color("ff6adf"),
}
const EXPLOSIVES := [Gun.ROCKET, Gun.MORTAR, Gun.FUSE, Gun.CLUSTER, Gun.MINE]
# The same impact family drives the shape of the chips and their sound.
# These are presentation categories only. Damage is still credited per gun.
enum Impact { BRASS, ICE, STORM, CINDER, GLASS, EDGE }
const Upgrades := preload("upgrades.gd")
const Chip := Upgrades.Id
const MODS := Upgrades.MODS
const LIMITS := Upgrades.LIMITS
const PARTNERS := {
	Chip.SPLIT: [Gun.WHEEL, Gun.TWIN],
	Chip.REVERSE: [Gun.RAIL, Gun.BOW],
	Chip.FAN: [Gun.FAN, Gun.RAM, Gun.GONG],
	Chip.DUET: [Gun.BLADE, Gun.SHEAR, Gun.HOOK],
	Chip.MIRROR: [Gun.LASER, Gun.PRISM],
	Chip.CAPACITOR: [Gun.ARC, Gun.BANK, Gun.THUNDER],
	Chip.COALS: EXPLOSIVES,
	Chip.WASP: EXPLOSIVES,
	Chip.SNOW: [Gun.FROST, Gun.SPIRE],
	Chip.NEWT: [Gun.DRAGON, Gun.SOLAR],
	Chip.SPROUT: [Gun.DEW],
	Chip.TURBINE: [Gun.GRAVITY, Gun.GATE],
	Chip.ECLIPSE: [Gun.CLOCK, Gun.DAWN],
	Chip.QUIET: [Gun.AEGIS],
	Chip.CRANE: [Gun.KITE, Gun.LAMP],
	Chip.KEEP: [Gun.FORT, Gun.MINE],
	Chip.NEEDLE: [Gun.LOOM, Gun.HOOK, Gun.SHEAR],
}
# Dedicated links keep their own list. Previews also show the four general
# upgrades that need one of these weapon families before they can work.
static var MATCHES := PARTNERS.merged({
	Chip.FUSION: EXPLOSIVES,
	Chip.REIGNITE: EXPLOSIVES,
	Chip.SHATTER: PARTNERS[Chip.SNOW],
	Chip.WING: [Gun.ARC, Gun.THUNDER],
})
const MOD_INCREMENT := 6
const BASE_SPEED := 7.8
const CLOSE_RANGE := 4.5
const GUN_SLOTS := 3
const MOD_SLOT := GUN_SLOTS
const STARS := ["Ⅰ","Ⅱ","Ⅲ"]
const CAPACITY := 6
const MAX_RANK := 2
const MUZZLES := {
	Gun.WHEEL: 0.822, Gun.RAIL: 0.833, Gun.ROCKET: 0.831, Gun.FAN: 0.82,
	Gun.LASER: 0.93, Gun.ARC: 0.87, Gun.FROST: 0.80, Gun.GRAVITY: 0.85,
	Gun.MORTAR: 0.72, Gun.BLADE: 0.88,
	Gun.TWIN: 0.89, Gun.BOW: 1.02, Gun.BANK: 0.72, Gun.RAM: 0.84,
	Gun.FUSE: 0.80, Gun.CLUSTER: 0.79, Gun.HOOK: 1.01, Gun.SHEAR: 0.96,
	Gun.DRAGON: 0.88, Gun.PRISM: 0.518, Gun.THUNDER: 1.03, Gun.SPIRE: 1.04,
	Gun.GONG: 0.80, Gun.DEW: 0.96, Gun.SOLAR: 0.61, Gun.AEGIS: 0.47,
	Gun.KITE: 0.81, Gun.FORT: 0.84, Gun.MINE: 0.46, Gun.GATE: 0.47,
	Gun.CLOCK: 0.43, Gun.DAWN: 0.93, Gun.LAMP: 0.42, Gun.LOOM: 0.76,
}

class Mount:
	var kind: int
	var rank := 0
	var cooldown := 0.0
	var recoil := 0.0
	var charge := 0.0
	var pos := Vector3.ZERO
	var aim := Vector3.RIGHT
	var focus_id := 0
	var heat := 0.0
	var cover := false
	var stroke := 0
	# A follow-up shot may reacquire and fire before normal tracking runs
	# on the very same tick. Keep its actual launch transform for rendering.
	var ignition := 0
	var release := Vector3.ZERO
	var direction := Vector3.RIGHT
	var previous := Vector3.ZERO
	var previous_aim := Vector3.RIGHT
	func discharge() -> void:
		ignition += 1
		release = pos
		direction = aim
		recoil = 1.0

	static func gun_scale(grade: int) -> float:
		return 0.92+grade*0.06

	func length() -> float:
		return MUZZLES[kind]*gun_scale(rank)

	# Clearance under long barrels at the bottom of the hover. Lift the
	# cradle only, leaving target selection, timing and hit tests intact.
	func pivot(at: Vector3, axis: Vector3) -> Vector3:
		var lift := smoothstep(0.10,0.84,absf(axis.y))
		if lift>0.0:
			var tall := kind in [Gun.FAN,Gun.DRAGON,Gun.THUNDER,Gun.SPIRE,Gun.AEGIS,Gun.KITE,Gun.DAWN,Gun.HOOK]
			var level := (1.231 if tall else 1.111)+0.073*rank
			at.y += maxf(0,level-at.y)*lift
		return at

	func flash_key() -> String:
		match kind:
			Gun.WHEEL: return "round"
			Gun.ROCKET: return "salvo"
			Gun.FAN: return "scatter"
		return WEAPONS[kind][5]

	func physical_tip() -> Vector3:
		return pos+aim*length()

	func muzzle_origin() -> Vector3:
		return pivot(pos,aim)+aim*length()

	func _init(id: int) -> void:
		kind = id

var rng := RandomNumberGenerator.new()
var guns: Array[Mount] = []
var modules := PackedInt32Array()
var offers: Array[int] = []
var locked: Array[bool] = []
var choices: Array[int] = []
var coins := 0
var xp := 0
var level := 1
var kills := 0
var needed := 7
var hp := 12
var max_hp := 12
var picked := 0
var reroll_cost := 3
var mod_buys := 0
var final_wave := false
var last_supply := false
var previous_choices: Array[int] = []
var undo_state := {}
var dealt: Dictionary[StringName, float] = {}
var base_speed := BASE_SPEED

func _init(value: int, start: int = 0) -> void:
	rng.seed = value
	modules.resize(MODS.size())
	guns.append(Mount.new(start))

static func impact(kind: int) -> Impact:
	match kind:
		Gun.FROST,Gun.SPIRE: return Impact.ICE
		Gun.ARC,Gun.THUNDER,Gun.BANK,Gun.LAMP: return Impact.STORM
		Gun.ROCKET,Gun.MORTAR,Gun.FUSE,Gun.CLUSTER,Gun.MINE,Gun.DRAGON,Gun.SOLAR,Gun.DAWN: return Impact.CINDER
		Gun.RAIL,Gun.LASER,Gun.PRISM,Gun.GRAVITY,Gun.DEW,Gun.AEGIS,Gun.GATE,Gun.CLOCK: return Impact.GLASS
		Gun.BLADE,Gun.SHEAR,Gun.HOOK,Gun.BOW,Gun.KITE,Gun.LOOM: return Impact.EDGE
	return Impact.BRASS

static func action_note(kind: int, rank: int) -> String:
	match kind:
		Gun.WHEEL: return "持续推退 · 击退力度随阶级提升"
		Gun.RAIL: return "贯穿 17 米 · 光轨宽度 %.2f 米" % (0.28+rank*0.18)
		Gun.ROCKET: return "首架追远，副架近防 · 半径 %.2f 米" % (2.06+0.19*rank)
		Gun.FAN: return "扫射 %d° · 射程 10.8 米" % (52+10*rank)
		Gun.LASER: return "连续命中约 %d 次达到满功率" % (1+ceili(1.0/(0.10+0.02*rank)))
		Gun.ARC: return "首击后最多再跳 %d 次 · 逐跳保留 76%% 威力" % (3+rank)
		Gun.FROST: return "半径 %.2f 米 · 冻结 %.2f 秒" % [2.28+0.14*rank,0.39+0.07*rank]
		Gun.GRAVITY: return "吸附半径 %.2f 米 · 每 0.2 秒脉冲一次" % (3.3+0.24*rank)
		Gun.MORTAR: return "落点半径 2.85 米 · %.2f 秒后爆炸" % (0.46-0.04*rank)
		Gun.BLADE: return "飞出 16 米再折返 · 移动可改变回程"
		Gun.TWIN: return "四连发 · 交替补射" if rank==2 else "三连发 · 弹间隔 %d 毫秒" % (71-7*rank)
		Gun.BOW: return "穿过 5 个目标 · 穿透后分裂追击" if rank==2 else "穿过 %d 个目标 · 每次穿透增伤 34%%" % (3+rank)
		Gun.BANK: return "最多命中 %d 次 · 每跳保留 %d%% 威力" % [3+rank,94 if rank==2 else 84]
		Gun.RAM: return "锤击向两侧扩散 · 前冲最高增伤 48%" if rank==2 else "射程 7.4 米 · 前冲最高增伤 48%"
		Gun.FUSE: return "双重引信 · 附近另一只目标也会被点燃" if rank==2 else "引信 0.54 秒 · 引燃附近其他爆竹"
		Gun.CLUSTER: return "9 枚飞刺 · 继续穿透后方目标" if rank==2 else "最多 %d 枚飞刺 · 每枚造成 59%% 伤害" % (5+2*rank)
		Gun.HOOK: return "收锚时短暂冻住拖回的小怪" if rank==2 else "收锚命中沿线敌人 · 造成 %d%% 伤害" % (58+8*rank)
		Gun.SHEAR: return ["射程 8.2 米 · 两刀间隔 0.13 秒","第二刀追踪移动目标","第一刀聚拢小怪，第二刀追击"][rank]
		Gun.DRAGON: return "三段灼烧 · %.1f 米 · 汽爆从第三层衰减" % (11.1 if rank==2 else 9.5)
		Gun.PRISM: return "三色分光 · 光束可以穿透" if rank==2 else "折射 %d 道彩光 · 每道 67%% 威力" % (2+rank)
		Gun.THUNDER: return "多一道回雷 · 贯穿两点之间的目标" if rank==2 else "落雷延迟 %.2f 秒 · 电网造成 68%% 伤害" % (0.28-0.05*rank)
		Gun.SPIRE: return "末端碎冰横向绽放" if rank==2 else "依次刺出 %d 根冰棱 · 同一敌人只受一次伤" % (6+rank)
		Gun.GONG: return "回声向内折返，造成 56% 伤害" if rank==2 else "音波半径 %.1f 米 · 对近处敌人击退更强" % (9.0+rank*0.85)
		Gun.DEW: return "四次侵蚀 · 扩散至周围敌人" if rank==2 else "四次侵蚀 · 腐蚀期间其他攻击增伤 15%"
		Gun.SOLAR: return "夹击后在外圈迸发日珥" if rank==2 else "两颗星独立命中 · 初始半径 %.1f 米" % (3.1+rank*0.5)
		Gun.AEGIS: return "每次拦截 %d 枚敌弹 · 护盾持续 %.2f 秒" % [1+rank,0.48+0.04*rank]
		Gun.KITE: return "俯冲时掠伤沿途敌人" if rank==2 else "单个敌人可被两只机燕夹击"
		Gun.FORT: return "双管同时压制两个目标" if rank==2 else "每座炮楼开火 4 次 · 射程 %.1f 米" % (8.5+rank)
		Gun.MINE: return "引爆后在后方补埋一枚副雷" if rank==2 else "触发半径 %.1f 米 · 1.5 秒后自爆" % (1.6+0.2*rank)
		Gun.GATE: return "出门时再受一次 55% 伤害" if rank==2 else "传送 6.5 米内小怪 · 两端都有伤害"
		Gun.CLOCK: return "回溯 40% · 最高追加 140% · 击破转移" if rank==2 else "回溯 %d%% 伤害 · 追加最高 140%%" % (24+8*rank)
		Gun.DAWN: return "两道轨迹交叉 · 第二道威力 54%" if rank==2 else "0.15 秒后沿锁定线扫过 14 米"
		Gun.LAMP: return "回收最多 3 组 · 满载会扩散电流" if rank==2 else "回收最多 %d 组 · 每组补射 42%% 威力" % (1+rank)
		Gun.LOOM: return "收网时额外割伤三角内部敌人" if rank==2 else "最多 3 根飞针 · 同一敌人只切一次"
	return ""

static func icon_path(kind: int) -> String:
	return "res://ui/%s.png" % WEAPONS[kind][6]

static func tube_axis(direction: Vector3) -> Vector3:
	var lateral := Vector3.UP.cross(direction)
	if lateral.length_squared()<0.0000001:
		return Vector3.RIGHT.slide(direction).normalized()
	return lateral.normalized()

func damage_for(kind: int) -> float:
	return dealt.get(WEAPONS[kind][5],0.0)

func total_damage() -> float:
	var total := 0.0
	for amount in dealt.values():
		total += amount
	return total

func record_damage(kind: int, amount: float) -> void:
	dealt[WEAPONS[kind][5]] = damage_for(kind) + amount

func impact_bonus(frozen: bool, distance_sq: float) -> float:
	return 1.0 + 0.5 * modules[8] * int(frozen) + 0.4 * modules[11] * int(distance_sq <= CLOSE_RANGE*CLOSE_RANGE)

func storm_width(preview := -1) -> float:
	return 1.70 if modules[9]>0 or preview==9 else 0.78

func arc_retention(preview := -1) -> float:
	return 0.84 if modules[9]>0 or preview==9 else 0.76

func damage(g: Mount, preview := -1) -> float:
	var explosive := g.kind in EXPLOSIVES
	var bonus := 0.18 * (modules[1]+int(preview==1)) + (0.08 * (modules[5]+int(preview==5)) if explosive else 0.0)
	return WEAPONS[g.kind][3] * pow(1.82, g.rank) * (1.0 + bonus)

# One hit from every mount, before crits, overkill or extra targets.
func volley(extra_module := -1, incoming := -1, replace_slot := -1) -> float:
	var total := 0.0
	for i in guns.size():
		if i != replace_slot:
			total += damage(guns[i],extra_module)
	if incoming>=0:
		var trial := Mount.new(incoming)
		trial.rank = guns[replace_slot].rank+1 if replace_slot>=0 else 0
		total += damage(trial,extra_module)
	return total

func interval(g: Mount, preview := -1) -> float:
	return maxf(1.0/60.0, WEAPONS[g.kind][4] / (1.0 + 0.15 * (modules[0]+int(preview==0)) + 0.06 * g.rank))

func speed(preview := -1) -> float:
	return base_speed * (1.0 + 0.06 * (modules[2]+int(preview==2)) + 0.13 * (modules[6]+int(preview==6)))

func pickup_radius(preview := -1) -> float:
	return 3.30 + 2*(modules[2]+int(preview==2))

func blast_scale(preview := -1) -> float:
	return 1.0 + 0.35 * (modules[5]+int(preview==5))

func blast_radius(preview := -1, rank := 0) -> float:
	return (2.06+0.19*rank) * blast_scale(preview)

func crit_rate(preview := -1) -> float:
	return 0.07 + 0.12*(modules[4]+int(preview==4))

func collect(amount: int) -> void:
	coins += amount
	xp += amount
	picked += 1
	if modules[Chip.ABACUS] and picked%6==0:
		coins += 1
	if picked % 12 == 0:
		hp = mini(max_hp, hp + modules[7])

func roll_choices() -> void:
	choices.clear()
	var pool: Array[int] = []
	for i in MODS.size():
		if not allowed(i):
			continue
		pool.append(i)
	# Keep choices varied as the pool grows. At low life there is always a way
	# to recover now or protect the next few seconds. Preserve the other two draws.
	if hp*2<=max_hp:
		var safety := [Chip.ARMOR,Chip.PARASOL,Chip.GOURD,Chip.RECOVERY].filter(func(id): return id in pool)
		if not safety.is_empty():
			var rescue: int = safety[rng.randi_range(0,safety.size()-1)]
			choices.append(rescue)
			pool.erase(rescue)
	while choices.size()<3 and not pool.is_empty():
		var weights := PackedFloat32Array()
		for id in pool:
			var weight := 1.0
			if id in [Chip.COIL,Chip.PRISM,Chip.SCOPE,Chip.FUSION,Chip.SHATTER,Chip.WING,Chip.REIGNITE]:
				weight = 1.85
			if PARTNERS.has(id):
				weight = 2.15
			if id in previous_choices:
				weight *= 0.27
			if id==Chip.ARMOR and choices.has(Chip.GOURD):
				weight *= 0.55
			weights.append(weight)
		choices.append(pool.pop_at(rng.rand_weighted(weights)))
	previous_choices.assign(choices)

func choose(index: int) -> bool:
	if index < 0 or index >= choices.size() or xp < needed or not allowed(choices[index]):
		return false
	_install(choices[index])
	choices.clear()
	level += 1
	xp -= needed
	# Space out late-game selections as pickups accelerate with six guns.
	needed += 6 + floori(maxi(0,level-2)*0.5)
	return true

func _install(id: int) -> void:
	modules[id] += 1
	if id==Chip.TOKEN:
		reroll_cost = maxi(0,reroll_cost-3)
	if id == 3:
		max_hp += 3
		hp += 3

func has_weapon(kind: int, min_rank := 0) -> bool:
	for g in guns:
		if g.kind == kind and g.rank>=min_rank:
			return true
	return false

static func fits(mod: int,kind: int,rank: int) -> bool:
	if mod in [Chip.SNOW,Chip.SHATTER] and kind==Gun.HOOK and rank==MAX_RANK:
		return true
	return MATCHES.has(mod) and kind in MATCHES[mod]

static func partner_names(mod: int) -> String:
	if not MATCHES.has(mod):
		return ""
	var list := PackedStringArray()
	for kind in MATCHES[mod]:
		list.append(WEAPONS[kind][0])
	if mod in [Chip.SNOW,Chip.SHATTER]:
		list.append("三阶回潮锚")
		list.append("霜狮面")
	return "适配  "+" · ".join(list)

func partner(mod: int,except_slot := -1) -> int:
	if MATCHES.has(mod):
		for i in guns.size():
			var g := guns[i]
			if i!=except_slot and fits(mod,g.kind,g.rank):
				return g.kind
	return -1

func severed_by_sale(slot: int) -> String:
	var lost := PackedStringArray()
	for id in modules.size():
		if modules[id] and weapon_requirement(id).is_empty() and not weapon_requirement(id,slot).is_empty():
			lost.append(MODS[id][0])
	return "、".join(lost)

func allowed(mod: int) -> bool:
	return requirement(mod).is_empty()

func requirement(mod: int) -> String:
	if mod < 0 or mod >= MODS.size() or (LIMITS[mod] > 0 and modules[mod] >= LIMITS[mod]):
		return "已达上限"
	if mod in [Chip.TOKEN,Chip.ABACUS] and final_wave:
		return "终战后不再进店"
	if mod==Chip.ABACUS and last_supply:
		return "终战收益无法消费"
	return weapon_requirement(mod)

# Sale previews and acquisition must agree even for already capped upgrades.
func weapon_requirement(mod: int,except_slot := -1) -> String:
	if mod==Chip.THREAD:
		var first := -1
		for i in guns.size():
			if i==except_slot: continue
			if first>=0 and first!=guns[i].kind: return ""
			first = guns[i].kind
		return "需装备两种不同武器"
	if mod in [Chip.FUSION,Chip.REIGNITE]:
		return "" if partner(mod,except_slot)>=0 else "需装备爆破武器"
	if mod==Chip.SHATTER:
		return "" if modules[Chip.LION] or partner(mod,except_slot)>=0 else "需装备冰冻武器"
	if mod==Chip.WING:
		return "" if partner(mod,except_slot)>=0 else "需装备雷电武器"
	if PARTNERS.has(mod) and partner(mod,except_slot)<0:
		if mod==Chip.SNOW and modules[Chip.LION]: return ""
		return "需装备适配武器"
	return ""

func open_shop() -> void:
	undo_state.clear()
	hp = mini(hp + 3 + modules[6], max_hp)
	var first := offers.is_empty()
	coins += 12 if first else 8
	reroll_cost = 3-3*modules[Chip.TOKEN]
	if first:
		offers.resize(GUN_SLOTS+1)
		offers.fill(-1)
		locked.resize(offers.size())
	elif last_supply and offers[MOD_SLOT]==WEAPONS.size()+Chip.ABACUS:
		# A held abacus can never produce spendable income from this point.
		locked[MOD_SLOT] = false
	_restock(first)

func _restock(ensure_pair := false) -> void:
	# New rolls exclude the prior shelf, including locks. On the first visit teach
	# merging, then occasionally bias one slot toward unfinished sets.
	var bag := WEAPONS.keys()
	var free: Array[int] = []
	for i in GUN_SLOTS:
		bag.erase(offers[i])
		if not locked[i]:
			free.append(i)
	if not free.is_empty() and (ensure_pair or rng.randf() < 0.60):
		var pairs: Array[int] = []
		for g in guns:
			if g.rank < MAX_RANK and bag.has(g.kind) and not pairs.has(g.kind):
				pairs.append(g.kind)
		if not pairs.is_empty():
			var pick := pairs[rng.randi_range(0,pairs.size()-1)]
			offers[free.pop_at(rng.randi_range(0,free.size()-1))] = pick
			bag.erase(pick)
	for i in free:
		offers[i] = bag.pop_at(rng.randi_range(0,bag.size()-1))
	if not locked[MOD_SLOT]:
		var options := _module_options()
		if not options.is_empty():
			offers[MOD_SLOT] = options[rng.randi_range(0,options.size()-1)]

func _module_options() -> Array[int]:
	var options: Array[int] = []
	for i in MODS.size():
		if allowed(i) and offers[MOD_SLOT] != i + WEAPONS.size():
			options.append(i + WEAPONS.size())
	return options

func can_reroll() -> bool:
	if offers.size() != GUN_SLOTS+1 or coins < reroll_cost:
		return false
	for i in GUN_SLOTS:
		if not locked[i]:
			return true
	return not locked[MOD_SLOT] and not _module_options().is_empty()

func reroll() -> bool:
	if not can_reroll():
		return false
	# Rescue a completely unusable shelf, not a shelf just emptied by a
	# purchase. Keep all locks, the normal price and the previous-shelf ban.
	var rescue := guns.size()==CAPACITY
	for i in GUN_SLOTS:
		if offers[i]<0 or match_base(offers[i])>=0:
			rescue = false
			break
	undo_state.clear()
	coins -= reroll_cost
	reroll_cost += 2
	_restock(rescue)
	return true

func price(id: int) -> int:
	return WEAPONS[id][2] if id < WEAPONS.size() else MODS[id-WEAPONS.size()][2]+mod_buys*MOD_INCREMENT

# A full rack can commission the missing equal-rank partner directly. The
# unit price remains stable for refunds and for a partial rack's next slot.
func offer_price(id: int) -> int:
	var target := match_base(id)
	return price(id) * (1 << guns[target].rank) if target>=0 else price(id)

func buy(index: int) -> bool:
	if index < 0 or index >= offers.size():
		return false
	var id := offers[index]
	if id < 0:
		return false
	var cost := price(id)
	if coins < cost:
		return false
	if id < WEAPONS.size():
		if guns.size() == CAPACITY:
			return false
		_remember()
		guns.append(Mount.new(id))
	else:
		if not allowed(id-WEAPONS.size()):
			return false
		_remember()
		_install(id - WEAPONS.size())
		mod_buys += 1
	coins -= cost
	offers[index] = -1
	locked[index] = false
	return true

func match_base(id: int) -> int:
	var second := -1
	for i in guns.size():
		if guns[i].kind != id:
			continue
		if guns[i].rank == 0:
			return i
		if guns.size()==CAPACITY and guns[i].rank==1 and second<0:
			second = i
	return second

func fuse(index: int) -> bool:
	# Explicit purchase into a matching mount. Never create a seventh mount.
	if index < 0 or index >= offers.size():
		return false
	var id := offers[index]
	var target := match_base(id)
	if target < 0:
		return false
	var cost := offer_price(id)
	if coins < cost:
		return false
	_remember()
	guns[target].rank += 1
	coins -= cost
	offers[index] = -1
	locked[index] = false
	return true

func _remember() -> void:
	var ranks := []
	for gun in guns:
		ranks.append(gun.rank)
	undo_state = {"hp":hp, "max_hp":max_hp, "guns":guns.duplicate(), "ranks":ranks, "mod_buys":mod_buys,
		"refresh":reroll_cost,
		"modules":modules.duplicate(), "coins":coins, "offers":offers.duplicate(), "locked":locked.duplicate()}

func undo() -> bool:
	if undo_state.is_empty():
		return false
	for i in offers.size():
		if offers[i] != undo_state.offers[i]:
			locked[i] = undo_state.locked[i]
	offers = undo_state.offers
	guns = undo_state.guns
	for i in guns.size():
		guns[i].rank = undo_state.ranks[i]
	modules = undo_state.modules
	mod_buys = undo_state.mod_buys
	reroll_cost = undo_state.refresh
	hp = undo_state.hp
	max_hp = undo_state.max_hp
	coins = undo_state.coins
	undo_state.clear()
	return true

func pair(index: int) -> int:
	if index >= 0 and index < guns.size() and guns[index].rank < MAX_RANK:
		for i in guns.size():
			if i != index and guns[index].kind == guns[i].kind and guns[index].rank == guns[i].rank:
				return i
	return -1

func merge(index: int) -> bool:
	var match_index := pair(index)
	if match_index < 0:
		return false
	_remember()
	guns[index].rank += 1
	guns.remove_at(match_index)
	return true

func refund(index: int) -> int:
	return roundi(price(guns[index].kind) * 0.55 * (1 << guns[index].rank))

func sell(index: int) -> bool:
	if guns.size() <= 1 or index < 0 or index >= guns.size():
		return false
	_remember()
	coins += refund(index)
	guns.remove_at(index)
	return true
