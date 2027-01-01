extends "../v2/passages.gd"
## Run against either tree. Pass -- --baseline to measure historical behavior,
## or -- --campaign 41037 to include the unmodified 18-run controller matrix.
const Gun := W.Build.Gun
const Chip := W.Build.Chip
var blocked := 0
var support := 0
var pending := ""
var fired_at := -1.0
var casts := 0
var where := {}

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var historical := "--baseline" in args
	var diverted := 0
	var lethal := 0
	var timely := 0
	var waiting := 0
	var protected := 0
	for id in W.Build.WEAPONS:
		var result := _guarded(id)
		diverted += result.x
		if id!=Gun.AEGIS: waiting += result.y
	for id in [Gun.AEGIS,Gun.FAN,Gun.RAM,Gun.GONG,Gun.GRAVITY,Gun.GATE,Gun.LAMP]:
		if _utility(id,false) and _utility(id,true): protected += 1
		else: print("MISSING utility ",id)
	var twin := _follow_up()
	for site in W.Campaign.GUARDIANS.size():
		for overtime in [false,true]:
			var result := _parry(site,overtime)
			if result.x: lethal += 1
			if result.y: timely += 1
	print("LOCKS redirected=",diverted,"/34 held=",waiting,"/33 support=",protected,"/7 twin=",twin,
		" parry_deaths=",lethal,"/12 correct_outros=",timely,"/12")
	if not historical and (diverted!=34 or waiting!=33 or protected!=7 or not twin or lethal!=0 or timely!=12): verdict = 1
	if "--campaign" in args:
		super()
		print("FOCUS guardian_wave_triggers=",casts," on_locked_boss=",blocked," support=",support," by_mount=",where)
		if not historical and blocked>support: verdict = 1
	quit(verdict)

func cue(key,a,b,value) -> void:
	super(key,a,b,value)
	if subject.wave!=14: return
	var gun := subject.arsenal.firing_mount
	# FAN and TURBINE run synchronously as the triggering shot finishes.
	# Count actual cancellations and intakes once per trigger.
	if not gun and key==pending and subject.elapsed==fired_at:
		support += 1
		pending = ""
	# Twin follow-ups can choose a new victim independently of their sight.
	if not gun or gun.kind==Gun.TWIN or gun.flash_key()!=key: return
	casts += 1
	pending = ""
	var boss := subject.boss
	if not boss or W.Encounter.damage_cap(boss)>0.0: return
	var index := subject.gear.guns.find(gun)
	if index>=0 and subject.arsenal.sights[index]==boss:
		blocked += 1
		fired_at = subject.elapsed
		if gun.kind in W.Build.PARTNERS[Chip.FAN]: pending = "deflect"
		elif gun.kind in W.Build.PARTNERS[Chip.TURBINE]: pending = "intake"
		elif gun.kind==Gun.AEGIS: support += 1
		elif gun.kind==Gun.LAMP and subject.cells.size()>0: support += 1
		where[key] = where.get(key,0)+1

func _utility(id: int,far: bool) -> bool:
	var w := W.new(41037,id)
	w.wave = 14
	w.arsenal.reset()
	var boss := w.summon(W.Encounter.Kind.CROW,Vector3.RIGHT*(16.0 if far else 5.0))
	boss.age = 4
	var locked := boss.max_hp*W.Encounter.THRESHOLDS[0]
	boss.hp = locked
	var gun := w.gear.guns[0]
	gun.pos = w.anchor(0)
	gun.aim = gun.pos.direction_to(boss.center())
	gun.charge = 1
	var defend := id==Gun.AEGIS or id in W.Build.PARTNERS[Chip.FAN]
	if defend:
		if id!=Gun.AEGIS: w.gear.modules[Chip.FAN] = 1
		w.gear.hp = 1
		var orb := W.Orb.new()
		orb.hostile = true
		orb.source = boss.kind
		orb.p = Vector3.RIGHT*0.53+Vector3.UP
		orb.v = Vector3.LEFT*6
		w.orbs.append(orb)
	else:
		if id!=Gun.LAMP: w.gear.modules[Chip.TURBINE] = 1
		var cell := W.Cell.new()
		cell.p = boss.p
		cell.amount = 1
		w.cells.append(cell)
	w.arsenal.step(w,STEP)
	if far: return gun.ignition==0
	if defend: w._hostiles(STEP)
	else:
		for i in 32: w.arsenal.step(w,STEP)
	var safe := w.orbs.is_empty() and w.gear.hp==1 if defend else w.cells.is_empty()
	return safe and gun.ignition==1 and boss.hp==locked

