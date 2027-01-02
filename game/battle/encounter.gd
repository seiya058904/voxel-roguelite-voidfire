extends RefCounted
## Immutable, ground-space attack geometry is shared by the renderer, escape
## advice and hit tests. Moving attacks advance along this locked geometry.
const World := preload("world.gd")
const Arc := preload("orbit_path.gd")
const Regents := preload("regents.gd")
const Wardens := preload("wardens.gd")
const Coast := preload("coast.gd")
const District := preload("district.gd")
const Kind := District.Kind
const ELITES := [Kind.LION,Kind.FOX,Kind.BELL,Kind.BARGE,Kind.BULL,Kind.WEAVER,Kind.STAG,Kind.ENGINE,Kind.ORRERY,Kind.MASK]
enum Form { LANE, DISK, SHOT, SUPPORT, BEAM, RING, GONG, PETAL, TRACK, COURSE }
enum Art { IDLE, DASH, VOLLEY, STOMP, BOMB, RAIN, WARD, PINCER, CALL, FORK, BELLS, SEAL, FEATHER, CORONA,
	WHIRL, CROSS, LEAP, SPILL, BLOOM, SCISSORS, POLLEN,
	CARVE, CHIME, RETURN, PUNCH, HASTE, PARCEL, PEARLS, TWIN, ECHO,
	BROADSIDE, FESTOON, FURROW, FORGE, WEB, HATCH, ANTLER, RIME, FREIGHT, SIGNALBOX, ORBIT, TRANSIT, FAN, SWAP,
	TONGS, POUR, COALS, CARILLON, LILIES, PLUMES, SCATTERSEED, ROSETTE,
	HARPOONS, PACKICE, ANCHORS, SNOWFLAKE, BARRIER, RAILWAY, WHISTLE, MINUTE,
	POUNCE, FANGS, SICKLE, VORTEX }
const ARTS := ["","冲锋","齐射","震地","引爆","墨雨","护甲","合钳","召援","分光","落钟","日印","金羽","日冕",
	"旋刃","对射","跃击","浇铸","花鸣","合斩","飞孢",
	"折线","钟鸣","折返","票印","加速","空投","珠阵","镜击","回响",
	"双舷","挂灯","开炉","锻打","织网","破茧","分岔","霜环","出站","道岔","连珠","凌日","开扇","变脸",
	"重锤","熔流","炉火","钟鸣","莲池","飞翎","撒种","花轮",
	"冰枪","冰浪","落锚","雪晶","落闸","弯轨","汽笛","报时",
	"追爪","星牙","弦月","双星"]
