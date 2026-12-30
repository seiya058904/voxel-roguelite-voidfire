extends "timetable_test.gd"
## Comets share one swept collision curve with their moving warnings.
const Moon := E.Regents.Eclipse

func _run() -> void:
	_impact()
	_strip()
	_landing()
	print("ECLIPSE checks=",checks," failures=",errors)
	quit(int(errors>0))

func _impact() -> void:
	# Including the start and end caps, and delays that lie between ticks.
	for rate in [20,60,120]:
		var dt: float = 1.0/rate
		for shape in [E.Art.SICKLE,E.Art.VORTEX]:
			for parity in 2:
				for u in [0.0,0.172,0.5,0.883,1.0]:
					for sign_x in [-1,1]:
						for delta in [-0.02,0.02]:
							var w := _demo(K.HOUND)
							var e := w.boss
							e.cycle = parity
							E._windup(w,e,shape)
							var z: E.Zone = e.zones[0]
							e.zones = [z]
							z.offset = 0.183
							e.state = W.Act.SEQUENCE
							var normal := Vector3.UP.cross(z.orbit.tangent(u))
							w.player = z.orbit.at(u)+normal*sign_x*(z.radius+w.PLAYER_R+delta)
							var advertised := Advice._impact(e,w.player)
							var hp := w.gear.hp
							var time := 0.0
							var first := INF
							for tick in rate*3:
								time += dt
								var expired := Moon.play(w,e,dt)
								if w.gear.hp<hp: first = minf(first,time)
								if expired: break
							_check(z.spent and is_inf(Advice._impact(e,w.player)),"clear behind the comet")
							_check((w.gear.hp<hp)==(delta<0.0),"arc ±2 cm at %d Hz"%rate)
							if delta<0:
								_check(first>=advertised-0.0001 and first<=advertised+dt+0.0001,"forecast to one tick")
							else: _check(is_inf(advertised),"no warning outside the rim")

func _strip() -> void:
	var holder := Node3D.new()
	root.add_child(holder)
	var markers := {}
	var bank := Marker.Bank.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE
	plane.material = ShaderMaterial.new()
	plane.material.shader = preload("res://art/warning.gdshader")
	for art in [E.Art.VORTEX,E.Art.FANGS,E.Art.SICKLE,E.Art.POUNCE]:
		for i in 8:
			var w := _demo(K.HOUND)
			var e := w.boss
			e.cycle = i%2
			e.dir = Vector3.BACK.rotated(Vector3.UP,TAU*i/8.0)
			e.p = -e.dir*11
			E._windup(w,e,art)
			Marker.sync(holder,markers,e,plane,bank)
			var node = markers[e]
			_check(node.parts.size()==e.zones.size(),"one draw per zone")
			for j in e.zones.size():
				var z: E.Zone = e.zones[j]
				var panel: MeshInstance3D = node.parts[j]
				if z.form!=E.Form.COURSE:
					_check(panel.mesh==plane,"restore ordinary pooled quad")
					continue
				var path := z.orbit
				_check(panel.mesh.subdivide_depth==path.STEPS+1,"two extra rows")
				var data: Vector4 = panel.get_instance_shader_parameter(&"orbit")
				_check(is_equal_approx(data.w*panel.scale.x,z.radius),"radius")
				for step in path.STEPS+1:
					var u := float(step)/path.STEPS
					var local := Vector3(sin(data.z*u),0,cos(data.z*u))*lerpf(data.x,data.y,u)
					var placed := panel.transform*local-Vector3.UP*0.045
					_check(placed.distance_to(path.at(u))<0.0001,"strip follows collision")
			for tick in 240:
				E.ai(w,e,DT)
				Marker.sync(holder,markers,e,plane,bank)
				if e.state==W.Act.RECOVER: break
				for j in e.zones.size():
					var z: E.Zone = e.zones[j]
					var part: MeshInstance3D = node.parts[j]
					_check(z.spent!=part.visible,"individual retirement")
					if z.form!=E.Form.COURSE or z.spent: continue
					var passed: float = part.get_instance_shader_parameter(&"passed")
					_check(is_equal_approx(passed,maxf(z.cursor-z.orbit.pad,0)),"visible tail")
			_check(e.state==W.Act.RECOVER and markers.is_empty(),"sequence ends")
	holder.free()

func _landing() -> void:
	for rate in [20,60,120]:
		var w := _demo(K.HOUND)
		var e := w.boss
		E._windup(w,e,E.Art.POUNCE)
		var start := e.p
		var finish := e.echo
		var height := 0.0
		w.player = Vector3.RIGHT*12
		for tick in 2*rate:
			E.ai(w,e,1.0/rate)
			height = maxf(height,e.lift)
			if e.wind<0.49 and e.state==W.Act.WIND: _check(e.p==start,"coil before leap")
			if e.state!=W.Act.WIND: break
		_check(height>2.64 and e.p.is_equal_approx(finish) and e.lift==0,"locked landing and apex")
		_check(e.zones[0].spent and e.zones[1].spent and not e.zones[2].spent,"two forepaws then trail")
