extends SceneTree
## Exercise the same firing, contact, wave reset and pickup paths used by World.
const World := preload("res://battle/world.gd")
const Build := World.Build
const Parts := preload("res://art/modules.gd")
const Gun := Build.Gun
const Chip := Build.Chip
const LEFT := Vector3.LEFT
const RIGHT := Vector3.RIGHT
const ZERO := Vector3.ZERO
const DT := 1.0/60
var checks := 0
var errors := 0
var events := {}
var tested := {}

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	_catalog()
	_crossfire()
	_reactions()
	_fields()
	_support()
	_effects()
	for id in range(Chip.SPLIT,Build.MODS.size()):
		check(tested.has(id),"trigger coverage "+str(id))
	print("LINKS checks=",checks," modules=",tested.size()," failures=",errors)
	quit(int(errors>0))

func check(ok: bool,why: String) -> void:
	checks += 1
	if not ok:
		print("FAIL ",why)
		errors += 1

func _catalog() -> void:
	var covered := {}
	for i in Build.MODS.size():
		var part := Parts.new(i)
		check(part.get_child_count()>=2 and part.get_node("Enamel").mesh.get_surface_count()>0,"geometry "+str(i))
		part.free()
	for id in Build.PARTNERS:
		for kind in Build.WEAPONS:
			var b := Build.new(169,kind)
			var works: bool = Build.PARTNERS[id].has(kind)
			check(b.allowed(id)==works,"compatibility %d/%d"%[id,kind])
			if works:
				covered[kind] = true
				check(Build.partner_names(id).contains(Build.WEAPONS[kind][0]),"codex pairing")
	for kind in Build.WEAPONS:
		check(covered.has(kind),"at least one dedicated kit "+str(kind))
	var b := Build.new(997,Gun.HOOK)
	check(not b.allowed(Chip.SNOW),"plain anchor")
	b.guns[0].rank = 2
	check(b.allowed(Chip.SNOW),"chilling anchor")
	b.open_shop()
	b.coins = 140
	b.guns.append(Build.Mount.new(Gun.TWIN))
	b.offers[Build.MOD_SLOT] = Build.WEAPONS.size()+Chip.SNOW
	b.locked[Build.MOD_SLOT] = true
	check(b.sell(0) and not b.buy(Build.MOD_SLOT) and b.undo() and b.buy(Build.MOD_SLOT),"locked incompatible sold mount and restore")

	check(b.severed_by_sale(0)==Build.MODS[Chip.SNOW][0] and b.severed_by_sale(1).is_empty(),"predict dormant kit")
	b.modules[Chip.LION] = 1
	check(b.severed_by_sale(0).is_empty(),"backup freeze source")
	b.modules[Chip.LION] = 0
	b.guns.append(Build.Mount.new(Gun.SPIRE))
	check(b.severed_by_sale(0).is_empty(),"second compatible gun")

func _cue(key: String,_a: Vector3,_b: Vector3,_amount: float) -> void:
	events[key] = events.get(key,0)+1

func make(kind: int,chip: int) -> World:
	var w := World.new(815,kind)
	check(w.gear.allowed(chip),"runtime partner "+str(chip))
	tested[chip] = true
	w.gear._install(chip)
	w.arsenal.reset()
	var g := w.gear.guns[0]
	g.aim = RIGHT
	g.pos = Vector3.UP*0.75
	g.cooldown = 999.0
	w.fx.connect(_cue)
	events.clear()
	return w

func foe(w: World,at: Vector3,life := 1000.0) -> World.Enemy:
	var v := w.summon(0,at)
	v.age = 2
	v.hp = life
	v.max_hp = life
	return v

func fire(w: World,target: World.Enemy) -> void:
	var g := w.gear.guns[0]
	g.aim = g.pos.direction_to(target.center())
	w.arsenal._shoot(w,w.gear,g,target)

func run_ticks(w: World,n: int) -> void:
	for j in n:
		w.elapsed += DT
		w.arsenal.step(w,DT)

func orb(w: World,x: float,hostile := true) -> World.Orb:
	var o := World.Orb.new()
	o.p = RIGHT*x+Vector3.UP
	o.hostile = hostile
	w.orbs.append(o)
	return o