const NAMES := [
	"发条鼠","冲锋饭团","巡游飞碟","机械醒狮","疾风兔","爆竹灯","飞剪鱼",
	"墨雨伞","铜甲鼎","锯钳蟹","拨浪鼓","百面狐","悬钟判官","蚀日金乌",
	"旋风陀","碰珠雀","串糖兵","滚糖仔","炉甲虫",
	"铁砧猿","熔釉蜗","铃莲蛙","青竹螳","孢光蛾",
	"双刃企鹅","钟牙海象","冰帆鳐","披雪貂","检票猫",
	"磁轨鹤","急送兔","星盏水母","镜墨鱿","星漏哨",
	"灯楼鲲","铸鼎牛","锦绣蛛","极光鹿","巡线狸",
	"星仪龟","千面傀",
	"赤炉烛龙","青翎莲君",
	"巡灯鲸王","终点站长",
	"蚀星天犬"
]
const TAGS := [
	"追击","短冲","远射","冲锋 · 震地","包抄","近爆","扇射",
	"落弹","护甲","夹击","召援","分光 · 弹幕","落钟 · 召援","日印 · 金羽 · 日冕",
	"贴身回旋","双翼对射","分裂","滚动加速","正面装甲",
	"跃击","倾泻熔浆","治愈同伴","双镰合斩","孢子夹道",
	"折线滑行","空心冰环","折返冰刃","破壳疾行","方框封印",
	"加速同伴","侧滑投弹","四列珠阵","镜像交叉","重放轨迹",
	"双舷烟火","踏炉裂地","织花网","鹿角分岔","三轨齐发",
	"行星连珠","变脸换位",
	"锤阵 · 熔流 · 天钟","叠莲 · 尾翎 · 花轮",
	"冰枪 · 双锚 · 六棱雪","闸门 · 弯轨 · 时针",
	"爪印 · 弦月 · 双星"
]
const HINTS := [
	"绕开鼠群，持续移动","从冲锋带侧面离开","横移避开飞碟的弹道","侧闪冲锋，再远离砸地红圈",
	"急转弯，甩开包抄的兔子","离开灯笼脚下的引爆圈","在三发扇形弹之间穿行",
	"变向离开脚下的墨雨圈","先击破为同伴加甲的铜鼎","沿钳口前后移动，避开横切",
	"优先攻击召唤鼠群的鼓手","穿过扇形弹隙，避开分光线","横向离开落钟印记，留意援军",
	"离开日印，穿过金羽缺口，避开亮起的日冕",
	"抽身离开红圈，等它旋走再靠近","两颗弹珠会在准星处交叉，别往回走","击破后会散成两颗滚糖，提前留出距离","直线越滚越快，急转弯让它滑过去","转身慢，绕到侧后方击穿甲壳",
	"起跳后落点固定，从它脚下穿过去","三滩熔浆沿直线铺开，向侧面躲避","开花时会为周围小怪回血，优先击破","两把镰刀向前合拢，从镰刀间穿过","孢子落在行进方向两侧，沿中间穿过",
	"越过第一段冰道后还会转向，留意折角","内圈是安全区，也可直接跑到外圈","侧闪后别急着回去，冰刃会原路折返","半血时脱掉冰甲，转向更快","留在印框里，或越过发亮的四条边",
	"磁铁升起时，留意身边突然加速的小怪","兔子横穿时仍会投弹，离开包裹落点","两翼各发两颗，沿中间的空隙穿过","本体和镜像同时攻击，避开两条交线","上次落点会连向这次落点，横向闪避",
	"穿过两舷弹幕，中间通道最宽","让开冲锋路线，及时离开拳印","细丝闭合时站在网格空隙里","注意两侧弧线，穿过角枝之间","认准空轨，避开车头和两节车厢",
	"越过行星间的缝隙，躲开同心环","面具轮转后，跟着空白扇区走",
	"躲开锤印，钟鸣时走两侧断口或留在环间","莲环中心可站，花轮绽开时走进花瓣内",
	"冰浪按次序落下，踏进雪心或从缺口离开","跟着车尾过弯，时针依亮起次序落下",
	"让过落爪和新月，跟在彗尾后穿过星轨"
]
const TITLES := ["逐光","分冕","日蚀"]
const FINAL := Kind.CROW
const LIFE := [11.0,26.0,17.0,2950.0,12.0,20.0,19.0,18.0,39.0,32.0,28.0,5300.0,8300.0,18800.0,
	18.0,17.0,23.0,7.0,38.0,
	33.0,29.0,26.0,22.0,21.0,
	18.0,44.0,19.0,26.0,23.0,
	25.0,21.0,24.0,24.0,31.0,
	6100.0,8400.0,7760.0,7230.0,8900.0,
	9550.0,9700.0,
	40500.0,40500.0,
	40500.0,40500.0,
	40500.0
]
const SPEED := [2.16,1.5,1.9,1.79,3.61,2.9,2.37,1.48,1.64,2.06,1.56,3.73,2.61,3.58,
	3.5,2.21,2.43,4.48,1.96,
	2.28,1.55,1.42,3.13,1.698,
	2.61,1.77,2.27,2.23,1.72,
	1.85,3.73,1.844,2.05,1.43,
	2.89,3.4,3.06,3.71,3.68,
	2.126,3.121,
	3.13,3.47,
	3.24,3.46,
	3.62
]
const RADIUS := [0.42,0.54,0.51,1.37,0.41,0.49,0.51,0.55,0.63,0.64,0.55,1.33,1.46,1.77,
	0.49,0.48,0.43,0.337,0.674,
	0.624,0.555,0.586,0.529,0.49,
	0.438,0.683,0.55,0.496,0.5,
	0.54,0.471,0.541,0.48,0.485,
	1.58,1.372,1.432,1.245,1.39,
	1.578,1.187,
	2.07,1.79,
	2.17,1.86,
	2.03
]
const HIT_Y := [0.46,0.61,1.14,1.55,0.50,0.87,0.89,0.91,0.59,0.49,0.75,1.43,1.52,2.02,
	0.55,1.07,0.77,0.373,0.474,
	0.737,0.57,0.594,0.725,1.031,
	0.52,0.59,0.944,0.48,0.68,
	0.78,0.62,1.11,1.003,0.891,
	1.61,1.128,1.307,1.326,1.145,
	1.23,1.64,
	2.52,2.34,
	2.53,2.21,
	2.12
]
const DROPS := [1,2,2,12,1,1,2,2,3,2,2,16,20,30,
	1,2,2,1,3,
	3,2,2,2,2,
	2,3,2,1,2,
	2,1,2,2,2,
	12,12,12,12,12,
	12,12,
	30,30,
	30,30,
	30
]
const SHOT_RADIUS := 0.19
const THRESHOLDS := [0.68,0.35]
const PATTERNS := [
	[Art.SEAL,Art.FEATHER,Art.SEAL,Art.CORONA],
	[Art.CORONA,Art.SEAL,Art.FEATHER],
	[Art.FEATHER,Art.CORONA,Art.SEAL,Art.CORONA]
]

