extends RefCounted
## Scripted controller for repeatable campaign checks and film capture only.
const World := preload("world.gd")
const Build := World.Build

static func steer(w: World) -> Vector3:
	var theta := w.time * 0.58
	var mark := Vector3(cos(theta)*10.6,0,sin(theta)*7.8)
	if w.boss and w.time>World.DURATION[w.wave]-5.0:
		mark = w.boss.p+Vector3(cos(theta),0,sin(theta))*5.3
	var direction := w.player.direction_to(mark)
	for e in w.enemies:
		var from := e.p
		if e.state in [World.Act.WIND,World.Act.DASH,World.Act.SEQUENCE]:
			# Never step back into a committed charge before it has passed.
			for i in e.zones.size():
				var z: World.Encounter.Zone = e.zones[i]
				if z.clearance(w.player,World.PLAYER_R)>=0.6: continue
				if z.form in [World.Encounter.Form.GONG,World.Encounter.Form.PETAL,World.Encounter.Form.TRACK] or e.kind in [World.Encounter.Kind.ORCA,World.Encounter.Kind.CONDUCTOR]:
					# Score the complete outline. One petal alone can lead straight
					# into its neighbour, particularly near the centre of a flower.
					var best := -INF
					var aim := direction.normalized()
					var heading := aim
					for n in 24:
						var v := Vector3.BACK.rotated(Vector3.UP,TAU*n/24.0)
						var at := (w.player+v*3.75).clamp(-w.LIMIT,w.LIMIT)
						var rating := World.Encounter.clearance(at,e,w.PLAYER_R)+0.61*v.dot(aim)
						if rating>best:
							best = rating
							heading = v
					direction += heading*3.2
					break
				var start := z.a
				if e.state==World.Act.DASH:
					if i<e.segment: continue
					if e.attack==World.Encounter.Art.FREIGHT:
						start = start.lerp(z.b,World.Encounter.Wardens.progress(e,e.p))
					elif i==e.segment:
						start = e.p
				var point := start if start.is_equal_approx(z.b) else Geometry3D.get_closest_point_to_segment(w.player,start,z.b)
				var away := point.direction_to(w.player)
				if e.state==World.Act.DASH and point.distance_to(w.player)>z.radius+World.PLAYER_R+0.6: continue
				if z.form==World.Encounter.Form.RING and point.distance_to(w.player)<(z.radius+z.inner)*0.5:
					away = -away
				if away.is_zero_approx():
					away = e.dir.cross(Vector3.UP)
				direction += away*2.2
		var clearance: float = w.player.distance_to(from)-World.PLAYER_R-World.RADIUS[e.kind]
		if clearance < 1.38:
			direction += from.direction_to(w.player)*(1.38-clearance)
	for o in w.orbs:
		if o.hostile:
			var from := Vector3(o.p.x,0,o.p.z)+o.v*0.14
			if from.distance_squared_to(w.player)<1.6:
				direction += from.direction_to(w.player)
	return direction.normalized()

static func choice(b: Build) -> int:
	var order := [7,6,3,0,1] if b.hp<6 else [7,1,4,0,11,8,10,9,6,3]
	for id in order:
		var i := b.choices.find(id)
		if i>=0:
			return i
	return 0

static func purchase(b: Build, route := 0) -> Array:
	var priority: Array = [
		[4,5,20,30,12,1,19,26,6,11,21,31,8,0,7,9,10,14,25,33,2,16,23,15,17,24,3,13,22,18,29,32,27,28],
		[0,17,18,29,3,9,22,13,16,33,7,1,10,21,5,12,6,4,24,8,2,14,25,15,11,23,19,20,28,26,32,31,30,27],
		[2,7,15,8,28,27,23,32,6,14,24,31,9,3,20,11,5,4,1,25,0,10,12,19,13,16,21,17,22,18,30,26,33,29]
	][route]
	var full := b.guns.size() >= Build.CAPACITY
	for id in priority:
		var index := b.offers.find(id)
		if index>=0 and b.coins>=b.offer_price(id):
			if not full:
				return ["buy",index]
			if b.match_base(id)>=0:
				return ["fuse",index]
	if full:
		var mod := b.offers[Build.MOD_SLOT]
		if mod>=0 and b.coins>=b.price(mod) and b.allowed(mod-Build.WEAPONS.size()):
			return ["buy",Build.MOD_SLOT]
		for i in b.guns.size():
			if b.pair(i)>=0 and b.guns[i].rank>0 and b.coins>=28:
				return ["merge",i]
	if b.reroll_cost<=9 and b.coins>=b.reroll_cost+25:
		return ["refresh",0]
	return ["next",0]
