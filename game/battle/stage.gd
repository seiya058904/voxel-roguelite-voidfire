extends Node3D
const Warning := preload("res://art/foe_warning.gd")
const World := preload("world.gd")
const Build := preload("build.gd")
const Market := preload("res://art/market.gd")
const Panda := preload("res://art/panda.gd")
const Weapon := preload("res://art/weapon.gd")
const Foe := preload("res://art/foe.gd")
const Effects := preload("effects.gd")
const EYE := Vector3(0,20,19)
const DEFAULT_VIEW := 24.6
const FAR_VIEW := 44.8
const OLD_PANORAMA := 41.6
const OVERVIEW := Vector3(0,0,-2.98)
const CLOSE_VIEW := 17.0

var camera := Camera3D.new()
var market := Market.new()
var actor := Node3D.new()
var panda := Panda.new()
var effects := Effects.new()
var skate := preload("res://art/skate.gd").new()
var inductor := preload("res://art/inductor.gd").new()
var afterglow := preload("res://art/afterglow.gd").new()
var recoil := Vector3.ZERO
var recoil_speed := Vector3.ZERO
var root := Node3D.new()
var w: World
var focus := World.START
var view := DEFAULT_VIEW
var run_time := 0.0
var step_time := 0.0
var effort := 0.0
var braking := 0.0
var strength := 1.0
var menu := true
var units: Dictionary = {}
var reserve: Dictionary[int, Array] = {}
var markers: Dictionary = {}
var warning_bank := Warning.Bank.new()
var barrels: Dictionary = {}
var plane := PlaneMesh.new()
var indicator := ShaderMaterial.new()
var wobble := 0.0
var last_step := -1.0
var last_final := -1.0
var refresh_scene := true
var fall: Foe
var fall_center := Vector3.ZERO
var fall_age := 0.0
var fall_heading := 0.0
var lead := Vector3.ZERO
var pivot_angle := 0.0
var rack_origin := Vector3.ZERO
var last_velocity := Vector3.ZERO
var pose_time := 0.0

func _ready() -> void:
	market.setup(World.ARENA.x,World.ARENA.y)
	add_child(market)
	add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.far = 150
	camera.size = view
	actor.add_child(panda)
	actor.scale = Vector3.ONE*Panda.SCALE_IN_GAME
	add_child(actor)
	add_child(root)
	effects.rigs = barrels
	add_child(effects)
	add_child(skate)
	skate.build(World.ARENA*0.5)
	add_child(inductor)
	inductor.build(World.ARENA*0.5)
	add_child(afterglow)
	afterglow.pigment.set_shader_parameter(&"apron",World.ARENA*0.5)
	var eye := EYE.normalized()
	afterglow.eye = Basis(Vector3.RIGHT,eye.cross(Vector3.RIGHT),eye)
	indicator.shader = preload("res://art/warning.gdshader")
	indicator.set_shader_parameter(&"apron",World.ARENA*0.5)
	plane.size = Vector2.ONE
	plane.material = indicator
	Warning.preheat(self,warning_bank,plane)
	indicator.render_priority = 8
	for i in World.Encounter.NAMES.size():
		reserve[i] = []
	# The first waves in all six districts draw from this common set.
	# Preload just their immutable geometry and the three starting tools.
	if preload("res://art/bakery.gd").packaged:
		for id in 10: Foe.geometry(id)
		for id in 3: Weapon._model(id)
	# Share the two vertex programs without spawning the entire bestiary.
	for i in [0,World.Encounter.Kind.FOUNDRY]:
		var model := Foe.new(i)
		model.visible = false
		add_child(model)
		reserve[i].append(model)

func quality(low: bool) -> void:
	refresh_scene = true
	# The browser's device hint changes antialiasing and shadow resolution only.
	effects.low = low and not OS.has_feature("web")
	market.atmosphere.ssao_enabled = not low
	if OS.has_feature("web"):
		# Keep the full UI, geometry, shadows and particle systems. WebGL
		# resolves MSAA into a separate framebuffer, even on small screens.
		get_viewport().msaa_3d = Viewport.MSAA_DISABLED if low else Viewport.MSAA_2X
		RenderingServer.directional_shadow_atlas_set_size(1024 if low else 2048,true)
		return
	get_viewport().msaa_3d = Viewport.MSAA_2X if low else Viewport.MSAA_4X
	RenderingServer.directional_shadow_atlas_set_size(2048 if low else 4096,true)