class Zone:
	var form: int
	var a: Vector3
	var b: Vector3
	var radius: float
	var inner := 0.0
	var velocity := Vector3.ZERO
	var axis := Vector3.BACK
	const TRAIN_LENGTH := 3.171
	var cursor := 0.0
	var offset := 0.0
	var spent := false
	var orbit: Arc

	func _init(shape: int, start: Vector3, end: Vector3, width: float, hole := 0.0) -> void:
		form = shape
		a = start
		b = end
		radius = width
		inner = hole

	# A constant-speed section of circular railway, measured along the rail.
	# The sign of inner chooses the side of the chord, its magnitude the bow.
	# A car occupies [rear,front], and the warning disappears behind the tail.
	func rail_angle() -> float:
		return 2.0*atan2(absf(inner),0.5*a.distance_to(b))

	func rail_length() -> float:
		var half := a.distance_to(b)*0.5
		var sag := absf(inner)
		return (half*half+sag*sag)*rail_angle()/sag

	func rail_point(u: float) -> Vector3:
		var f := a.direction_to(b)
		var side := Vector3.UP.cross(f)*signf(inner)
		var half := a.distance_to(b)*0.5
		var sag := absf(inner)
		var t := (half*half-sag*sag)/(2.0*sag)
		var angle := rail_angle()*(2.0*u-1.0)
		return a.lerp(b,0.5)+f*(sin(angle)*(t+sag))+side*(cos(angle)*(t+sag)-t)

	func rail_fraction(at: Vector3) -> float:
		var v := a.direction_to(b)
		var half := a.distance_to(b)*0.5
		var sag := absf(inner)
		var t := (half*half-sag*sag)/(2.0*sag)
		var p := at-a.lerp(b,0.5)
		var theta := atan2(p.dot(v),p.dot(Vector3.UP.cross(v))*signf(inner)+t)
		return clampf(theta/(2.0*rail_angle())+0.5,0.0,1.0)

	# First contact of a moving circular cab with a stationary runner.
	# Call only after testing remaining_rail: the intersection might be spent.
	func rail_entry(at: Vector3,margin: float) -> float:
		var v := a.direction_to(b)
		var half := 0.5*a.distance_to(b)
		var sag := absf(inner)
		var arm := (half*half-sag*sag)/(2.0*sag)
		var side := Vector3.UP.cross(v)*signf(inner)
		var delta := at-(a.lerp(b,0.5)-side*arm)
		var reach := radius+margin
		var r := arm+sag
		var d := delta.length()
		var closest := atan2(delta.dot(v),delta.dot(side))
		# Use the half-angle formula near tangency to avoid cancellation.
		var sin_half := sqrt(maxf(0.0,(reach*reach-(d-r)*(d-r))/maxf(0.0001,4.0*d*r)))
		var advance := 2.0*asin(minf(1.0,sin_half))
		return clampf((rail_angle()+closest-advance)*r,0.0,rail_length())

	func track_gap(at: Vector3,first: float,last: float) -> float:
		var nearest := clampf(rail_fraction(at),first,last)
		return at.distance_to(rail_point(nearest))-radius

	func remaining_rail() -> float:
		return clampf((cursor-TRAIN_LENGTH)/rail_length(),0.0,1.0)

	func gong_opening() -> float:
		return minf(2.376,(radius+inner)*0.313)

	# Distance to the nearest of two circular arcs, including their end caps.
	# For a petal, inner stores the sagitta from chord to tip of either arc.
	func _petal(at: Vector3) -> float:
		var face := a.direction_to(b)
		var half := a.distance_to(b)*0.5
		var center := at-a.lerp(b,0.5)
		var x := absf(center.dot(face.cross(Vector3.UP)))
		var y := absf(center.dot(face))
		var tangent := (half*half-inner*inner)/(2.0*inner)
		if y*tangent>half*(x+tangent):
			return Vector2(x,y-half).length()
		return absf(Vector2(x+tangent,y).length()-tangent-inner)

	func _gong(at: Vector3) -> float:
		var delta := at-a
		var mid := (radius+inner)*0.5
		var x := absf(delta.dot(axis.cross(Vector3.UP)))
		var y := absf(delta.dot(axis))
		var cut := gong_opening()
		var h := sqrt(maxf(0,mid*mid-cut*cut))
		var stem := Vector2(x-cut,y-h).length() if x*h<cut*y else absf(Vector2(x,y).length()-mid)
		return stem-(radius-inner)*0.5

	func clearance(at: Vector3, margin: float) -> float:
		if spent: return INF
		if form==Form.COURSE: return orbit.closest(at,maxf(0.0,cursor-orbit.pad),1.0)-margin
		if form==Form.TRACK: return track_gap(at,remaining_rail(),1.0)-margin
		if form == Form.SHOT or form == Form.SUPPORT:
			return INF
		if form==Form.PETAL: return _petal(at)-radius-margin
		if form==Form.GONG: return _gong(at)-margin
		if form==Form.RING:
			var d := at.distance_to(a)
			return maxf(d-radius,inner-d)-margin
		var abx := b.x-a.x
		var abz := b.z-a.z
		var ab2 := abx*abx+abz*abz
		var dx := at.x-a.x
		var dz := at.z-a.z
		if ab2>1e-10:
			var t := clampf((dx*abx+dz*abz)/ab2,0.0,1.0)
			dx -= abx*t
			dz -= abz*t
		return sqrt(dx*dx+dz*dz) - radius - margin


