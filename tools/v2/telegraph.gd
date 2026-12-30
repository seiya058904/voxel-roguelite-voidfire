extends "review.gd"
const Guard := preload("res://art/foe_warning.gd")
const Attack := World.Encounter

func verify(ok: bool,desc: String) -> void:
	if not ok:
		print("FAIL ",desc)
		rc = 1

func _run() -> void:
	app = Sample.new()
	root.add_child(app)
	app.set_physics_process(false)
	app.ui.demo = true
	var f := app.field
	var bank := f.warning_bank
	var markers := f.markers
	verify(bank.idle.size()==1 and not bank.idle[0].visible,"preheat is hidden")
	var origin: Node3D = bank.idle[0]
	app.act("start")
	var w := app.w
	var e := w.summon(1,Vector3.ZERO)
	for count in [14,1,4,2,14,1]:
		e.zones.clear()
		e.state = World.Act.WIND
		e.wind = 0.21
		for i in count:
			e.zones.append(Attack.Zone.new(i%5,Vector3.ZERO,Vector3(0.4*i,0,1.23),0.31+i*0.07))
		Guard.sync(f,markers,e,f.plane,bank)
		verify(markers[e]==origin and origin.visible and bank.idle.is_empty(),"reused")
		verify(markers[e].parts.size()==count and origin.get_child_count()==14,"footprint cap")
		for j in origin.get_child_count():
			var part := origin.get_child(j)
			verify(part.visible==(j<count),"stale part")
			if j<count:
				verify(is_equal_approx(part.scale.x,e.zones[j].radius*2.0),"previous attack width")
		e.state = World.Act.WALK
		Guard.sync(f,markers,e,f.plane,bank)
		verify(markers.is_empty() and not origin.visible and bank.idle.size()==1,"hidden")
	for i in 32:
		var other := w.summon(1,Vector3.BACK*i*0.21)
		other.state = World.Act.WIND
		other.zones.append(Attack.Zone.new(0,Vector3.ZERO,Vector3.RIGHT,0.7))
		Guard.sync(f,markers,other,f.plane,bank)
	verify(markers.size()==32,"render capacity independent of spare limit")
	app.act("home")
	await _frame(3)
	verify(markers.is_empty() and bank.idle.size()==Guard.Bank.LIMIT,"retirement")
	for spare in bank.idle: verify(not spare.visible,"invisible on title")
	print("TELEGRAPH ","PASS" if not rc else "FAIL")
	quit(rc)