func attach(sim: World, showroom := false) -> void:
	w = sim
	last_step = -1.0
	last_velocity = Vector3.ZERO
	pose_time = sim.elapsed
	run_time = 0.0
	step_time = 0.0
	effort = 0.0
	braking = 0.0
	panda.reset_motion()
	if fall:
		fall.queue_free()
		fall = null
	menu = showroom
	market.travel(w.station)
	market.display(menu)
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE if menu else Camera3D.PROJECTION_ORTHOGONAL
	lead = Vector3.ZERO
	rack_origin = w.player
	pivot_angle = 0.0
	market.sunset(-1,0.0,true)
	for model in units.values():
		model.queue_free()
	# _guns retires sold or replaced mounts. Keep the assemblies of the
	# ones we still own and reset just their motion for the new wave.
	for mount in w.gear.guns:
		if barrels.has(mount):
			barrels[mount].carrier = Weapon.Traverse.new(mount.kind)
	if not menu: Weapon.prepare(w.gear.guns)
	units.clear()
	for enemy in markers.keys():
		Warning.retire(markers,enemy,warning_bank)
	for mount in w.gear.guns:
		mount.previous = mount.pos
		mount.previous_aim = mount.aim
	effects.reset()
	skate.clear()
	inductor.clear()
	afterglow.clear()
	recoil = Vector3.ZERO
	recoil_speed = Vector3.ZERO
	actor.position = w.player
	actor.rotation.y = 0.72
	actor.rotation.z = 0.0
	panda.wrists[1].rotation.z = 0.0
	focus = w.player
	camera.size = view
	update(0.0)


func _take(kind: int) -> Foe:
	var model: Foe
	if reserve[kind].is_empty():
		model = Foe.new(kind)
		add_child(model)
	else:
		model = reserve[kind].pop_back()
		model.visible = true
	return model

func _return_model(model: Foe, kind: int) -> void:
	# Store only a short burst of each body. No orphan nodes between runs.
	if reserve[kind].size()>=8 or World.Encounter.is_elite(kind):
		model.queue_free()
		return
	model.visible = false
	model.reset_pose()
	reserve[kind].append(model)