static func is_boss(kind: int) -> bool:
	return kind == FINAL or kind >= Kind.FOUNDRY


static func title(kind: int,tier: int) -> String:
	return TITLES[tier] if kind==FINAL else Regents.PHASES[kind][tier]


static func is_elite(kind: int) -> bool:
	return kind >= Kind.BARGE or kind == Kind.LION or (kind >= Kind.FOX and kind <= FINAL)


static func tell(e) -> String:
	return ARTS[e.attack] if not e.zones.is_empty() else ""


static func damage_cap(e) -> float:
	if not is_boss(e.kind):
		return e.hp
	# End each phase on the next break in the attack rhythm. Crossings cannot
	# cancel a locked telegraph. Clamp effective damage as well as health.
	if e.tier < THRESHOLDS.size():
		return maxf(0.0, e.hp - e.max_hp * THRESHOLDS[e.tier])
	# A release and a lethal hit can share a tick. Keep the first gold feathers
	# in play through recovery, before the victory sequence clears all orbs.
	if e.cycle == 0 or (e.cycle == 1 and e.attack != Art.IDLE):
		return maxf(0.0,e.hp-1.0)
	return e.hp


static func clearance(at: Vector3, e, margin: float) -> float:
	var gap := INF
	for z: Zone in e.zones:
		gap = minf(gap,z.clearance(at,margin))
	return gap


static func _end(a: Vector3, dir: Vector3, reach: float, limit: Vector3) -> Vector3:
	for axis in [0,2]:
		if absf(dir[axis]) > 0.0001:
			reach = minf(reach,(signf(dir[axis])*limit[axis]-a[axis])/dir[axis])
	return a + dir*maxf(0.0,reach)


static func _beam(w,e,a: Vector3,dir: Vector3,length: float,width: float) -> void:
	var b := _end(a,dir,length,w.LIMIT)
	if a.distance_squared_to(b) > 0.01:
		e.zones.append(Zone.new(Form.BEAM,a,b,width))


static func _disk(e,p: Vector3,radius: float) -> void:
	e.zones.append(Zone.new(Form.DISK,p,p,radius))


static func _shot(w,e,angle: float,speed: float,length := 10.0) -> void:
	var dir: Vector3 = e.dir.rotated(Vector3.UP,angle)
	var z := Zone.new(Form.SHOT,e.p,_end(e.p,dir,length,w.LIMIT),SHOT_RADIUS)
	if z.a.distance_squared_to(z.b)<0.0036:
		return
	z.velocity = dir*speed
	e.zones.append(z)


static func _pattern(w,e) -> int:
	var d: float = e.p.distance_squared_to(w.player)
	if e.kind>=Kind.FOUNDRY: return Regents.pattern(w,e,d)
	if e.kind>=Kind.BARGE:
		return Wardens.pattern(w,e,d)
	if e.kind>=Kind.SKATER:
		return Coast.pattern(w,e,d)
	if e.kind>=Kind.TOP:
		return District.pattern(w,e,d)
	match e.kind:
		1: return Art.DASH if d < 6.2*6.2 else Art.IDLE
		2: return Art.VOLLEY if d < (14.0*14.0 if w.wave > 0 else 10.0*10.0) else Art.IDLE
		3:
			if e.cycle % 2 == 0:
				return Art.DASH if d < 16.4*16.4 else Art.IDLE
			return Art.STOMP if d <= 4.1*4.1 or e.cd <= -1.3 else Art.IDLE
		5: return Art.BOMB if d <= 2.7*2.7 else Art.IDLE
		6: return Art.VOLLEY if d < 12.2*12.2 else Art.IDLE
		7: return Art.RAIN if d < 13.5*13.5 else Art.IDLE
		8: return Art.WARD if d < 14.0*14.0 else Art.IDLE
		9: return Art.PINCER if d < 4.0*4.0 else Art.IDLE
		10: return Art.CALL if d < 13.0*13.0 else Art.IDLE
		11:
			if d < 16.0*16.0:
				return Art.VOLLEY if e.cycle % 2 == 0 else Art.FORK
		12:
			if d < 16.0*16.0:
				return Art.CALL if e.cycle % 3 == 2 else Art.BELLS
		FINAL:
			if d < 18.0*18.0:
				var row: Array = PATTERNS[e.tier]
				return row[e.cycle % row.size()]
	return Art.IDLE


