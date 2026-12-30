extends SceneTree
## Headless checks for mesh bounds, real weapon dispatch, dash lanes, recycling
## and audio transitions. Pose studies use tools/v2/range.gd on the target renderer.
const World := preload("res://battle/world.gd")
const Gun := preload("res://art/weapon.gd")
const Foe := preload("res://art/foe.gd")
const Warning := preload("res://art/foe_warning.gd")
const Effects := preload("res://battle/effects.gd")
const Mixer := preload("res://audio/mixer.gd")
const Fight := World.Encounter
const DT := 1.0/60
var failures := 0
var checks := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool,label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func _geometry() -> void:
	# A nearly collinear bevel can extrude a single triangle tens of metres.
	for kind in Fight.NAMES.size():
		var foe := Foe.new(kind)
		var hull := foe.body.mesh.get_aabb()
		var span := 6.0 if Fight.is_boss(kind) else (4.5 if Fight.is_elite(kind) else 2.2)
		var bounds := AABB(Vector3.ONE*(-span),Vector3.ONE*(2*span))
		_check(hull.is_finite() and bounds.encloses(hull),"foe %d mesh %s exceeds ±%.2f m"%[kind,hull,span])
		if Fight.is_boss(kind):
			print(Fight.NAMES[kind]," bind-pose AABB ",hull)
			foe.position = Vector3.BACK*4.0
			foe.protect_player(Vector3.ZERO,Vector3(0,20,19))
			_check(foe._fold>0.75,"halo clears the player")
			foe.pose(3.0,0.82,0.2,false,2,0.28)
		else:
			foe.pose(1.0,0.85,0.95,true,0,1.0,0.4)
		foe.pose(1.2,0.0,0.1,true,0,1.0,0.4)
		foe.reset_pose()
		_check(foe._surface==Vector4.ZERO and not foe._slam and foe._fold==0 and
			foe._held_time==0 and foe._previous==0 and foe._released<0,"stale foe pose")
		foe.free()
	for kind in World.Build.WEAPONS:
		var gun := Gun.new(kind)
		var sibling := Gun.new(kind)
		_check(gun._vane_light!=sibling._vane_light,"per-mount vane material")
		for mesh: MeshInstance3D in gun.find_children("*","MeshInstance3D",true,false):
			var hull := mesh.mesh.get_aabb()
			var bounds := AABB(Vector3.ONE*(-1.65),Vector3.ONE*3.3)
			_check(hull.is_finite() and bounds.encloses(hull),"gun bevel %d %s"%[kind,mesh.name])
		for rank in 3:
			gun.set_rank(rank)
			for step in 12:
				gun.pose(0.36+step*DT,1-step/11.0,step/11.0)
				_check(gun._action.transform.is_finite() and gun._action.basis.determinant()>0,
					"finite weapon animation %d"%kind)
			_check(gun._trim.visible==(rank>=1) and gun._fins.visible==(rank>=2),"rank hardware")
			# Re-rendering a paused frame must never accumulate offsets.
			gun.pose(0.43,0.28,0.47)
			var parts := gun.find_children("*","MeshInstance3D",true,false)
			var first := []
			for part: MeshInstance3D in parts:
				first.append(part.transform)
			for frame in 60:
				gun.pose(0.43,0.28,0.47)
			for j in parts.size():
				_check(parts[j].transform.is_equal_approx(first[j]),"pose drift %d/%s"%[kind,parts[j].name])
		gun.free()
		sibling.free()

func _dash() -> void:
	var w := World.new(41037)
	w.player = Vector3.BACK*4.1
	var e := w.summon(3,Vector3.ZERO)
	e.hp = e.max_hp*0.4
	e.age = 3.0
	var holder := Node3D.new()
	root.add_child(holder)
	var markers := {}
	var plane := PlaneMesh.new()
	plane.material = ShaderMaterial.new()
	plane.material.shader = preload("res://art/warning.gdshader")
	Fight._windup(w,e,Fight.Art.DASH)
	Warning.sync(holder,markers,e,plane)
	var parts: Array = markers[e].parts
	_check(parts.size()==7,"lion dash and six landing headings")
	var first: float = parts[0].scale.z
	var original: Transform3D = parts[1].transform
	Fight._strike(w,e)
	for i in 16:
		Fight.ai(w,e,DT)
		Warning.sync(holder,markers,e,plane)
		_check(markers.has(e) and parts[0].scale.z<first and parts[1].transform==original,
			"moving dash shortens without losing the volley")
		first = parts[0].scale.z
	for i in 50:
		Fight.ai(w,e,DT)
		if e.state!=World.Act.DASH:
			break
	Warning.sync(holder,markers,e,plane)
	_check(markers.is_empty() and w.orbs.size()==6,"lane retires after release")
	holder.free()

