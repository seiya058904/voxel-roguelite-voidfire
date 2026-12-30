extends RefCounted
## Combat-only module triggers. A World owns one instance for its whole run.
## No timers on the scene tree, no additional random draws, no reference back to World.
const Upgrades := preload("upgrades.gd")
const Chip := Upgrades.Id
const Encounter := preload("encounter.gd")
var protected_once := false
var treated := false
var idle := 0.0
var travel := 0.0
var mileage := 0.0
var sprint := 0.0
var gust := 0.0
var beat := 0.0
var misses := 0
var arrows := 0
var combo := 0

func enter() -> void:
	protected_once = false
	treated = false
	idle = 0
	sprint = 0
	beat = 0
	gust = 0

func tempo() -> float:
	return 1.0 + (0.32 if idle>=0.5 else 0.0) + (0.45 if beat>0 else 0.0)

func tick(w,dt: float,distance: float) -> void:
	var m: PackedInt32Array = w.gear.modules
	sprint = maxf(0,sprint-dt)
	beat = maxf(0,beat-dt)
	gust = maxf(0,gust-dt)
	idle = minf(0.5,idle+dt) if distance<=0.00001 and m[Chip.TRIPOD] else 0.0
	if is_equal_approx(idle,0.5):
		idle = 0.5
	if m[Chip.HEART]:
		mileage += distance
		if mileage>=110.0:
			mileage -= 110.0
			heal(w,1)
	if m[Chip.SKATES]:
		travel += distance
		if travel>=22.0:
			travel -= 22.0
			sprint = 1.0
			w.fx.emit("skate",w.player,w.facing,1.0)
	if m[Chip.GOURD] and not treated:
		remedy(w)

func heal(w,n: int) -> void:
	var restored := mini(n,w.gear.max_hp-w.gear.hp)
	if restored>0 and w.gear.hp>0:
		w.gear.hp += restored
		w.fx.emit("mend",w.player,w.player,restored)

func remedy(w) -> void:
	if not treated and w.gear.hp>0 and w.gear.hp*3<=w.gear.max_hp:
		treated = true
		heal(w,3)

func absorb(w,p: Vector3) -> bool:
	if protected_once or not w.gear.modules[Chip.PARASOL]:
		return false
	protected_once = true
	w.invincible = 0.85
	w.fx.emit("parasol",w.player,p,1.0)
	return true

func respond(w) -> void:
	if w.gear.hp<=0:
		return
	if w.gear.modules[Chip.GOURD]:
		remedy(w)
	if w.gear.modules[Chip.LION]:
		for e in w.enemies:
			if e.hp>0 and e.state==w.Act.WALK and not Encounter.is_elite(e.kind) and w.player.distance_squared_to(e.p)<=25.0:
				var direction: Vector3 = w.player.direction_to(e.p)
				if direction.is_zero_approx():
					direction = w.facing
				e.p = (e.p+direction*1.35).clamp(-w.LIMIT,w.LIMIT)
				e.frozen = maxf(e.frozen,1.0)
				e.impulse = direction*2.7
				e.lift_v = 2.38
		w.fx.emit("lionfrost",w.player,w.player,5.0)

func roll(crit: bool,die: bool) -> bool:
	if not die:
		return crit
	if crit or misses>=4:
		misses = 0
		return true
	misses += 1
	return false

func amplify(w,e,power: float,d2: float,weapon: int) -> float:
	var m: PackedInt32Array = w.gear.modules
	if m[Chip.SPYGLASS] and d2>100.0 and e.hp==e.max_hp:
		power *= 2.0
	if m[Chip.THREAD]:
		if e.last_gun>=0 and e.last_gun!=weapon:
			power *= 1.27
		e.last_gun = weapon
	if m[Chip.DRILL]:
		if Encounter.is_elite(e.kind):
			power *= 1.18
		elif e.guard>0:
			e.guard = 0.0
			w.fx.emit("bore",e.center(),w.player,1.0)
	if m[Chip.SICKLE] and e.hp*4<e.max_hp and not Encounter.is_elite(e.kind):
		w.fx.emit("harvest",e.center(),w.player,1.0)
		return e.hp*2.0
	return power

func finish(w,e,crit: bool,weapon: int,secondary: bool) -> void:
	var m: PackedInt32Array = w.gear.modules
	if m[Chip.DRUM]:
		combo += 1
		if combo==20:
			combo = 0
			beat = 1.0
			w.fx.emit("beat",w.player,w.player,1.0)
	if secondary or w.final_clock>=0:
		return
	if m[Chip.FESTIVAL] and crit:
		w.fx.emit("petal",e.center(),e.p,2.0)
		for other in w.enemies:
			if other.hp<=0 or other.age<0.16 or e.p.distance_squared_to(other.p)>4.0:
				continue
			w._hit(other,Upgrades.firework(w.gear.level),e.p.direction_to(other.p),1.7,weapon,true)
	if m[Chip.QUIVER]:
		arrows += 1
		if arrows==7:
			arrows = 0
			_follow(w,weapon)

func _follow(w,weapon: int) -> void:
	var used := []
	for n in 3:
		var target
		var best: float = w.REACH*w.REACH
		for other in w.enemies:
			if other.hp<=0 or other.age<0.16 or used.has(other):
				continue
			var d2: float = w.player.distance_squared_to(other.p)
			if d2<=best:
				best = d2
				target = other
		if not target:
			# Remaining darts can converge on the same live target.
			for rival in used:
				if rival.hp>0:
					target = rival
					break
			if not target:
				return
		else:
			used.append(target)
		var dir: Vector3 = w.player.direction_to(target.p)
		var at: Vector3 = w.player+Vector3.UP*1.37+dir.cross(Vector3.UP)*(n-1)*0.71
		w.fx.emit("tailshot",at,target.center(),n)
		w._hit(target,Upgrades.arrow(w.gear.level),dir,1.2,weapon,true)