static func _windup(w,e,attack: int) -> void:
	e.state = w.Act.WIND
	e.attack = attack
	e.slam = attack == Art.STOMP or attack == Art.BOMB
	e.wind = 0.0
	e.segment = 0
	e.zones.clear()
	e.target = w.player
	if e.dir.is_zero_approx():
		e.dir = Vector3.BACK
	var side: Vector3 = e.dir.rotated(Vector3.UP,PI*0.5)
	var hot: bool = e.hp < 0.50*e.max_hp
	match attack:
		Art.DASH:
			e.delay = 1.12 if e.kind == 3 else 0.76
			e.target = _end(e.p,e.dir,15.5 if e.kind == 3 else 7.15,w.LIMIT)
			e.zones.append(Zone.new(Form.LANE,e.p,e.target,RADIUS[e.kind]))
			if e.kind == 3 and (hot or w.wave==11):
				# The release at the landing spot also needs visible directions.
				for i in 6:
					var dir: Vector3 = e.dir.rotated(Vector3.UP,TAU*i/6.0)
					var z := Zone.new(Form.SHOT,e.target,_end(e.target,dir,2.6,w.LIMIT),SHOT_RADIUS)
					if z.a.distance_squared_to(z.b)<0.0036:
						continue
					z.velocity = dir*5.5
					e.zones.append(z)
		Art.STOMP:
			e.delay = 1.12
			_disk(e,e.p,w.SLAM_RADIUS)
			var count := 12 if hot else 8
			for i in count:
				_shot(w,e,TAU*i/count,5.6,5.45)
		Art.VOLLEY:
			if e.kind == 2:
				e.delay = 0.68
				_shot(w,e,0.0,7.05,15.0)
			elif e.kind == 6:
				e.delay = 0.82
				for i in [-1,0,1]:
					_shot(w,e,0.295*i,6.7,8.2)
			else:
				e.delay = 0.95 if hot else 1.03
				var count := 9 if hot else 7
				var offset := 0.125 if e.cycle % 4 == 0 else -0.125
				for i in count:
					# On the rematch the broad fan splits into two combs, with
					# a deliberate channel on alternating sides of the player.
					var angle: float = (i-(count-1)*0.5)*0.275+offset
					if w.wave==13 and (i-count/2)*offset>=0.0:
						angle += 0.28*signf(offset)
					_shot(w,e,angle,7.3,7.5)
		Art.BOMB:
			e.delay = 0.88
			_disk(e,e.p,2.57)
		Art.RAIN:
			e.delay = 1.02
			e.target = (w.player+w.velocity*0.31).clamp(-w.LIMIT,w.LIMIT)
			_disk(e,e.target,1.92)
		Art.WARD, Art.CALL:
			e.delay = 0.72 if attack == Art.WARD else 0.93
			e.zones.append(Zone.new(Form.SUPPORT,e.p,e.p,4.1 if attack == Art.WARD or e.kind == 12 else 2.4))
		Art.PINCER:
			e.delay = 0.8
			e.target = e.p.lerp(w.player,0.92)
			e.zones.append(Zone.new(Form.BEAM,_end(e.target,-side,3.36,w.LIMIT),_end(e.target,side,3.36,w.LIMIT),0.65))
		Art.FORK:
			e.delay = 1.17
			var arms := 2 if hot else 1
			for i in range(-arms,arms+1):
				_beam(w,e,e.p,e.dir.rotated(Vector3.UP,0.49*i),20.0,0.52)
		Art.BELLS:
			e.delay = 1.22
			# Spread predictions along the last observed running line.
			var axis: Vector3 = w.velocity.normalized() if w.velocity.length_squared() > 0.5 else side
			for i in range(-1,2):
				var point := _end(w.player,axis*signi(i),absf(i)*4.5,w.LIMIT)
				if i == 0 or point.distance_squared_to(w.player) > 4.0:
					_disk(e,point,2.24 if hot else 1.97)
		Art.SEAL:
			e.delay = 1.25-0.08*e.tier
			e.target = (w.player+w.velocity*0.27).clamp(-w.LIMIT,w.LIMIT)
			_disk(e,e.target,2.7)
			if e.tier > 0:
				for sign_x in [-1,1]:
					var p := _end(e.target,side*sign_x,5.4,w.LIMIT)
					if p.distance_squared_to(e.target)>15.0:
						_disk(e,p,2.05)
			if e.tier == 2:
				for sign_z in [-1,1]:
					var p := _end(e.target,e.dir*sign_z,5.4,w.LIMIT)
					if p.distance_squared_to(e.target)>15.0:
						_disk(e,p,2.05)
		Art.FEATHER:
			e.delay = 1.18-0.07*e.tier
			var count: int = 16+4*e.tier
			var reach := clampf(e.p.distance_to(w.player)+1.2,6.65,14.2)
			for i in count:
				# Two diametrically opposite gaps, offset from the player's ray.
				if (i+2)%int(count/2.0) < 2:
					continue
				_shot(w,e,TAU*i/count,5.9+0.48*e.tier,reach)
		Art.CORONA:
			e.delay = 1.31-0.07*e.tier
			if e.tier == 2:
				for i in 8:
					_beam(w,e,e.p,e.dir.rotated(Vector3.UP,TAU*i/8),22,0.76)
			else:
				# The two flanking beams leave continuous escape corridors.
				for i in [-1,1]:
					var p := _end(e.p,side*i,3.8,w.LIMIT)
					if p.distance_squared_to(e.p)>10.24:
						_beam(w,e,p,e.dir,23.0,0.74)
				if e.tier == 1:
					_beam(w,e,e.p,e.dir,23.0,0.74)
		_:
			if e.kind>=Kind.FOUNDRY: Regents.lock(w,e,side)
			elif e.kind>=Kind.BARGE: Wardens.lock(w,e,side)
			elif e.kind>=Kind.SKATER: Coast.lock(w,e,side)
			else: District.lock(w,e,side)
	# An outbound shot can collapse to a point on the extreme map edge.
	if e.zones.is_empty():
		e.state = w.Act.WALK
		e.attack = Art.IDLE
		e.cd = 0.31
		return
	# A foreground warning should not detonate on the very same beat as
	# the crow's seal or corona. Set the delay once, before exposing the tell.
	if (not is_elite(e.kind) and attack not in [Art.VOLLEY,Art.WARD,Art.CALL,Art.CROSS,Art.BLOOM]
			and w.boss and is_boss(w.boss.kind) and w.boss.state==w.Act.WIND
			and w.boss.attack not in [Art.FEATHER,Art.PLUMES,Art.COALS,Art.SCATTERSEED]):
		var impact: float = w.boss.delay*(1.0-w.boss.wind)
		if absf(impact-e.delay)<0.24:
			e.delay = impact+0.26
	e.cycle += 1
	w.fx.emit("warn",e.p,e.target,e.kind)