func _crossfire() -> void:
	var w := make(Gun.WHEEL,Chip.SPLIT)
	var v := foe(w,RIGHT*5)
	var a := foe(w,RIGHT*6)
	var b := foe(w,RIGHT*8)
	var c := foe(w,RIGHT*9)
	for j in 3: fire(w,v)
	check(events.get("split")==2 and a.hp<1000 and b.hp<1000 and c.hp==1000,"two nearest split targets")
	w = make(Gun.RAIL,Chip.REVERSE)
	v = foe(w,RIGHT*5)
	a = foe(w,LEFT*6)
	b = foe(w,LEFT*11)
	fire(w,v)
	check(v.hp<1000 and a.hp<1000 and b.hp==1000,"bounded reverse rail")
	w = make(Gun.FAN,Chip.FAN)
	var home := orb(w,1,false)
	var far := orb(w,5.5)
	for i in 3: orb(w,-1-i)
	fire(w,foe(w,RIGHT*5))
	check(w.orbs.size()==3 and w.orbs.has(far) and w.orbs.has(home),"sweep only two close hostiles")
	w = make(Gun.SHEAR,Chip.DUET)
	v = foe(w,RIGHT*4)
	fire(w,v)
	run_ticks(w,12)
	check(events.get("duet")==1 and v.blade_until==0,"blade second contact")
	w = make(Gun.LASER,Chip.MIRROR)
	v = foe(w,RIGHT*4)
	a = foe(w,RIGHT*5)
	fire(w,v)
	check(events.get("reflect")==1 and is_equal_approx(a.hp,1000-1.8),"laser split off target")
	w = make(Gun.ARC,Chip.CAPACITOR)
	v = foe(w,RIGHT*4)
	fire(w,v)
	check(v.conduct_until>0 and not events.has("discharge"),"charge")
	w._hit(v,1,RIGHT,0,Gun.TWIN)
	check(events.get("discharge")==1 and v.conduct_until==0,"next weapon consumes charge")
	fire(w,v)
	w.elapsed += 1.21
	w._hit(v,1,RIGHT,0,Gun.TWIN)
	check(events.get("discharge")==1,"expired charge")

func _reactions() -> void:
	var w := make(Gun.ROCKET,Chip.COALS)
	w.arsenal._explode(w,Gun.ROCKET,ZERO,10,4)
	var v := foe(w,ZERO)
	run_ticks(w,17)
	check(v.hp==1000,"late entry waits for tick")
	run_ticks(w,37)
	check(events.get("cinder")==3 and is_equal_approx(v.hp,994.6) and w.arsenal.links.active.is_empty(),"three fire beats")
	w.arsenal._explode(w,Gun.ROCKET,ZERO,10,4,true)
	check(w.arsenal.links.active.is_empty(),"no lingering aftershock")
	w = make(Gun.MORTAR,Chip.WASP)
	v = foe(w,RIGHT*5)
	w.arsenal._explode(w,Gun.MORTAR,ZERO,10,1)
	check(events.get("wasp")==1 and is_equal_approx(v.hp,994.8),"one miss corrected")
	foe(w,ZERO)
	foe(w,RIGHT)
	w.arsenal._explode(w,Gun.MORTAR,ZERO,10,2)
	check(events.get("wasp")==1,"no extra swarm")
	w = make(Gun.FROST,Chip.SNOW)
	v = foe(w,RIGHT,1)
	var a := foe(w,RIGHT*3.39)
	var b := foe(w,RIGHT*3.41)
	w._hit(v,2,RIGHT,0,Gun.FROST)
	check(a.frozen>0 and b.frozen==0 and events.get("snowfall")==1,"freeze spread")
	w = make(Gun.DRAGON,Chip.NEWT)
	v = foe(w,RIGHT*4)
	fire(w,v)
	run_ticks(w,22)
	check(w.arsenal.links.active.size()==1 and v.carrier,"one moving seed")
	v.p = RIGHT*8
	a = foe(w,RIGHT*8.3)
	run_ticks(w,6)
	check(not v.carrier and a.hp<1000 and events.get("seedfire")==1,"follow before detonation")
	w = make(Gun.DEW,Chip.SPROUT)
	v = foe(w,RIGHT,1)
	v.etched = 0.2
	a = foe(w,RIGHT*4)
	b = foe(w,RIGHT*5)
	var marked := foe(w,RIGHT*2.3)
	marked.etched = 0.5
	var incoming := foe(w,RIGHT*1.5)
	incoming.age = 0.0
	foe(w,RIGHT*5.28)
	w._hit(v,5,RIGHT,0,Gun.RAIL)
	check(a.etched==1 and b.etched==1 and events.get("seed")==2,"transfer corrosion")
	check(incoming.etched==0 and marked.etched==0.5,"prioritize fresh targets without infecting spawns")