func _guarded(id: int) -> Vector2i:
	var w := W.new(41037,id)
	w.wave = 14
	w.arsenal.reset()
	var boss := w.summon(W.Encounter.Kind.CROW,Vector3.RIGHT*5)
	boss.hp = boss.max_hp * W.Encounter.THRESHOLDS[0]
	boss.age = 4
	var side := w.summon(0,Vector3(3,0,-4))
	side.age = 2.0
	var gun := w.gear.guns[0]
	gun.pos = w.anchor(0)
	gun.aim = gun.pos.direction_to(boss.center())
	gun.charge = 1
	w.arsenal.sights[0] = boss
	w.arsenal.refresh[0] = 0.12
	w.arsenal.step(w,STEP)
	var redirected := w.arsenal.sights[0]==side
	side.hp = 0.0
	var trigger := gun.ignition
	w.arsenal.step(w,STEP)
	var held := not w.arsenal.sights[0] and trigger==gun.ignition
	# The next guard is vulnerable but resistant. It remains a legal target.
	boss.tier = 1
	boss.guard = 0.93
	w.arsenal.step(w,STEP)
	return Vector2i(int(redirected),int(held and w.arsenal.sights[0]==boss))

func _follow_up() -> bool:
	var w := W.new(41037,Gun.TWIN)
	w.wave = 14
	w.arsenal.reset()
	var boss := w.summon(W.Encounter.Kind.CROW,Vector3.RIGHT*5)
	boss.hp = boss.max_hp*W.Encounter.THRESHOLDS[0]+0.3
	boss.age = 4
	var side := w.summon(0,Vector3(3,0,-4))
	side.age = 2.0
	var gun := w.gear.guns[0]
	gun.pos = w.anchor(0)
	gun.aim = gun.pos.direction_to(boss.center())
	w.arsenal._shoot(w,w.gear,gun,boss)
	gun.cooldown = 999
	for i in 6: w.arsenal.step(w,STEP)
	return W.Encounter.damage_cap(boss)==0.0 and side.hp<side.max_hp

func _parry(site: int,overtime: bool) -> Vector2i:
	var w := W.new(41037,Gun.AEGIS,site)
	w.wave = 14
	w.time = W.DURATION[w.wave]+1.0 if overtime else 25.0
	w.timer = 2
	w.gear.hp = 1
	w.arsenal.reset()
	var boss := w.summon(W.Campaign.champion(site,w.wave),Vector3.RIGHT*5)
	boss.age = 10.0
	boss.tier = 2
	boss.cycle = 2
	boss.cd = 2.0
	var gun := w.gear.guns[0]
	gun.pos = w.anchor(0)
	gun.aim = gun.pos.direction_to(boss.center())
	w.arsenal._shoot(w,w.gear,gun,boss)
	boss.hp = 1
	# At the same tick a shot at the shield's rim is reflected first, and
	# another would hit the player if the victorious parry did not end combat.
	for distance: float in ([2.1] if overtime else [0.53,2.1]):
		var orb := W.Orb.new()
		orb.hostile = true
		orb.source = boss.kind
		orb.p = Vector3.RIGHT*distance+Vector3.UP
		orb.v = Vector3.LEFT*6
		w.orbs.append(orb)
	w.step(STEP,Vector3.ZERO)
	var outro := w.phase==W.Phase.FIGHT and w.final_clock==0 and w.enemies.is_empty() and w.orbs.is_empty()
	for i in 72: w.step(STEP,Vector3.ZERO)
	return Vector2i(int(w.gear.hp==0),int(outro and w.phase==W.Phase.CLEARED and w.gear.hp==1))