static func _fire(w,e,z: Zone) -> void:
	var orb = w.Orb.new()
	orb.p = z.a + Vector3.UP*minf(HIT_Y[e.kind],1.17)
	orb.hostile = true
	orb.big = is_elite(e.kind)
	orb.source = e.kind
	orb.v = z.velocity
	orb.turn = z.b
	orb.home = z.a
	w.orbs.append(orb)


static func _support(w,e,radius: float) -> void:
	if e.kind==Kind.CRANE:
		Coast.rally(w,e,radius)
		return
	if e.kind==Kind.FROG:
		District.bloom(w,e,radius)
		return
	if e.kind != 10:
		for other in w.enemies:
			if other == e or is_elite(other.kind) or other.hp <= 0:
				continue
			if e.p.distance_squared_to(other.p) <= radius*radius:
				other.guard = 2.05
	if e.kind != 8:
		var count := 4 if e.kind == 12 else 2
		for i in count:
			var offset := Vector3.RIGHT.rotated(Vector3.UP,TAU*(i+0.27)/count)*1.92
			var point: Vector3 = (e.p+offset).clamp(-w.LIMIT,w.LIMIT)
			if w.player.distance_squared_to(point) >= 3.5*3.5:
				w.queue_add(4 if e.kind == 12 and i == 0 else 0,point)
	w.fx.emit("call",e.p,e.p,radius)


static func _finish(w,e) -> void:
	e.state = w.Act.RECOVER
	match e.kind:
		1: e.cd = 0.51
		2: e.cd = 0.28
		3: e.cd = 0.64
		5: e.cd = 0.29
		6,7,8,9,10: e.cd = 0.43
		11: e.cd = 0.42
		12: e.cd = 0.57
		_ when is_boss(e.kind): e.cd = 0.85 if e.tier==2 and e.cycle==1 else 0.48-0.06*e.tier
		_ when e.kind>=Kind.BARGE: e.cd = Wardens.RECOVER[e.kind-Kind.BARGE]
		_: e.cd = Coast.RECOVER[e.kind-Kind.SKATER] if e.kind>=Kind.SKATER else District.RECOVER[e.kind-Kind.TOP]
	e.zones.clear()