func _bursts(fx: Effects,mix: Mixer) -> void:
	for kind in World.Build.WEAPONS:
		for rank in 3:
			fx.reset()
			mix.reset_run()
			mix.scene(0,false)
			var w := World.new(41037)
			var mount := World.Build.Mount.new(kind)
			mount.rank = rank
			mount.pos = Vector3.UP
			var enemy := w.summon(3,Vector3.BACK*5.0)
			mount.aim = mount.pos.direction_to(enemy.center())
			var dispatch := func(key,a,b,power):
				fx.emit(key,a,b,power,w.arsenal.firing_rank)
				mix.combat(key,power,w.arsenal.firing_rank)
			w.fx.connect(dispatch)
			w.arsenal._shoot(w,w.gear,mount,enemy)
			w.fx.disconnect(dispatch)
			var pulse := fx.pulses.front() as Effects.Pulse
			_check(pulse.rank==rank and w.arsenal.firing_rank==0,"rank tracks originating weapon")
			_check(mix.TIMBRES.has(pulse.kind) and mix.previous.has(pulse.kind),"primary gun audio")
			_check(mix.layer_times.has(mix.TIMBRES[pulse.kind])==(rank>0),"layer follows rank")
			for i in 4:
				fx.draw_frame(w,DT)
			_check(fx.count>32 and fx.glints>0,"visible burst")
	var arena := World.new(41037)
	fx.reset()
	for cycle in 3:
		for i in 420:
			fx.emit("critical",Vector3.BACK,Vector3.RIGHT,32)
		_check(fx.particles.size()==Effects.FULL_DEBRIS and fx.pulses.size()==Effects.MAX_PULSES,
			"high density fills exact budgets")
		fx.draw_frame(arena,DT)
		_check(fx.count<=Effects.MAX_CUBES and fx.glints<=Effects.MAX_LIGHTS,"batch limits")
		fx.draw_frame(arena,1.0)
		_check(fx.particles.is_empty() and fx.pulses.is_empty(),"spent batches retire")
		_check(fx.spare_particles.size()==Effects.FULL_DEBRIS and fx.spare_pulses.size()==Effects.MAX_PULSES,
			"no growth after recycling")
	fx.emit("break",Vector3.ZERO,Vector3.BACK,0)
	fx.emit("break",Vector3.ZERO,Vector3.BACK,0)
	fx.emit("break",Vector3.ZERO,Vector3.BACK,0)
	_check(fx.streak==3 and fx.pulses.back().kind=="chainbreak","third kill seal")
	fx.reset()
	_check(fx.streak==0 and fx.pulses.is_empty(),"wave resets streak")

func _audio(mix: Mixer) -> void:
	mix.reset_run()
	mix.scene(0,false)
	mix.scene(0,true)
	mix._process(Mixer.CROSSFADE*0.5)
	_check(mix.music.volume_linear>0 and mix.fading.volume_linear>0 and is_equal_approx(mix.cross,0.5),
		"crossfade overlap")
	mix._process(Mixer.CROSSFADE*0.55)
	_check(mix.theme=="market" and mix.cross==1 and not mix.fading.playing,"end crossfade")
	mix.scene(14,false)
	mix._process(0.61)
	mix.dim = true
	mix._process(0.28)
	_check(mix.music.volume_db<=-19.9,"pause ducks music")
	mix.dim = false
	for id in Mixer.MASTERS:
		_check(mix.clips[id].resource_path.ends_with("/mk2_"+id+".wav"),"composite "+id)
	mix.combat("rail",1,2)
	var main := mix.voices[0]
	var before := main.volume_db
	var top := mix.voices[18]
	var layer_db := top.volume_db
	mix.combat("warn",13)
	_check(main.volume_db<before-4.0 and top.volume_db<layer_db-5.0,"alert clears already playing shots")
	mix.cue("purchase")
	var stamp := mix.voices[1].volume_db
	mix._process(0.25)
	_check(is_equal_approx(main.volume_db,before) and is_equal_approx(layer_db,top.volume_db),
		"attack faders recover")
	_check(is_equal_approx(mix.voices[1].volume_db,stamp),"unmodified UI fader")
	mix.combat("hurt",1)
	for key in Mixer.TIMBRES:
		mix.combat(key,1.0,2)
	_check(mix.voices[16].stream==mix.clips.hurt and mix.voices[17].stream==mix.clips.warn,
		"gunfire never evicts hurt or warning cues")
	mix.combat("phase",2)
	_check(mix.eclipse_tier==2 and mix.voices[21].stream==mix.layers.corona,"eclipse phase")
	for i in 3:
		mix.combat("break",0)
	_check(mix.voices[20].stream==mix.layers.chime,"quick kill chime")
	mix.combat("break",13)
	_check(mix.coda>1.5 and mix.voices[21].stream==mix.layers.dawn,"crow death tail")
	for id in Effects.Regents.COURT:
		var names: Array = Effects.Regents.COURT[id]
		mix.combat("arrival",id,0,id)
		_check(mix.voices[21].stream==mix.clips[names[0]],"arrival timbre")
		mix._process(1.0)
		mix.combat("phase",2,0,id)
		_check(mix.eclipse_tier==2 and mix.voices[21].pitch_scale>1.3,"phase harmony")
		mix.combat("break",id,0,id)
		_check(mix.voices[21].stream==mix.clips[names[1]],"defeat timbre")
	for key in ["hurt","warn","rosette","waterdrop","rosette"]:
		mix.combat(key,0)
	for key in Mixer.TIMBRES:
		mix.combat(key,1.0,2)
	for pair in [[16,"hurt"],[17,"warn"],[23,"rosette"],[24,"waterdrop"]]:
		_check(mix.voices[pair[0]].stream==mix.clips[pair[1]],"defended sound "+pair[1])
	mix.mute(true)
	mix.combat("rail",1,2)
	for voice in mix.voices:
		_check(not voice.playing,"mute stops all pooled voices")
	mix.reset_run()
	mix.scene(0,false)
	mix.mute(false)
	_check(mix.coda==0 and mix.density==0 and mix.kill_count==0 and mix.previous.is_empty(),"new run state")
	mix.shutdown()

func _run() -> void:
	_geometry()
	_dash()
	var fx := Effects.new()
	var mix := Mixer.new()
	root.add_child(fx)
	root.add_child(mix)
	mix.set_process(false)
	_bursts(fx,mix)
	_audio(mix)
	print("D_FX checks=",checks," failures=",failures)
	quit(int(failures>0))