func _enemies(dt: float) -> void:
	for e: World.Enemy in units.keys():
		if e.hp <= 0 or w.ending or w.final_clock>=0:
			if World.Encounter.is_boss(e.kind) and w.final_clock>=0:
				fall = units[e]
				# Continue the guardian's own animation clock and airborne
				# pose, including a hound defeated at the top of a pounce.
				fall_age = e.age
				fall_heading = fall.rotation.y
				fall_center = Vector3(e.p.x,fall.position.y,e.p.z)
			else:
				_return_model(units[e],e.kind)
			units.erase(e)
			Warning.retire(markers,e,warning_bank)
	if fall:
		var t := clampf(w.final_clock/0.80,0.0,1.0)
		var settle := w.final_clock*18.0
		fall.position = fall_center+Vector3.UP*(sin(t*PI)*1.31-fall_center.y*smoothstep(0.0,0.78,t))
		fall.rotation.y = fall_heading*(1.0+settle)*exp(-settle)
		fall.scale = Vector3.ONE*maxf(0.005,1.0-smoothstep(0.47,1.0,t))
		fall.pose(fall_age+w.final_clock,t,0.1+t*0.85,false,2,0.4,0.0,t)
		if t>=1.0:
			fall.queue_free()
			fall = null
	var turn := 1.0-exp(-dt*17.0)
	for e in w.enemies:
		var model: Foe = units.get(e)
		var first := model == null
		if first:
			model = _take(e.kind)
			units[e] = model
		# Classification stays fixed across pool reuse. Radial casts bank
		# toward the player without turning the wings edge-on.
		var facing := e.dir.x*0.61 if model._solar and not model._dog else atan2(e.dir.x,e.dir.z)
		model.heading = facing if first else lerp_angle(model.heading,facing,turn)
		# Publish the full transform once. Avoid decomposing the scaled basis
		# into Euler angles for every body on every simulation tick.
		var rise := smoothstep(0.00,0.28,e.age)
		var body_scale := 0.91 if model._small else 1.0
		var s := maxf(0.015,body_scale*rise)
		var c := cos(model.heading)*s
		var sn := sin(model.heading)*s
		var frame := Basis(Vector3(c,0.0,-sn),Vector3(0.0,s,0.0),Vector3(sn,0.0,c))
		model.transform = Transform3D(frame,Vector3(e.p.x,e.p.y+e.lift,e.p.z))
		if model._solar:
			rise = smoothstep(0.0,0.63,e.age)
			model.scale = Vector3.ONE*maxf(0.015,rise)
			model.rotation.z = -e.dir.x*0.092*sin(e.age*2.4)
			match e.kind:
				World.Encounter.Kind.FOUNDRY:
					# The forging wheel sinks into the floor at touchdown.
					model.position.y = 2.356*(1.0-rise)
					model.rotation.z = 0.0
					model.scale.y *= 1.0-0.156*sin(PI*smoothstep(0.513,0.872,e.age))
				World.Encounter.Kind.PEACOCK:
					model.position.y = 0.183+0.126*sin(e.age*2.868)+0.718*(1.0-rise)
				World.Encounter.Kind.ORCA:
					model.position.y = 0.432+0.216*sin(2.719*e.age)+1.556*(1.0-rise)
				World.Encounter.Kind.HOUND:
					model.position.y = e.lift+2.429*(1.0-rise)
					model.rotation.z = 0.0
					model.scale.y *= 1.0-0.173*sin(PI*smoothstep(0.512,0.798,e.age))
				World.Encounter.Kind.CONDUCTOR:
					model.position.y = 3.218*(1.0-rise)
					model.rotation.z = 0.0
					model.scale.y *= 1.0-0.116*sin(PI*smoothstep(0.593,0.87,e.age))
				_:
					model.position.y += 4.5*(1.0-rise)+0.16*sin(e.age*3.3)*rise
		if model._solar or e.kind==World.Encounter.Kind.MASK:
			model.protect_player(w.player,EYE)
		var change := 0.0
		if e.kind==World.Encounter.Kind.FERRET: change = e.momentum
		elif e.state==World.Act.DASH: change = 1.0
		var gesture := 0
		if e.attack>=World.Encounter.Art.TONGS:
			gesture = 1+(e.attack-World.Encounter.Art.TONGS)%4
		model.pose(e.age,e.wind,e.flash,e.slam,e.tier,e.guard,e.frozen,change,gesture,e.impulse,e.lift)
		# Leaving an attack still needs one sync to return its warning.
		if (e.state!=World.Act.WALK and e.state!=World.Act.RECOVER) or markers.has(e):
			Warning.sync(self,markers,e,plane,warning_bank)

func _guns(blend := 1.0, clock := -1.0) -> void:
	for g in barrels.keys():
		if not w.gear.guns.has(g):
			barrels[g].queue_free()
			barrels.erase(g)
	var to_local_frame := actor.basis.inverse()
	for i in w.gear.guns.size():
		var g := w.gear.guns[i]
		if not barrels.has(g):
			barrels[g] = Weapon.new(g.kind)
			root.add_child(barrels[g])
		var gun: Weapon = barrels[g]
		if not menu:
			var shot := gun.carrier.present(gun,g,w.elapsed if clock<0 else clock,blend,i)
			var offset := to_local_frame*(gun.position-actor.position)
			if shot:
				gun.carrier.arm = to_local_frame*(g.release-actor.position)
				panda.impulse(to_local_frame*-g.direction,0.45+2.97*gun.carrier.strength)
			panda.handles.feed(i,gun.carrier,offset)
			if w.final_clock<0: inductor.pulse(gun,g)
			continue
		gun.position = g.pos
		if absf(g.aim.y) < 0.999:
			gun.basis = Basis.looking_at(g.aim,Vector3.UP,true)
		gun.scale = Vector3.ONE*Build.Mount.gun_scale(g.rank)
		gun.set_rank(g.rank)
		gun.stroke_no = g.stroke
		gun.pose(w.elapsed+0.68*i,g.recoil,g.charge)
	inductor.submit()
	market.reflect_units(w.gear.guns,w.enemies,w.cells,barrels)

