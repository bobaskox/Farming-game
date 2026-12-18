extends RefCounted
# Small baked, repeating brush textures, generated once and shared across world rebuilds.
const SIZE:=64
const LOW:=.80
const HIGH:=1.0
const WASH_LOW:=.65

# World-space washes, independent of the tiny repeating grain texture.
# These are evaluated only while baking static mesh vertices.
static func meadow_tint(p:Vector2) -> Color:
	var pool:=sin(p.x*.62+1.15*sin(p.y*.38))*.52+cos(p.y*.53+.9*sin(p.x*.28))*.48
	var bloom:=sin(p.x*.27-p.y*.31+1.2*sin(p.y*.21))*.5+.5
	var wash:=smoothstep(-.52,.62,pool)
	var cool:=Color(.60,.82,.96)
	var warm:=Color(1.0,1.0,.62)
	var pigment:=cool.lerp(warm,wash).lerp(Color(.84,.94,.75),bloom*.24)
	var edge:=1.0-smoothstep(.04,.31,absf(pool+.17))
	return pigment.darkened(edge*.10)

static func crown_tint(p:Vector3) -> Color:
	var wash:=smoothstep(-.7,.7,sin(p.x*7.0+p.z*4.0+sin(p.y*8.0))*.58+p.y*.85)
	return Color(.60,.82,.91).lerp(Color(1.0,1.0,.65),wash)

static func image(kind:int, watercolor:bool=true) -> Image:
	var random:=RandomNumberGenerator.new()
	random.seed=17411+kind*211
	var shades:=PackedFloat32Array()
	shades.resize(SIZE*SIZE)
	# Broad tonal masses; periodic functions avoid hard tile edges.
	for y in SIZE:
		var v:=float(y)/SIZE*TAU
		for x in SIZE:
			var u:=float(x)/SIZE*TAU
			var base:=.95
			match kind:
				0:
					# Broad, overlapping meadow tones and fine irregular blade marks.
					base+=.033*sin(u*2.0+cos(v*3.0))+.025*cos(v*3.0+sin(u*2.0))
					base+=.012*sin(u*13.0+sin(v*5.0)*1.5)*cos(v*9.0+sin(u*4.0))
				1: base+=.038*sin(u*7.0+sin(v*2.0)*.8)+.018*sin(u*14.0+sin(v*2.0)*1.3)
				2: base+=.026*sin(u*3.0+cos(v*4.0))+.018*cos(v*5.0+u)
				3: base+=.029*cos(v*4.0+sin(u*2.0)*.4)
			shades[y*SIZE+x]=base+random.randf_range(-.008,.008)
	# Overlapping soft, elongated dabs with irregular dry-brush edges.
	# Wrap every stamp, so even marks crossing a border repeat seamlessly.
	for i in 34:
		var cx:=random.randi_range(0,SIZE-1)
		var cy:=random.randi_range(0,SIZE-1)
		var length:=random.randf_range(4.0,12.0)
		var width:=random.randf_range(1.3,3.8)
		var angle:=random.randf_range(-.55,.55)
		if kind==0:
			length*=.72
			width*=.76
			angle+=.55*sin(float(i)*2.39996)
		elif kind==1: angle=PI*.5+angle*.22
		elif kind==2: angle-=.3
		elif kind==3: angle*=.20
		var axis:=Vector2.from_angle(angle)
		var across:=Vector2(-axis.y,axis.x)
		var tone:=random.randf_range(.017,.048)*(1.0 if i%3==0 else -1.0)
		var reach:=ceili(length+width)
		for dy in range(-reach,reach+1):
			for dx in range(-reach,reach+1):
				var offset:=Vector2(dx,dy)
				var along:=offset.dot(axis)/length
				var side:=offset.dot(across)/width
				# Tapered ends and a broken edge mimic paint dragged by a brush.
				var edge:=1.0-along*along-side*side+.10*sin(along*12.0+side*7.0+float(i))
				if edge<=0.0: continue
				var coverage:=smoothstep(0.0,.48,edge)
				var index:=posmod(cy+dy,SIZE)*SIZE+posmod(cx+dx,SIZE)
				shades[index]+=tone*coverage
	var result:=Image.create_empty(SIZE,SIZE,false,Image.FORMAT_RGBA8)
	for y in SIZE:
		for x in SIZE:
			var shade:=clampf(shades[y*SIZE+x],LOW,HIGH)
			# Transparent-looking pigment washes baked into opaque albedo.
			# Periodic warped fields keep both colour and grain tileable.
			# No shader, additional texture, transparency or per-frame work.
			var pigment:=Color(shade,shade,shade,1.0)
			if watercolor:
				var u:=float(x)/SIZE*TAU
				var v:=float(y)/SIZE*TAU
				# Large wet-on-wet areas survive the distant game camera and mipmaps.
				var drift:=sin(u+.75*sin(v*2.0)+float(kind)*.8)*.58+cos(v+.65*cos(u*2.0))*.42
				var wash:=smoothstep(-.8,.8,drift)*2.0-1.0
				# Slight pigment accumulation on the edges of overlapping washes.
				var pooling:=1.0-smoothstep(.045,.32,absf(drift-.22))
				var grain:=sin(u*23.0+sin(v*19.0))*cos(v*21.0+sin(u*17.0))
				var strength:=1.0 if kind==0 or kind==2 else .82
				var value:=shade+strength*(.115*wash-.028*pooling+.009*grain)-.018
				# Broad warm/cool washes remain legible even when fine grain disappears.
				var tint:=strength*.045*wash
				pigment=Color(clampf(value+tint,WASH_LOW,HIGH),clampf(value+.012*strength*wash,WASH_LOW,HIGH),clampf(value-tint,WASH_LOW,HIGH),1.0)
			result.set_pixel(x,y,pigment)
	result.generate_mipmaps()
	return result