static func _strike(w,e) -> void:
	# Fixed area tests happen once. A dash uses the swept travel segment.
	e.wind = 0.0
	if Regents.delayed(e.kind):
		e.state = w.Act.SEQUENCE
		if Regents.play(w,e,0.0): _finish(w,e)
		return
	if e.attack in [Art.FURROW,Art.FREIGHT]:
		Wardens.release(w,e)
		e.state = w.Act.DASH
		return
	if e.attack in [Art.DASH,Art.CARVE]:
		if e.attack==Art.CARVE: e.dir = e.p.direction_to(e.zones[0].b)
		e.state = w.Act.DASH
		w.fx.emit("dash",e.p,e.target,e.kind)
		return
	if clearance(w.player,e,w.PLAYER_R) <= 0.0:
		w._hurt(3 if is_elite(e.kind) else 2,e.p,e.kind)
	if e.kind>=Kind.FOUNDRY:
		Regents.release(w,e)
		_finish(w,e)
		return
	if e.kind>=Kind.BARGE: Wardens.release(w,e)
	var fired := false
	if e.attack==Art.ECHO: e.echo = e.target
	for z: Zone in e.zones:
		match z.form:
			Form.RING:
				var event := "ringbell"
				if e.kind==Kind.STAG: event = "aurora"
				if e.kind==Kind.ORRERY: event = "epicycle"
				w.fx.emit(event,z.a,Vector3(z.inner,0,0),z.radius)
			Form.DISK:
				var event := "slam"
				match e.kind:
					Kind.BARGE: event = "festoon"
					Kind.BULL: event = "anvil"
					Kind.WEAVER: event = "hatch"
					Kind.ORRERY: event = "moonlit"
					Kind.MASK: event = "paint"
					Kind.SANDS: event = "hourfall"
					Kind.COURIER: event = "unbox"
					Kind.TOP: event = "whorl"
					Kind.MOTH: event = "spores"
					Kind.KILN: event = "pour"
					Kind.APE: event = "hammerfall"
				w.fx.emit(event,z.a,z.a,z.radius)
			Form.BEAM:
				var kind := "edict"
				match e.kind:
					Kind.WEAVER: kind = "web"
					Kind.BULL: kind = "forging"
					Kind.STAG: kind = "antler"
					Kind.ENGINE: kind = "crossing"
					Kind.MASK: kind = "unfold"
					Kind.MANTIS: kind = "snip"
					Kind.STAMP: kind = "punch"
					Kind.SQUID: kind = "reflection"
					Kind.SANDS: kind = "reverse_time"
				w.fx.emit(kind,z.a,z.b,z.radius)
			Form.SUPPORT:
				_support(w,e,z.radius)
			Form.SHOT:
				_fire(w,e,z)
				fired = true
	if fired:
		var cue := "zap"
		match e.kind:
			Kind.BARGE: cue = "broadside"
			Kind.ORRERY: cue = "orbits"
			Kind.SPARROW: cue = "paired"
			Kind.RAY: cue = "floe"
			Kind.JELLY: cue = "pearls"
		w.fx.emit(cue,e.center(),e.target,e.kind)
	if e.kind==Kind.TOP:
		e.impulse = (e.dir.cross(Vector3.UP)-e.dir)*4.2
	if e.kind == 5:
		e.impulse -= e.dir * 7.2
	_finish(w,e)


static func _dash(w: World,e: World.Enemy,dt: float) -> void:
	if e.attack==Art.FREIGHT:
		if Wardens.convoy(w,e,dt): _finish(w,e)
		return
	if e.attack==Art.CARVE:
		if Coast.carve(w,e,dt): _finish(w,e)
		return
	var to: Vector3 = e.p.move_toward(e.target,dt*(18.5 if is_elite(e.kind) else 13.2))
	var nearest: Vector3 = e.p if e.p.is_equal_approx(to) else Geometry3D.get_closest_point_to_segment(w.player,e.p,to)
	if w.player.distance_to(nearest) < RADIUS[e.kind]+w.PLAYER_R:
		w._hurt(3 if is_elite(e.kind) else 2,e.p,e.kind)
	e.p = to
	if e.p.is_equal_approx(e.target):
		for z: Zone in e.zones:
			if z.form == Form.SHOT:
				_fire(w,e,z)
		_finish(w,e)


static func _movement(w: World,e: World.Enemy,dist: float) -> Vector3:
	var dir: Vector3 = e.dir
	var speed: float = SPEED[e.kind]*(1.0+minf(0.39,0.028*w.wave))
	if e.haste>0.0: speed *= 1.35
	if e.kind>=Kind.FOUNDRY: return Regents.motion(w,e,dist,speed)
	if e.kind>=Kind.BARGE:
		return Wardens.move(e,dist,speed)
	if e.kind>=Kind.SKATER:
		return Coast.move(e,dist,speed)
	if e.kind>=Kind.TOP:
		return District.move(e,dist,speed)
	var strafe := 0.0
	match e.kind:
		2:
			strafe = 0.48
			dir *= clampf((dist-5.7)*0.75,-0.52,1.0)
		3:
			if e.cycle%2 == 1 and dist > 4.1:
				speed += 3.2
		4:
			# Flankers lead fast movement, closing directly for the last metre.
			var lead: Vector3 = w.velocity*clampf((dist-1.1)*0.135,0.0,0.92)
			dir = e.p.direction_to(w.player+lead)
			speed += 0.67*absf(sin(e.age*7.7))
		6,11:
			strafe = (-1.0 if e.cycle%2 else 1.0)*0.71
			dir *= clampf((dist-6.7)*0.66,-0.76,1.0)
		7,10,12:
			dir *= clampf((dist-8.2)*0.57,-0.47,1.0)
		9:
			strafe = 0.59*cos(e.age*2.75)
		FINAL:
			strafe = 0.44*sin(e.age*1.7)
			speed += e.tier*0.59
			dir *= clampf((dist-6.2)*0.71,-0.87,1.0)
	if strafe != 0.0:
		dir += e.dir.rotated(Vector3.UP,PI*0.5)*strafe
	return dir*speed


