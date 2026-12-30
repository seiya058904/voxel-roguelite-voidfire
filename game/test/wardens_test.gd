extends SceneTree
## After a 200ms reaction, allow eight actual input directions and one turn.
## Exercise attacks as the world advances, including swept dashes and orbs.
const W := preload("res://battle/world.gd")
const K := W.Encounter.Kind
const E := W.Encounter
const C := W.Campaign
const Marker := preload("res://art/foe_warning.gd")
const DT := 1.0/60.0
var checks := 0
var errors := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool,why: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		if errors<=18: print("FAIL ",why)

func _run() -> void:
	_campaign()
	_convoy()
	_escape()
	print("WARDENS checks=",checks," failures=",errors)
	quit(int(errors>0))

func _campaign() -> void:
	var roster := {}
	for site in W.Stations.NAMES.size():
		var w := W.new(41037,0,site)
		var chiefs := []
		var share := [0,0]
		for wave in W.DURATION.size():
			w.wave = wave
			var kind := C.champion(site,wave)
			if kind>=0:
				_check(not chiefs.has(kind),"no repeated elite on campaign")
				chiefs.append(kind)
				roster[kind] = true
				_check(C.scout(site,wave)==kind,"preview matches boss")
				w.start_wave()
				w.time = C.arrive(wave)
				w._spawn(DT)
				_check(w.boss and w.boss.kind==kind and w.boss.hp==C.CHAMPION_HP[wave],"correct champion vitality")
				_check(C.champion_health(kind)==w.boss.max_hp,"codex matches actual health")
				if wave==11: _check(w.wave_name()==C.PARADE[site],"native wave title")
			for group in 50:
				var leader := C.leader(site,wave,group,0)
				var flank := C.flank(site,wave,group,0)
				_check(leader==0 or flank==0,"avoid stacked local hazards")
				_check(flank==0 or (wave>=3 and flank in C.District.LOCAL[site]),"local escort")
				if wave==12:
					share[0] += int(leader!=0 or flank!=0)
					share[1] += C.pack_size(wave,group)
		var ratio: float = share[0]/float(share[1])
		_check(ratio>0.13 and ratio<0.19,"coverage per site")
		_check(chiefs.size()==6,"six milestone fights per campaign")
	for k in E.ELITES:
		_check(roster.has(k),"elite is reachable "+str(k))

func _held() -> W:
	var w := W.new(4211)
	w.wave = 11
	w.invincible = 0.0
	w.timer = 99
	w.gear.guns[0].cooldown = 99
	return w

func _convoy() -> void:
	var bank := Marker.Bank.new()
	var holder := Node3D.new()
	root.add_child(holder)
	var plane := PlaneMesh.new()
	plane.material = ShaderMaterial.new()
	plane.material.shader = preload("res://art/warning.gdshader")
	var markers := {}
	for x in [0.0,2.79,-2.79,E.Wardens.COACH_GAP,-E.Wardens.COACH_GAP]:
		var w := _held()
		w.player = Vector3.ZERO
		var e := w.summon(K.ENGINE,Vector3.FORWARD*10)
		E._windup(w,e,E.Art.FREIGHT)
		Marker.sync(holder,markers,e,plane,bank)
		_check(e.zones.size()==3 and markers[e].parts.size()==3,"all rails visible")
		w.player.x = x
		var hp := w.gear.hp
		E._strike(w,e)
		for tick in 100:
			E.ai(w,e,DT)
			Marker.sync(holder,markers,e,plane,bank)
			if e.state!=w.Act.DASH: break
			var u := E.Wardens.progress(e,e.p)
			for i in 3:
				var z: E.Zone = e.zones[i]
				var piece: MeshInstance3D = markers[e].parts[i]
				var next := z.a.lerp(z.b,u)
				_check(is_equal_approx(piece.scale.z,next.distance_to(z.b)+2*z.radius),"moving collision and remaining lane")
		_check((w.gear.hp<hp)==(absf(x)!=2.79),"sidecar sweep and central gaps x=%.2f"%x)
		_check(markers.is_empty(),"markers retired")
	holder.free()

func _escape() -> void:
	var stats := [0,0,0]
	var corner := W.LIMIT
	for k in range(K.BARGE,K.MASK+1):
		for at: Vector3 in [Vector3.ZERO,Vector3(0,0,corner.z),Vector3(corner.x,0,0),corner]:
			for delta: Vector3 in [Vector3.LEFT*0.51,Vector3(-4,0,-4),Vector3.LEFT*11.0]:
				for incoming: Vector3 in [Vector3.ZERO,Vector3.BACK,Vector3.LEFT]:
					for cycle in 4:
						var n := _dodge(at,delta,incoming,k,cycle)
						stats[0] += 1
						stats[1] += int(n>=8)
						stats[2] += int(n<0)
						_check(n>=0,"route %s cycle %d at %s origin %s moving %s"%[E.NAMES[k],cycle,at,delta,incoming])
	print("Warden dodges trials/turn/failed ",stats)

func _dodge(at: Vector3,delta: Vector3,incoming: Vector3,k: int,cycle: int) -> int:
	for option in 24:
		var w := _held()
		w.player = at
		w.velocity = incoming*w.gear.speed()
		var e := w.summon(k,at+delta)
		e.age = 2.0
		e.cycle = cycle
		if cycle>=2: e.hp = e.max_hp*0.335
		E._windup(w,e,E._pattern(w,e))
		var hp := w.gear.hp
		var first := Vector3.RIGHT.rotated(Vector3.UP,PI/4*(option%8))
		var change := 0 if option<8 else (1 if option<16 else -1)
		var last := first.rotated(Vector3.UP,PI/4*change)
		var ticks := ceili(e.delay/DT)
		var tail := 80 if e.attack in [E.Art.TRANSIT,E.Art.FURROW,E.Art.BROADSIDE,E.Art.FREIGHT] else 3
		for tick in ticks+tail:
			w.step(DT,incoming if tick<12 else (first if tick<ticks/2+6 else last))
			if w.gear.hp!=hp: break
		if w.gear.hp==hp: return option
	return -1