func accent(key: String, a: Vector3, b: Vector3, power: float, rank: int) -> void:
	match key:
		"hurt":
			panda.impulse(actor.basis.inverse()*(a-b),10.0,true)
			var push := (a-b).slide(Vector3.UP).normalized()
			recoil_speed = (recoil_speed+push*3.73).limit_length(4.8)
		"critical":
			afterglow.strike(a,b,power)
			# A charged hit carries through the struck chassis. Short automatic
			# bursts already have recoil at the muzzle and need no second kick.
			if power>22.0:
				recoil_speed = (recoil_speed+b*1.23*smoothstep(22.0,75.0,power)).limit_length(4.8)
		"break":
			if World.Encounter.is_elite(int(power)):
				afterglow.rupture(a,0.0,true,World.Encounter.is_boss(int(power)))
			elif effects.streak>=6 and effects.streak%6==0:
				afterglow.rupture(a,1.95,false,false)
		"burst":
			afterglow.rupture(a,power,false,false)
			var away := (w.player-a).slide(Vector3.UP)
			var pressure := 1.0-smoothstep(power,11.0,away.length())
			recoil_speed = (recoil_speed+away.normalized()*pressure*1.82).limit_length(4.8)
		"rail","scatter","salvo","mortar","round","twin","bow","ram","cluster","hook","shear","dragon","thunder","gong","solar","parry":
			var kick := (a-b).slide(Vector3.UP).normalized()
			var force := 1.34
			match key:
				"round","twin": force = 0.17
				"bow","shear": force = 0.44
				"ram": force = 1.59
				"hook": force = 0.78
				"dragon","solar","parry": force = 0.33
				"gong","thunder": force = 0.51
			force *= 1.0+rank*0.41
			recoil_speed = (recoil_speed+kick*force).limit_length(4.8)

func _camera(dt: float) -> void:
	var desired := view
	if w.boss and World.Encounter.is_boss(w.boss.kind) and view<FAR_VIEW-0.05:
		var glide := 1.0-smoothstep(0.84,1.35,w.boss.age)
		var span := w.boss.p - w.player
		# Keep both bodies in frame during entry, especially at close zoom.
		var fit := maxf((absf(span.x)+7.0)*0.67,(absf(span.z)+10.0)*0.92)
		desired = maxf(desired-1.85*glide,minf(view+4.8,fit))
		if w.boss.guard>0.0 and w.boss.tier>0:
			desired -= sin(PI*minf(1.0,w.boss.guard/0.93))*1.0
	elif w.final_clock>=0 and view<FAR_VIEW-0.05:
		desired -= 2.65*sin(PI*clampf(w.final_clock/1.15,0.0,1.0))
	camera.size = lerpf(camera.size,desired,1.0-exp(-dt*9.0))
	var x_span := maxf(0.5,World.ARENA.x*0.5+4.0-camera.size*8/9)
	var z_span := maxf(0.5,World.ARENA.y*0.5+5.7-camera.size*EYE.length()/40.0)
	var pull := Vector3.ZERO
	if w.boss:
		pull = (w.boss.p-w.player).limit_length(15.0)*(0.45 if World.Encounter.is_boss(w.boss.kind) else 0.16)
	elif w.final_clock>=0:
		pull = (fall_center-w.player)*0.45
	lead = lead.lerp(w.velocity*0.175,1.0-exp(-dt*12.0))
	var track := actor.position+pull+lead
	var at := Vector3(clampf(track.x*0.79,-x_span,x_span),0,clampf(track.z*0.85-1.6,-z_span,z_span))
	if view>=FAR_VIEW-0.05:
		at = OVERVIEW
	focus = focus.lerp(at,1.0-exp(-dt*8.9))
	var margin := Vector3(camera.size*0.815,0,camera.size*0.574)
	focus = focus.clamp(w.player-margin,w.player+margin)
	# Reserve 150 screen pixels above the highest point of the visor at
	# intermediate zooms, even when a chief pulls towards the opposite side.
	focus.z = minf(focus.z,w.player.z+0.495*camera.size-2.321)
	# Closed-form critically damped recovery. A six-gun broadside nudges
	# against the actual shot direction, without locking the player's aim.
	var spring := recoil_speed+recoil*22.0
	var falloff := exp(-22.0*dt)
	recoil = (recoil+spring*dt)*falloff
	recoil_speed = (recoil_speed-spring*(22.0*dt))*falloff
	# Keep the main vibration under 12 Hz so it still reads as a jolt at
	# 30 fps. A slower counter-motion keeps repeated salvos from droning.
	var vibration := Vector3(sin(wobble*63.0),0,cos(wobble*73.0))*0.69
	vibration += Vector3(sin(wobble*29.0),0,cos(wobble*41.0))*0.31
	var jitter := (vibration*effects.shake+recoil)*strength
	camera.look_at_from_position(focus+EYE+jitter,focus+jitter)

