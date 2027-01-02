extends RefCounted
## DFU 1.1.1 DaggerfallTravelMapWindow offsets and palette selectors.
## Daggerfall Workshop, MIT. See content/geography/DFU_LICENSE.txt.
const TILES := {
	0:[Vector2(212,340),Vector2(322,340)],
	1:[Vector2(583,279),Vector2(680,279),Vector2(583,340),Vector2(680,340)],
	5:[Vector2(381,4)],
	9:[Vector2(525,114)],
	11:[Vector2(437,340)],
	16:[Vector2(578,0),Vector2(680,0),Vector2(578,52),Vector2(680,52)],
	17:[Vector2(39,106)],
	18:[Vector2(20,29)],
	19:[Vector2(80,123)],
	20:[Vector2(217,293)],
	21:[Vector2(263,79)],
	22:[Vector2(548,219)],
	23:[Vector2(680,146)],
	26:[Vector2(680,80)],
	32:[Vector2(41,0)],
	33:[Vector2(660,101)],
	34:[Vector2(578,40)],
	35:[Vector2(525,3)],
	36:[Vector2(440,40)],
	37:[Vector2(448,0)],
	38:[Vector2(366,0)],
	39:[Vector2(300,8)],
	40:[Vector2(202,0)],
	41:[Vector2(223,6)],
	42:[Vector2(148,76)],
	43:[Vector2(15,340)],
	44:[Vector2(61,340)],
	45:[Vector2(86,338)],
	46:[Vector2(132,340)],
	47:[Vector2(344,309)],
	48:[Vector2(381,251)],
	49:[Vector2(553,255)],
	50:[Vector2(661,217)],
	51:[Vector2(672,275)],
	52:[Vector2(680,256)],
	53:[Vector2(680,340)],
	54:[Vector2(491,340)],
	55:[Vector2(293,340)],
	56:[Vector2(263,340)],
	57:[Vector2(680,157)],
	58:[Vector2(17,53)],
	59:[Vector2(0,0)],
	60:[Vector2(107,11)],
	61:[Vector2(255,275)]}
const ART := {"legend":"TOWN00I0.IMG","overview":"TRAV0I00.IMG","border":"MBRD00I0.IMG",
	"enabled":"TRAV01I0.IMG","disabled":"TRAV01I1.IMG","find":"TRAV0I03.IMG",
	"down":"TRAVAI05.IMG","up":"TRAVBI05.IMG","right":"TRAVCI05.IMG","left":"TRAVDI05.IMG"}
# map_planes returns the location types in order, followed by the identification ink.
const PIN_COLORS := 14
const PALETTE := [33,35,37,53,237,96,39,240,51,101,243,55,246,0,244]
const SIZE := Vector2(320,160)

static func files() -> Dictionary:
	var result := ART.duplicate()
	result.travel = "TRAV0I04.IMG"
	for region: int in TILES:
		for i in TILES[region].size():
			var code := "0" if TILES[region].size()==1 else "ABCD"[i]
			result[target(region,i)] = "FMAP%sI%02d.IMG"%[code,region]
	return result

static func target(region: int, page: int) -> String:
	return "region-%02d-%d"%[region,page]

static func project(region: int, page: int, pixel: Vector2) -> Vector2:
	if not TILES.has(region) or page<0 or page>=TILES[region].size(): return Vector2.INF
	var origin: Vector2 = TILES[region][page]
	if region==19: return (pixel-origin)*4.0-Vector2(0,477)
	if region==61: return (pixel-Vector2(440,340))*4.0+Vector2(440,340)-origin
	return pixel-origin

static func inverse(region: int, page: int, point: Vector2) -> Vector2i:
	var scale := 4.0 if region in [19,61] else 1.0
	return Vector2i(((point-project(region,page,Vector2.ZERO))/scale).floor())

static func page_for(region: int, pixel: Vector2) -> int:
	for i in TILES.get(region,[]).size():
		if Rect2(Vector2.ZERO,SIZE).has_point(project(region,i,pixel)): return i
	return 0
