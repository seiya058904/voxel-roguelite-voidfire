extends RefCounted
## The gun and the air behind a shot move independently. A firing pulse is
## immutable after launch. These small elements are attached to the receiver.
const Brush := preload("res://art/strokes.gd")
const Mark := Brush.Mark
const Gun := preload("build.gd").Gun
const PEARL := Color(0.77,0.94,1.0)
const JET := Color(1,0.317,0.012)
const SALT := Color(0.69,0.475,0.463)
const MOSS := Color(0.017,0.998,0.49)
const ORCHID := Color(0.729,0.28,1)
const MIRROR := Color(1.0,0.797,0.669)

static func vent(f, g, rig: Node3D) -> void:
	if not is_instance_valid(rig) or rig.carrier.age>0.327: return
	var hot: float = rig.carrier.age
	var brush: Brush = f.brush
	if g.kind in [Gun.ROCKET,Gun.MORTAR]:
		var boiler: bool = g.kind==Gun.MORTAR
		for side: int in [-1,1]:
			var t := (hot-(0.039 if side>0 else 0.022))/(0.278 if boiler else 0.231)
			if t<=0.0 or t>=1.0: continue
			var pin := Vector3(side*0.366,0.572,-0.366) if boiler else Vector3(side*0.172,0.523,-0.285)
			if boiler: pin.y = 0.638+rig.fittings.pieces[1].position.y
			var p := rig.to_global(pin)
			var v := rig.global_basis*Vector3(0.287*side,0.87,0.185)
			var force := smoothstep(0.0,0.31,t)*(1.0-smoothstep(0.39,1.0,t))
			var rise: float = lerpf(0.194,1.24,smoothstep(0.0,0.56,t))*(1.0+0.14*g.rank)
			var end := p+v*rise+Vector3.UP*0.5*t
			brush.stroke(Mark.VENT,p,end,0.377+t*0.256,PEARL,0.851*force,t,side)
			f._light(p,f.face,Vector2.ONE*0.541,JET if boiler else MIRROR,force*0.376,f.Profile.HALO)
	elif (g.kind==Gun.WHEEL and rig.carrier.heat>0.54) or g.kind==Gun.FAN:
		var t := (hot-0.048)/0.221
		if t<=0 or t>=1: return
		var p := rig.to_global(Vector3(0.31,0.184,-0.17))
		var to := p+rig.global_basis*Vector3(0.394,0.56+0.43*t,-0.256)
		brush.stroke(Mark.VENT,p,to,0.279,SALT,0.51*sin(PI*t),t,0.85)

static func flash(f, q, gun: Node3D, mouth: Vector3, forward: Vector3, tint: Color,
		age: float, gain: float, radius: float) -> void:
	var brush: Brush = f.brush
	var cross: Vector3 = f._shot_axes(forward).y
	var at := mouth+forward*0.024
	var punch := gain*(1.0-smoothstep(0.027,0.091,age))
	match q.kind:
		"round","twin":
			# Hot central spear with shorter slits on the two sides of the brake.
			var flick := 1.0 if q.trigger%2 else -1.0
			var length := (0.62+radius*0.414)*(1.0-0.382*age/0.12)
			brush.stroke(Mark.SPARK,at,at+forward*length,0.29*radius,JET,punch,age,flick)
			for s: int in [-1,1]:
				var tip := at+(forward*0.28+cross*(0.31*s))*radius
				brush.stroke(Mark.SPARK,at+forward*0.06,tip,0.138*radius,tint,punch,age,-s)
		"rail","laser","prism","arc","thunder","gravity","frost":
			# Draw the last few centimetres between the moving barrel and
			# the free ionised wave. It must not drag a beam through the hero.
			var d: Vector3 = q.a.direction_to(q.b)
			var lead: Vector3 = q.a+d*minf(0.308,q.a.distance_to(q.b)*0.23)
			if lead.distance_squared_to(mouth)>2.25: return
			if q.kind=="arc" and gun:
				for side: int in [-1,1]:
					var contact: Vector3 = gun._action.to_global(Vector3(side*0.237,0,0.868))
					var pin := contact.lerp(lead,0.534)+cross*side*0.078
					f._line(contact,pin,0.044*radius,PEARL)
					f._line(pin,lead,0.041*radius,ORCHID)
					f._ribbon(contact,pin,tint,0.42,gain*0.551,age)
			else:
				f._line(mouth,lead,0.032*radius,tint)
				f._ribbon(mouth,lead,tint,0.335*radius,gain,age)
			if q.kind in ["rail","frost"]:
				for i in 5:
					var a := i*1.257+age*1.739
					var off := (forward*cos(a)+cross*sin(a))
					var tip := at+off*(0.46+0.129*sin(i*3.71)+age*3.58)*radius+forward*0.29
					brush.stroke(Mark.GLASS,at+off*0.129,tip,0.068*radius,tint,punch)
		"salvo","mortar":
			for s: int in [-1,1]:
				var base := mouth+cross*(0.113*s)
				var tip := base+(forward*0.825+cross*s*0.824)*radius
				brush.stroke(Mark.SPARK,base,tip,0.427*radius,JET,punch,age,s*0.71)
				brush.stroke(Mark.SPARK,base,tip-forward*0.27,0.227*radius,f.HONEY,punch*0.75,age,-s)
		"scatter":
			# The five ports remain on the moving slide after the shot.
			if gun:
				for j in range(-2,3):
					var fwd := Vector3.BACK.rotated(Vector3.UP,j*0.276)
					var p: Vector3 = gun._action.to_global(Vector3(0,0,-0.195)+fwd*1.021)
					var end: Vector3 = p+gun._action.global_basis*fwd*radius*0.529
					brush.stroke(Mark.SPARK,p,end,0.147*radius,JET,punch,age,-j*0.31)
		"blade","shear","hook":
			for side: int in [-1,1]:
				brush.stroke(Mark.GLASS,mouth+cross*0.109*side,mouth+forward*0.719+cross*0.364*side,
					0.111*radius,tint,gain)
		_:
			brush.stroke(Mark.SPARK,mouth,at+forward*radius*0.567,0.221*radius,tint,0.739*gain,age,-0.341)