func _fields() -> void:
	var w := make(Gun.GRAVITY,Chip.TURBINE)
	for j in 3:
		var battery := World.Cell.new()
		battery.amount = 3
		battery.p = RIGHT*(4.1+j*4.0)
		w.cells.append(battery)
	fire(w,foe(w,RIGHT*4))
	check(w.gear.coins==6 and w.cells.size()==1 and w.gear.xp==6,"two pickups in range")
	w = make(Gun.CLOCK,Chip.ECLIPSE)
	var v := foe(w,RIGHT*4)
	fire(w,v)
	var a := foe(w,RIGHT*5)
	run_ticks(w,35)
	check(not events.has("eclipse"),"wait for eclipse")
	run_ticks(w,4)
	check(events.get("eclipse")==1 and a.hp<1000,"column on original location")
	w = make(Gun.AEGIS,Chip.QUIET)
	w.gear.guns[0].rank = 2
	v = foe(w,RIGHT*4)
	fire(w,v)
	orb(w,1)
	w._hostiles(DT)
	run_ticks(w,37)
	check(events.get("feather")==2 and w.arsenal.elements.shields.is_empty(),"remaining feathers")
	w = make(Gun.KITE,Chip.CRANE)
	v = foe(w,RIGHT*4)
	a = foe(w,RIGHT*13)
	fire(w,v)
	run_ticks(w,22)
	check(events.get("feather")==1 and a.hp<1000 and w.arsenal.links.active.is_empty(),"origami seeks farthest")
	for kind in [Gun.FORT,Gun.MINE]:
		w = make(kind,Chip.KEEP)
		v = foe(w,RIGHT*5)
		a = foe(w,Vector3(2.85 if kind==Gun.FORT else 4.13,0,4.9))
		var out := foe(w,Vector3(3,0,-7))
		fire(w,v)
		run_ticks(w,15)
		check(events.get("bastion")==1 and a.hp<1000 and out.hp==1000,"deploy cross %s"%kind)
		run_ticks(w,47)
		check(events.get("bastion")==1,"one cross per landing")

func _support() -> void:
	var w := make(Gun.LOOM,Chip.NEEDLE)
	var v := foe(w,RIGHT*4)
	var partner := foe(w,RIGHT*6)
	fire(w,v)
	var before := v.hp
	w._hit(v,15,RIGHT,0,Gun.WHEEL)
	check(is_equal_approx(1000-partner.hp,(before-v.hp)*0.3) and events.get("thread")==2,"transfer actual damage once")
	var total := w.gear.total_damage()
	check(is_equal_approx(total,2000.0-v.hp-partner.hp),"exact ledger")
	run_ticks(w,65)
	check(w.arsenal.links.ties.is_empty(),"tie timeout")
	fire(w,v)
	w.start_wave()
	check(w.arsenal.links.active.is_empty() and w.arsenal.links.ties.is_empty(),"reopen clears all links")
	w = make(Gun.MORTAR,Chip.COOLANT)
	var g := w.gear.guns[0]
	g.cooldown = 0.96
	var second := Build.Mount.new(Gun.ROCKET)
	second.cooldown = 0.62
	w.gear.guns.append(second)
	for i in 3:
		var cell := World.Cell.new()
		cell.amount = 1+i
		w.cells.append(cell)
		w.collect_cell(0)
	check(events.get("chill")==1 and is_equal_approx(g.cooldown,0.51) and second.cooldown==0.62,"cool longest")

func _effects() -> void:
	var f := preload("res://battle/effects.gd").new()
	root.add_child(f)
	var w := World.new(43)
	w.arsenal.reset()
	for rate in [20,60,120]:
		for id in f.Link.LIFE:
			f.reset()
			f.draw_frame(w,1.0/rate)
			var idle := f.count
			f.emit(id,Vector3.UP,Vector3(3.9,0.975,-0.864),1.33,2)
			f.draw_frame(w,1.0/rate)
			check(f.count>idle or f.glints>0,"pulse "+id)
			f.draw_frame(w,1.1)
			check(f.pulses.is_empty(),"expiry "+id)
	# Simulate six simultaneous casts with every matching attachment.
	f.reset()
	w.gear.guns.clear()
	var dispatch := func(key,p,q,value): f.emit(key,p,q,value,w.arsenal.firing_rank)
	w.fx.connect(dispatch)
	for k in [Gun.SHEAR,Gun.KITE,Gun.GRAVITY,Gun.CLOCK,Gun.DRAGON,Gun.MORTAR]:
		var g := Build.Mount.new(k)
		g.rank = 2
		g.pos = Vector3.UP
		w.gear.guns.append(g)
	for id in Build.PARTNERS:
		if w.gear.allowed(id): w.gear._install(id)
	for i in 24:
		var p := RIGHT.rotated(Vector3.UP,i*TAU/24)*(4.1+i%5)
		foe(w,p,4150)
	for j in 240:
		run_ticks(w,1)
		f.draw_frame(w,DT)
		check(f.count<f.MAX_CUBES and f.glints<f.MAX_LIGHTS,"batch saturation")
	w.fx.disconnect(dispatch)
	f.free()
