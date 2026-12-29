extends RefCounted
## WORLD stock decoration on the 6.4 m lattice. No collision or season state.
## Lookup and density rules adapted from DFU 1.1.1 TerrainTexturing and
## TerrainNature (Daggerfall Workshop, MIT, see ../rule/DFU_LICENSE.txt).
const SIDE := 128
const WIDTH := SIDE+1
const METRES := 6.4
const CUSTOM := 255
const RECORDS := [0,1,2,3,5,6,7,10,11,12,15,16,17,48,51,53]
# DFU SW, SE, NW, NE parity bits plus the integral mean in the high nibble.
# Output is the classic record in bits 0–5, rotate and flip in bits 6–7.
const MARCH := [
	0,69,133,70,5,6,48,71,197,112,134,135,198,7,199,1,
	2,204,12,203,140,139,115,202,76,51,11,10,75,138,74,1,
	2,79,143,80,15,16,53,81,207,117,144,145,208,17,209,3,
	3,209,17,208,145,144,117,207,81,53,16,15,80,143,79,3]
const CHANCE := [0.0,0.20,0.90,0.05]
var classic_ground: bool
var tiles := PackedByteArray()
var _codes := PackedByteArray()
var groups: Array[PackedVector4Array] = [] # Record-1 -> east, bed, south, sink (m).
var count := 0
# Sparse queries on the support lattice need only the record byte.
var aligned := PackedByteArray()
var _scale: float
var _beach: float
var _seed: int
var _use_plants: bool
var _reserve_south: bool
var _noise: FastNoiseLite
var _north := PackedByteArray()
var _south := PackedByteArray()
var _elevation := PackedFloat64Array()
var _slope := PackedFloat32Array()

func _init(data: Dictionary, coarse: int, climate: String) -> void:
	classic_ground = data.classic_ground
	_scale = clampf(coarse/128.0,0.4,1.0)
	if climate in ["packs/classic#climate-224","packs/classic#climate-225","packs/classic#climate-229"]:
		_scale *= 0.25
	_beach = data.profile.sea_m+data.profile.beach_m
	_seed = data.profile.seed
	_use_plants = data.classic_plants
	_reserve_south = data.reserve_south
	if _use_plants:
		groups.resize(31)
		aligned.resize(32*32)
	for code: int in MARCH:
		_codes.append(RECORDS.find(code&63)+((code>>6)<<4))
	tiles.resize(SIDE*SIDE)
	_north.resize(WIDTH)
	_south.resize(WIDTH)
	_elevation.resize(WIDTH)
	_slope.resize(WIDTH)
	_noise = preload("res://scripts/world/terrain_heights.gd").perlin()

## Generate the four fine rows belonging to each coarse row. Keep the
## previous edge across dispatches. Godot Z goes south, DFU Y goes north.
func rows(cell: RefCounted, first: int, end: int) -> void:
	var heights: PackedFloat64Array = cell._heights
	var blocked: PackedByteArray = cell._excluded
	var custom: PackedByteArray = cell._painted
	var sea: float = cell._sea_m
	var origin: Vector2i = cell._pixel*SIDE
	var stride: int = cell.STRIDE
	var x0 := origin.x
	var z0 := origin.y
	for z in range(0 if first==0 else first*4+1,end*4+1):
		var wz := z0+z
		var latitude := 64000+SIDE-wz
		var row := (mini(z>>2,31)+1)*stride+1
		var v := (z-mini(z>>2,31)*4)*0.25
		for x in WIDTH:
			var wx := x0+x
			var i := row+mini(x>>2,31)
			var u := (x-mini(x>>2,31)*4)*0.25
			# Same NW-SE diagonal and elevations as the installed triangles.
			var a := heights[i]
			var d := heights[i+stride+1]
			var dx := heights[i+1]-a if u>=v else d-heights[i+stride]
			var dz := d-heights[i+1] if u>=v else heights[i+stride]-a
			var h := a+dx*u+dz*v
			_elevation[x] = h
			_slope[x] = dx*dx+dz*dz
			if h <= sea:
				_south[x] = 0
			elif h <= _beach+1.5 and h <= _beach+3.0*cell.noise(wx,wz,417028)-1.5:
				_south[x] = 1
			else:
				# Same three octave weights on signed Perlin mapped to [0,1].
				# DFU adds 417028 to both coordinates after scaling.
				var weight := 0.702 + 0.45*_noise.get_noise_2d(417028+wx*0.05,417028+latitude*0.05) \
					+ 0.18*_noise.get_noise_2d(417028+wx*0.1,417028+latitude*0.1) \
					+ 0.072*_noise.get_noise_2d(417028+wx*0.2,417028+latitude*0.2)
				_south[x] = 1 if weight<0.5 else (3 if weight>0.95 else 2)
		if z>0:
			var base := (z-1)*SIDE
			var coarse_row := (((z-1)>>2)+1)*stride+1
			for x in SIDE:
				var sw := _south[x]
				var se := _south[x+1]
				var nw := _north[x]
				var ne := _north[x+1]
				var mask := (sw&1) | ((se&1)<<1) | ((nw&1)<<2) | ((ne&1)<<3)
				var code := _codes[mask | (((sw+se+nw+ne)>>2)<<4)]
				# The classic lookup assumes adjacent bands. A steep bank
				# can skip a band on this bed. Preserve its authored weights.
				if maxi(maxi(sw,se),maxi(nw,ne))-mini(mini(sw,se),mini(nw,ne))>1:
					tiles[base+x] = CUSTOM
					continue
				var i := coarse_row+(x>>2)
				if not custom.is_empty() and (custom[i]|custom[i+1]|custom[i+stride]|custom[i+stride+1]):
					tiles[base+x] = CUSTOM
				else: tiles[base+x] = code
				if not _use_plants or code<1 or code>3 or _elevation[x]<_beach: continue
				# Anchor at the SW corner as in DFU. Adjacent cells never
				# own the same point, even where a v1 pool starts.
				if z==SIDE and _reserve_south and (x&3)==0: continue
				if blocked[i]|blocked[i+1]|blocked[i+stride]|blocked[i+stride+1]: continue
				if not custom.is_empty():
					var near := i+(1 if (x&3)>=2 else 0)+(stride if ((z-1)&3)>=1 else 0)
					var wet: Dictionary = cell._water[near]
					if not wet.is_empty() and wet.level_m>=_elevation[x]: continue
				if cell.noise(x0+x,wz,_seed)>=CHANCE[code]*_scale: continue
				var degrees := rad_to_deg(atan(sqrt(_slope[x])/cell.STEP))
				if degrees>50.0: continue
				var record := floori(cell.noise(x0+x,wz,_seed ^ 0x1623)*31)
				groups[record].append(Vector4(x*METRES,_elevation[x],z*METRES,degrees/70.0))
				if ((x|z)&3)==0: aligned[((z>>2)-1)*32+(x>>2)] = record+1
				count += 1
		var previous := _north
		_north = _south
		_south = previous
	if end==cell.SIDE:
		_noise = null
		_codes.clear()
		_north.clear()
		_south.clear()
		_elevation.clear()
		_slope.clear()

func record_at(x: int, z: int) -> int:
	if aligned.is_empty() or x<0 or x>=32 or z<=0 or z>32: return 0
	return aligned[(z-1)*32+x]
