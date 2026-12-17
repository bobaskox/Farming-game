extends RefCounted
# Small baked, repeating brush textures, generated once and shared across world rebuilds.
const SIZE:=64
const LOW:=.80
const HIGH:=1.0

static func image(kind:int) -> Image:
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
			result.set_pixel(x,y,Color(shade,shade,shade,1.0))
	result.generate_mipmaps()
	return result