func update(dt: float) -> void:
	wobble += dt
	if menu:
		_showcase(dt)
		return
	market.set_process(dt>0)
	# A held pose, paused menu or hit stop can reuse the complete last batch.
	# An advanced simulation, the final animation or a quality change invalidates it.
	if dt<=0 and w.elapsed==last_step and w.final_clock==last_final and not refresh_scene:
		return
	refresh_scene = false
	last_final = w.final_clock
	if w.final_clock>=0.0:
		market.sunset(3,w.final_clock)
	elif w.boss and World.Encounter.is_boss(w.boss.kind):
		market.sunset(w.boss.tier,dt)

	var run := clampf(w.velocity.length()/w.speed(),0,1)
	if w.final_clock>=0:
		run *= 1.0-smoothstep(0.0,0.184,w.final_clock)
		effort = 0.0
		braking = 0.0
	run_time += dt * lerpf(0.869,1.35,run)
	# The post-step velocity can already include a hit, or a component can
	# have been zeroed on a wall. Interpolate the two actual endpoints.
	if last_step != w.elapsed:
		pose_time = last_step if last_step>=0 else w.elapsed
		rack_origin = w.previous_player if last_step>=0 else w.player
		if rack_origin.distance_squared_to(w.player)>1.0: rack_origin = w.player
		var delta_speed := w.velocity.length()-last_velocity.length()
		var tick := maxf(1.0/120.0,w.elapsed-last_step)
		effort = clampf(delta_speed/(tick*World.ACCELERATION),-1.0,1.0)
		braking = clampf(-delta_speed/(tick*World.BRAKE),0.0,1.0) if w.hit_flash<0.05 else 0.0
		last_velocity = w.velocity
	# Victory freezes both simulation endpoints. Pin the pilot and mounts
	# to the last position while their own celebration clocks keep ticking.
	var blend := Engine.get_physics_interpolation_fraction() if dt>0 and w.final_clock<0 else 1.0
	var prev := actor.position
	if dt>0 or last_step<0:
		actor.position = rack_origin.lerp(w.player,blend)
	elif last_step!=w.elapsed:
		actor.position = w.player
	var moved := Vector2(actor.position.x-prev.x,actor.position.z-prev.z).length()
	if dt>0 and moved<2.5: step_time += moved*Panda.BEATS_PER_M
	var target := atan2(w.facing.x,w.facing.z)
	var turning := angle_difference(actor.rotation.y,target)
	# Keep the same turn direction across the +/-pi seam on reversals.
	if absf(turning)>3.09 and absf(pivot_angle)>0.12:
		turning = signf(pivot_angle)*absf(turning)
	pivot_angle = lerpf(pivot_angle,clampf(turning,-1.0,1.0)*run,1-exp(-dt*17))
	# Bound the first turning frame without imposing a gameplay turn radius.
	var rotation_step := clampf(turning*(1.0-exp(-dt*35.0)),-dt*31.4,dt*31.4)
	actor.rotation.y += rotation_step
	panda.turn_delta = rotation_step
	var to_gun := w.gear.guns[0].aim
	var cue := angle_difference(target,atan2(to_gun.x,to_gun.z))
	_guns(blend,lerpf(pose_time,w.elapsed,blend)+maxf(0.0,w.final_clock))
	panda.trim.slots = w.gear.guns.size()
	panda.move_body(dt,run,pivot_angle,effort,clampf(cue,-0.88,0.88)*(1-0.71*run),
		braking,clampf(turning*0.93,-1.0,1.0)*run)
	panda.pose(run_time,run,w.hit_flash,step_time)
	panda.handles.animate(panda,dt,run,w.hit_flash,w.final_clock>=0)
	if w.final_clock>0.21:
		var bow := w.final_clock-0.21
		actor.rotation.y = lerp_angle(target,0.0,smoothstep(0.0,0.314,bow))
		actor.position.y = panda.finish_pose(bow,true,run_time)
	else:
		actor.position.y = sin(w.hit_flash*PI)*0.14
	if last_step != w.elapsed or w.final_clock>=0.0:
		var step := 0.0 if last_step<0 else w.elapsed-last_step
		_enemies(dt if w.final_clock>=0 else step)
		last_step = w.elapsed
	skate.advance(dt,actor,panda,run,w.hit_flash,w.final_clock>=0,effects)
	_camera(dt)
	effects.draw_frame(w,dt,actor.position.slide(Vector3.UP))
	afterglow.advance(dt,w.player)