static func rail(f, q, t: float, dir: Vector3, span: float) -> void:
	var brush: Brush = f.brush
	var flight := minf(1.0,t*1.173)
	var power := 1.0-smoothstep(0.233,0.971,t)
	var radius: float = (0.258+0.066*q.rank)*(0.761+0.588*flight)
	var near: Vector3 = q.a+dir*minf(span*0.4,0.321+1.371*flight)
	brush.lens(near,dir,radius,MOSS,power,flight,0.648)
	var length := minf(span-0.72,8.41)
	if length<0.773: return
	var start: Vector3 = q.a+dir*0.41
	brush.stroke(Mark.HELIX,start,start+dir*length,0.923+0.149*q.rank,MOSS,power*0.978,t,0.26,length*0.388)
	if q.rank==2:
		brush.stroke(Mark.HELIX,start,start+dir*length,1.187,MOSS,power*0.763,t,0.76,length*0.388)
		brush.lens(q.a+dir*minf(span*0.72,1.45+flight*6.7),dir,radius*1.21,MOSS,power*0.845,flight,0.234)

static func laser(f,q,t: float,dir: Vector3) -> void:
	var brush: Brush = f.brush
	var length: float = q.a.distance_to(q.b)
	if length<0.94: return
	var focus: float = 0.194+q.power*0.126+q.rank*0.041
	var positions: int = 1+q.rank
	for i in positions:
		var u: float = (i+0.24+0.563*t)/positions
		var at: Vector3 = q.a.lerp(q.b,u)
		brush.lens(at,dir,focus,f.LASER,1.0-t*t,t,1.0)
		if length>3.8:
			var p := at-dir*0.317
			brush.stroke(Mark.GLASS,p-dir*0.108,p+dir*0.108,0.183,f.LASER,1-t)

static func mortar(f,q,t: float,head: Vector3) -> void:
	var brush: Brush = f.brush
	var u := maxf(t-0.227,0)
	var at: Vector3 = q.a.lerp(q.b,u)+Vector3.UP*12.8*u*(1-u)
	var axis: Basis = f._shot_axes(head-at)
	var strength: float = 1+0.176*q.rank
	brush.stroke(Mark.METEOR,at,head,0.692*strength,JET,0.95,t,-0.534)
	for s: int in [-1,1]:
		var wing := axis.y*s
		brush.stroke(Mark.METEOR,at.lerp(head,0.23)+wing*0.158,head-wing*0.071,0.457*strength,
				f.FLAME,0.94,t+0.21,s*0.943)
		var m: float = maxf(t-(0.082 if s>0 else 0.174),0.0)
		if m<=0: continue
		var ash: Vector3 = q.a.lerp(q.b,m)+Vector3.UP*12.8*m*(1.0-m)+wing*0.463
		brush.stamp(Mark.WHORL,ash,axis,0.64*strength,0.56*strength,Color(0.281,0.121,0.071),
			0.759,t*s*0.51,0.22*s)

static func rocket(f,head: Vector3,d: Vector3,age: float) -> void:
	var brush: Brush = f.brush
	var axis: Basis = f._shot_axes(d)
	var hot := head-d*0.218
	var fire := 1.17+sin(age*58)*0.147
	brush.stroke(Mark.SPARK,hot,hot-d*fire,0.43,JET,1,age,0.21)
	for side: int in [-1,1]:
		var a := hot+axis.y*side*0.06
		brush.stroke(Mark.SPARK,a,a-d*(0.623+cos(age*43+side)*0.141)+axis.y*side*0.18,0.114,
			f.HONEY,0.956,age,0.22)
	if age<0.035: return
	var normal := d.cross(axis.y).normalized()
	var plane := Basis(axis.y,normal,d)
	for j in 2:
		var t := fposmod(age*4.196+j*0.5,1.0)
		var r := 0.43+t*0.824
		var p := hot-d*minf(age*11.7,0.428+1.397*t)
		var gain := smoothstep(0.0,0.148,t)*(1.0-t*t)
		brush.stamp(Mark.SLIP,p,plane,r,r,SALT,gain*0.713,t,0.41*j)
