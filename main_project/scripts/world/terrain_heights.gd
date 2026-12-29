extends RefCounted
## WORLD elevation. Sample DFU 1.1.1 DefaultTerrainSampler.GenerateSamplesJob
## and TerrainHelper.CubicInterpolator on our support vertices. See
## ../rule/DFU_LICENSE.txt (Daggerfall Workshop, MIT).
const SIDE := 32
const STRIDE := SIDE+3
const MAX_HEIGHT := 1539.0

static func perlin() -> FastNoiseLite:
	var field := FastNoiseLite.new()
	field.noise_type = FastNoiseLite.TYPE_PERLIN
	field.fractal_type = FastNoiseLite.FRACTAL_NONE
	field.frequency = 1.0
	field.seed = 0
	return field

static func cubic(a: float, b: float, c: float, d: float, t: float) -> float:
	var p := (d-c)-(a-b)
	return ((p*t+(a-b-p))*t+(c-a))*t+b

## One separable pass per source. Keep the project's pixel-centred
## registration for dry hosts and water. The NW vertex lies at 1.5
## on the 5x5 coarse grid and 2.5 on the 9x9 local grid.
## Work in integer 32nds, even at -1 and 33, so both halos agree exactly.
static func _resample(samples: PackedByteArray, width: int, scale: int, start: int) -> PackedFloat64Array:
	var horizontal := PackedFloat64Array()
	horizontal.resize(width*STRIDE)
	var result := PackedFloat64Array()
	result.resize(STRIDE*STRIDE)
	for i in STRIDE:
		var q := (i-1)*scale+16
		var index := start+(q>>5)
		var t := (q&31)/32.0
		for row in width:
			var j := row*width+index
			horizontal[row*STRIDE+i] = cubic(samples[j-1],samples[j],samples[j+1],samples[j+2],t)
	for i in STRIDE:
		var q := (i-1)*scale+16
		var row := (start+(q>>5))*STRIDE
		var t := (q&31)/32.0
		for x in STRIDE:
			var j := row+x
			result[i*STRIDE+x] = cubic(horizontal[j-STRIDE],horizontal[j],horizontal[j+STRIDE],horizontal[j+2*STRIDE],t)
	return result

static func sample(pixel: Vector2i, sources: Dictionary, profile: Dictionary) -> PackedFloat64Array:
	var heights := _resample(sources.coarse,5,1,1)
	var local := _resample(sources.inner,9,3,2)
	var field := perlin()
	var sea: float = profile.sea_m
	var base_scale: float = profile.coarse_m
	var local_scale: float = profile.local_m
	var a: PackedByteArray = sources.coarse
	var beach: float = profile.beach_m
	for row in STRIDE:
		var north := (501-pixel.y)*128-(row-1)*4
		var v := 1.5+(row-1)/32.0
		var z := floori(v)
		for col in STRIDE:
			var east := pixel.x*128+(col-1)*4
			var i := row*STRIDE+col
			var bed := heights[i]*base_scale+local[i]*local_scale
			# Retain the signed coastline of the original coarse surface.
			# Fade local relief and detail to that contour near the water.
			var u := 1.5+(col-1)/32.0
			var x := floori(u)
			var k := z*5+x
			var broad := lerpf(lerpf(a[k],a[k+1],u-x),lerpf(a[k+5],a[k+6],u-x),v-z)*(base_scale+local_scale)
			var falloff := smoothstep(0.0,beach,absf(broad-sea))
			if broad>sea:
				var low := 0.25*(1.0+field.get_noise_2d(east*0.3,north*0.3))
				var high := 0.25*(1.0+field.get_noise_2d(east*0.9,north*0.9))
				bed += 10.0*low*high
			bed = lerpf(broad,bed,falloff)
			heights[i] = clampf(bed,sea+0.001,MAX_HEIGHT) if broad>sea else clampf(bed,0.0,sea)
	return heights