const NO_WINDUP := [0,4,Kind.SKEWER,Kind.ROLL,Kind.FERRET]
const CONTACT := [0,1,3,4,6,7,8,9,10,11,12,Kind.SKEWER,Kind.ROLL,Kind.SCARAB,Kind.FERRET]
const _NO_WINDUP_MASK: int = (1<<0)|(1<<4)|(1<<Kind.SKEWER)|(1<<Kind.ROLL)|(1<<Kind.FERRET)
const _CONTACT_MASK: int = (1<<0)|(1<<1)|(1<<3)|(1<<4)|(1<<6)|(1<<7)|(1<<8)|(1<<9)|(1<<10)|(1<<11)|(1<<12)|(1<<Kind.SKEWER)|(1<<Kind.ROLL)|(1<<Kind.SCARAB)|(1<<Kind.FERRET)

static func _walk(w: World,e: World.Enemy,dt: float) -> void:
	if e.kind>=Kind.TOP:
		District.steer(w,e,dt)
	else:
		e.dir = e.p.direction_to(w.player)
	var d: float = e.p.distance_to(w.player)
	var delta := _movement(w,e,d)
	if e.frozen > 0.0:
		delta *= 0.54
	e.p = (e.p+(delta+e.impulse)*dt).clamp(-w.LIMIT,w.LIMIT)
	e.impulse = e.impulse.move_toward(Vector3.ZERO,14.0*dt)
	if e.cd<=0 and (_NO_WINDUP_MASK & (1<<e.kind))==0:
		var attack := _pattern(w,e)
		if attack != Art.IDLE:
			_windup(w,e,attack)
			return
	var reach: float = RADIUS[e.kind]+w.PLAYER_R
	# Passing under the crow while its wings fold is a viable escape.
	# Every source of damage from this boss must have a committed tell.
	if ((_CONTACT_MASK & (1<<e.kind))!=0
			and (e.kind!=Kind.ROLL or e.age>=0.28) and e.p.distance_squared_to(w.player) < reach*reach):
		w._hurt(2 if is_elite(e.kind) else 1,e.p,e.kind)


static func ai(w: World,e: World.Enemy,dt: float) -> void:
	e.age += dt
	e.haste = maxf(0,e.haste-dt)
	if e.kind==Kind.FERRET: Coast.unfurl(w,e,dt)
	e.flash = maxf(0,e.flash-8.0*dt)
	e.guard = maxf(0,e.guard-dt)
	e.frozen = maxf(0,e.frozen-dt)
	if is_boss(e.kind):
		if e.age <= 1.18:
			e.guard = 1.18 - e.age
			e.dir = e.p.direction_to(w.player)
			return
		if damage_cap(e) <= 0.001:
			if e.tier == 2 or e.cycle == 0 or e.state==w.Act.WIND or e.state==w.Act.SEQUENCE:
				e.guard = maxf(e.guard,0.21)
			else:
				e.tier += 1
				e.cycle = 0
				e.state = w.Act.RECOVER
				e.guard = 0.93
				e.cd = e.guard
				w.fx.emit("phase",e.p,e.p,e.tier)
				return
	if e.frozen > 0 and e.state == w.Act.WALK and not is_elite(e.kind):
		e.p = e.p.clamp(-w.LIMIT,w.LIMIT)
		return
	e.cd -= dt
	if e.state == w.Act.WALK:
		_walk(w,e,dt)
	elif e.state == w.Act.WIND:
		e.wind = minf(1.0,e.wind+dt/e.delay)
		if e.attack==Art.POUNCE: Regents.Eclipse.jump(e)
		if e.attack==Art.PARCEL:
			e.p = e.departure.lerp(e.echo,smoothstep(0.0,1.0,e.wind))
		if e.attack==Art.LEAP:
			District.leap(e)
		if e.wind >= 1.0:
			_strike(w,e)
	elif e.state == w.Act.DASH:
		_dash(w,e,dt)
	elif e.state==w.Act.SEQUENCE:
		if Regents.play(w,e,dt): _finish(w,e)
	elif e.cd <= 0:
		e.state = w.Act.WALK
		e.attack = Art.IDLE
		match e.kind:
			1: e.cd = 1.38
			2: e.cd = 1.49
			3: e.cd = 0.35 if e.hp < 0.5*e.max_hp else 0.63
			5: e.cd = 1.08
			6: e.cd = 2.23
			7: e.cd = 2.17
			8: e.cd = 2.95
			9: e.cd = 1.04
			10: e.cd = 3.6
			11: e.cd = 0.52
			12: e.cd = 0.68
			_ when is_boss(e.kind): e.cd = 0.47-0.09*e.tier
			_ when e.kind>=Kind.BARGE: e.cd = Wardens.RELOAD[e.kind-Kind.BARGE]
			_: e.cd = Coast.RELOAD[e.kind-Kind.SKATER] if e.kind>=Kind.SKATER else District.RELOAD[e.kind-Kind.TOP]