func _showcase(dt: float) -> void:
	market.set_process(true)
	w.elapsed += dt
	# The title diorama is rendered from the same 3D level, character and guns.
	market.festival.look(camera,w.elapsed)
	actor.position = Vector3(26.31,0,4.48-World.ARENA.y/2)
	actor.rotation.y = -0.61+sin(w.elapsed*0.67)*0.11
	panda.pose(w.elapsed,0.0)
	panda.wrists[1].rotation.z = 0.0
	panda.inspect_gun(w.elapsed)
	var g := w.gear.guns[0]
	g.pos = actor.position+Vector3(-1.77,1.32+0.059*sin(w.elapsed*3.5),-0.20)
	g.aim = Vector3(-0.73,0.12+0.06*sin(w.elapsed*1.71),0.73).normalized()
	g.charge = sin(w.elapsed*3)*0.35+0.5
	_guns()

func warm_battle(omni: bool) -> void:
	# Submit one occluded tiny instance per first-battle shader behind the
	# loading screen so WebGL compiles both unlit and omni-lit variants
	# before active combat begins.
	var tiny := Transform3D(Basis.from_scale(Vector3(0.01,0.01,0.01)),w.player+Vector3(0,-2.0,0))
	var blank := Color(0,0,0,0)
	effects.glow.set_instance_transform(0,tiny)
	effects.glow.set_instance_color(0,blank)
	effects.glow.set_instance_custom_data(0,blank)
	effects.glow.visible_instance_count = maxi(1,effects.glow.visible_instance_count)
	effects.brush.multimesh.set_instance_transform(0,tiny)
	effects.brush.multimesh.set_instance_color(0,blank)
	effects.brush.multimesh.set_instance_custom_data(0,blank)
	effects.brush.multimesh.visible_instance_count = 1
	effects.fire.crowns.set_instance_transform(0,tiny)
	effects.fire.crowns.set_instance_custom_data(0,blank)
	effects.fire.crowns.visible_instance_count = 1
	effects.fire.chips.set_instance_transform(0,tiny)
	effects.fire.chips.set_instance_color(0,blank)
	effects.fire.chips.set_instance_custom_data(0,Color(0,7,0,0))
	effects.fire.chips.visible_instance_count = 1
	effects.pickups.set_instance_transform(0,tiny)
	effects.pickups.visible_instance_count = 1
	inductor.multimesh.set_instance_transform(0,tiny)
	inductor.multimesh.set_instance_color(0,blank)
	inductor.multimesh.set_instance_custom_data(0,blank)
	inductor.multimesh.visible_instance_count = 1
	afterglow.multimesh.set_instance_transform(0,tiny)
	afterglow.multimesh.set_instance_color(0,blank)
	afterglow.multimesh.set_instance_custom_data(0,Color(0,1,0,0))
	afterglow.multimesh.visible_instance_count = 1
	afterglow.visible = true
	if not warning_bank.idle.is_empty():
		var wnode: Warning = warning_bank.idle[0]
		if not wnode.pieces.is_empty():
			for j in range(1,wnode.pieces.size()):
				wnode.pieces[j].visible = false
			var p0: MeshInstance3D = wnode.pieces[0]
			p0.visible = true
			p0.position = w.player+Vector3(0,-2.0,0)
			p0.scale = Vector3(0.01,1.0,0.01)
			p0.set_instance_shader_parameter(&"form",0)
			p0.set_instance_shader_parameter(&"charge",0.0)
			wnode.visible = true
	if omni and not effects.lights.is_empty():
		var lamp: OmniLight3D = effects.lights[0]
		lamp.position = w.player+Vector3.UP*0.5
		lamp.light_color = Color.WHITE
		lamp.light_energy = 0.001
		lamp.omni_range = 4.0
		lamp.visible = true

func end_warm_battle() -> void:
	if not effects.lights.is_empty():
		effects.lights[0].visible = false
		effects.lights[0].light_energy = 0.0
	if not warning_bank.idle.is_empty():
		var wnode: Warning = warning_bank.idle[0]
		wnode.visible = false
		for p in wnode.pieces:
			p.visible = true
			p.scale = Vector3.ONE
	afterglow.clear()
	inductor.clear()
	effects.brush.clear()
	effects.fire.clear()
	effects.glow.visible_instance_count = 0
	effects.pickups.visible_instance_count = 0
	refresh_scene = true
