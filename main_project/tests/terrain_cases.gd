extends RefCounted
## DEV-014. Production startup and locked reads, without a character course.
const Cell = preload("res://scripts/world/terrain_cell.gd")
const Geo = Cell.Geo
const Inputs = Cell.Inputs
const Mods = preload("res://tests/ph_crossing_mods.gd")
const PH := [109,158]
const STOCK := "packs/stock"
const MARSH := "packs/marsh"

static func edit(id: String, pixel: Array, rect: Array, channels: Dictionary, priority := 1, margin := 0.0, site := "") -> Dictionary:
	return {"id":id,"value":{"schema":"terrain-v1","kind":"edit","priority":priority,"pixel":pixel,"rect_m":rect,
		"channels":channels,"blend_m":margin,"site":site,"provenance":"DEV-014 terrain fixtures"}}

static func plant(id: String, habitat: String, surfaces: Array, seasons: Array) -> Dictionary:
	return {"id":id,"value":{"schema":"terrain-v1","kind":"plant","behavior":"decorative","habitat":habitat,"surfaces":surfaces,
		"seasons":seasons,"weight":100,"density":1,"climates":[],"height_m":[-10,1000],"max_slope_deg":90,
		"variants":3,"provenance":"DEV-014 wetland pool"}}

static func package(mods: RefCounted, id: String, files: Dictionary, dependencies := []) -> bool:
	var root: String = mods.root.path_join("Mods/"+id)
	var manifest := {"manifest_version":1,"id":id,"version":"1.0.0","name":id,"capabilities":["data.terrain-v1","data.geography-inputs-v1"],"content":files.keys(),"dependencies":dependencies}
	for name: String in files:
		if not Mods._put(root.path_join(name),files[name]): return false
	return Mods._put(root.path_join("mod.json"),manifest) and Mods._enable(mods,id)

static func _extension() -> Dictionary:
	var values := {"bounds":[1000,0,1001,500],"unit":"classic-height-u8","layout":"row-major-north-down-v1","heights":[],"climates":[],"detail":[]}
	for i in 500:
		values.heights.append(27)
		values.climates.append(Geo.ref("climate-232"))
		values.detail.append(range(1,26))
	return Geo.value("samples",values)

static func _landscape(mods: RefCounted) -> bool:
	var extent := {"frame":Geo.Formats.FRAME,"unit":"map-pixel","bounds":[0,0,1001,500],"tiles":[Geo.ref("classic-samples"),MARSH+"#extension"]}
	var sites := [{"id":"extension","value":_extension()}]
	for id: String in ["north","south"]:
		sites.append({"id":id,"value":Geo.value("location",{"name":"Landing","region":Geo.ref("region-17"),"position":PH,"type":0,"dungeon":2,
			"initial_discovery":{"value":false,"policy":"authored-v1","classic_behavior_verified":false}})})
	var wet := {"reference":"inlet","level_m":55,"mode":"depth-enabled"}
	var rows := [
		edit("inlet",[108,158],[750,80,819.2,410],{"height_m":5,"water":wet}),
		edit("bank",PH,[0,80,60,225],{"height_m":210,"surface":STOCK+"#grass"}),
		edit("headland",PH,[0,225,60,410],{"height_m":210,"surface":STOCK+"#stone"}),
		edit("hill",[108,158],[725,520,793.6,630],{"height_m":520},1,51.2),
		edit("north",PH,[96,80,195,200],{"height_m":220,"exclude":true,"surface":STOCK+"#stone"},1,25.6,MARSH+"#north"),
		edit("south",PH,[96,230,195,345],{"height_m":260,"exclude":true,"appearance":STOCK+"#beach"},2,25.6,MARSH+"#south"),
		edit("road",PH,[140,125,330,275],{"height_m":242,"exclude":true},3),
		plant("reed","shore",[STOCK+"#grass"],["winter"]),
		plant("lily","aquatic",[],["winter"])]
	return package(mods,"marsh",{
		"extent.json":Mods.envelope(Geo.DOMAIN,Geo.BASE_PATH,"patch",[{"id":"extent","value":{"data":extent}}]),
		"sites.json":Mods.envelope(Geo.DOMAIN,MARSH,"add",sites),
		"landscape.json":Mods.envelope(Inputs.DOMAIN,MARSH,"add",rows)})

func install(h) -> bool:
	h.check("independent geography pins",true,FileAccess.file_exists("res://tests/geography_source_observation.json"))
	if h.stage == "terrain-cells": h.check("wetland and complete extension",true,_landscape(h.host.controller.mods))
	if h.stage == "terrain-review": h.check("review packages installed",true,garden(h.host.controller.mods,true))
	if h.stage == "terrain-growth":
		var frost := plant("frost","land",[STOCK+"#grass"],["winter"])
		frost.value.climates = [Geo.ref("climate-231")]
		var add := Mods.envelope(Inputs.DOMAIN,GARDEN,"add",[frost])
		h.check("one added seasonal rule",true,package(h.host.controller.mods,"garden",{"plant.json":add}))
	return h.result().ok

func recover(h) -> bool:
	var controller: RefCounted = h.host.controller
	var registry: RefCounted = controller.providers.definitions
	var expected := {"wrong.json":"surfaces","z-overlap.json":"rect_m","harvest.json":"harvest","gap.json":"gap"}
	h.observations.rejections = []
	for k in expected.size():
		var failed: Dictionary = controller.prepared_content
		h.check("no partial publication "+str(k),true,not failed.ok and registry.content_ticket() == -1 and not registry.check_commit(failed.ticket,controller.mods).ok and not registry.point_query(Inputs.DOMAIN,{"pixel":PH}).ok)
		if not h.result().ok or failed.issues.is_empty(): return false
		var issue: Dictionary = failed.issues[0]
		h.observations.rejections.append(issue)
		var file: String = issue.get("provider",{}).get("file","")
		h.check("field winner owns failure "+str(k),true,issue.omittable and issue.provider.provider == "garden" and expected.get(file) == issue.record)
		if not h.result().ok: return false
		expected.erase(file)
		h.check("omit only failed contribution "+file,true,registry.omit(issue.token,failed.ticket,controller.mods).ok)
		controller.check_content()
		h.check("spent ticket cannot publish or omit "+str(k),true,not registry.omit(issue.token,failed.ticket,controller.mods).ok and not registry.check_commit(failed.ticket,controller.mods).ok)
	h.check("all rejected, corrected retry",true,expected.is_empty() and controller.prepared_content.ok)
	return h.result().ok

func published(h) -> void:
	var providers: RefCounted = h.host.controller.providers
	var registry: RefCounted = providers.definitions
	var ticket: int = registry.content_ticket()
	h.observations.terrain_validation = registry.timings.validators.get(Inputs.DOMAIN)
	h.check("locked content",true,ticket >= 0 and registry.preparation_gate().kind == "locked")
	if not h.result().ok: return
	var pins: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/geography_source_observation.json"))
	for pin: Dictionary in pins.pins:
		var p := [int(pin.pixel[0]),int(pin.pixel[1])]
		var raw: Dictionary = providers.geography.sample(registry,p[0],p[1])
		var input: Dictionary = registry.point_query(Geo.DOMAIN,{"op":"terrain","pixel":p})
		h.check("source and neighborhood "+str(p),true,raw.ok and input.ok and input.unit == "classic-height-u8")
		if not h.result().ok: return
		var tap: Dictionary = input.taps[4]
		var inner: Array = pin.inner_reversed
		h.check("coarse, raw and reversed classic "+str(p),true,raw.value == pin.coarse and tap.coarse == pin.coarse and Geo.Common.equal_input(raw.detail,pin.detail) and Geo.Common.equal_input(Geo.detail_neighborhood(raw.detail).samples,inner))
		h.check("north-down terrain and shifted climate "+str(p),true,Geo.Common.equal_input(tap.inner,inner.slice(6)+inner.slice(3,6)+inner.slice(0,3)) and raw.climate_source_pixel == [p[0]+1,p[1]] and tap.climate == Geo.ref("climate-"+str(int(pin.climate_aligned))))
		if not h.result().ok: return
	var first := Cell.new()
	var start := Time.get_ticks_usec()
	var built := first.generate(registry,PH,"winter",ticket)
	h.observations.first_usec = Time.get_ticks_usec()-start
	h.check("entrance production build",true,built.ok)
	if not built.ok:
		h.observations.failure = built
		return
	var sample := first.vertex(21,16)
	h.observations.cell = first.summary()
	h.observations.entrance = sample
	h.observations.unedited_m = first.vertex(10,12).height_m
	h.check("PH source or authored elevation",true,sample.height_m == (318.0 if h.stage == "terrain-review" else 312.0) and sample.excluded and sample.water.is_empty() and sample.placement.is_empty())
	h.check("stock support classification stays provisional",true,not first.summary().installed and first.summary().spacing_m == 25.6 and sample.surface == "packs/stock#grass")
	h.check("reject stale request",false,Cell.new().generate(registry,PH,"winter",ticket-1).ok)
	h.check("reject outside and fractional destination",true,not Cell.new().generate(registry,[-2,0],"summer",ticket).ok and not Cell.new().generate(registry,[0.5,1],"summer",ticket).ok)
	if not h.result().ok: return
	if h.stage == "terrain-cells": _cells(h,registry,ticket)
	if h.stage == "terrain-review": _winners(h,registry)
	if h.stage in ["terrain-smoke","terrain-growth"]:
		var ocean := _build(h,registry,[0,0],ticket)
		if ocean == null: return
		h.check("unrelated climate has no season work or land plants",true,not ocean.summary().seasonal and ocean.summary().placements == 0)
		var pool: Dictionary = registry.point_query(Inputs.DOMAIN,{"pixel":[0,0],"climate":ocean.summary().climate})
		h.check("point query drops ineligible climate records",true,pool.ok and pool.plants.size() == 1 and pool.plants[0].id == STOCK+"#scrub")
		var start_read := Time.get_ticks_usec()
		for i in 256: first.vertex(21,16)
		h.observations.read_256_usec = Time.get_ticks_usec()-start_read
		h.observations.buffers_bytes = var_to_bytes([first._heights,first._visual,first._surface,first._water,first._excluded,first._nature]).size()
		var repeat := []
		for i in 4:
			var begin := Time.get_ticks_usec()
			var copy := _build(h,registry,PH,ticket)
			repeat.append(Time.get_ticks_usec()-begin)
			if copy == null: return
			h.check("same repeated build "+str(i),true,_same(first,copy))
		h.observations.repeat_usec = repeat
		var summer := _build(h,registry,PH,ticket,"summer")
		if summer == null: return
		h.check("season policy and stable samples",true,first._heights == summer._heights and first._surface == summer._surface and first._water == summer._water and (first._nature == summer._nature) == (h.stage == "terrain-smoke"))
		if h.stage == "terrain-growth": h.check("seasonal addition changes population",true,first._nature.size() > summer._nature.size())

static func _build(h, registry: RefCounted, p: Array, ticket: int, season := "winter") -> RefCounted:
	var cell := Cell.new()
	var built := cell.generate(registry,p,season,ticket)
	h.check("build "+str(p)+" "+season,true,built.ok)
	if not built.ok:
		h.observations.failure = built
		return null
	return cell

static func _edge(a: RefCounted, b: RefCounted, horizontal: bool) -> bool:
	for i in Cell.SIDE+1:
		var left: Dictionary = a.vertex(Cell.SIDE,i) if horizontal else a.vertex(i,Cell.SIDE)
		var right: Dictionary = b.vertex(0,i) if horizontal else b.vertex(i,0)
		if not left.placement.is_empty(): return false
		for key: String in ["placement","revision"]:
			left.erase(key)
			right.erase(key)
		if left != right: return false
	return true

## Fixture-only witnesses. The actual assignment and samples come from WORLD.
static func live(h) -> Dictionary:
	var world: RefCounted = h.core.world
	var areas: RefCounted = world.residency
	var frame: int = world.spatial.generation()
	var scope: String = world._scope
	var info: Dictionary = areas.terrain(scope,frame)
	if not info.ok: return info
	var vertex: Dictionary = areas.terrain(scope,frame,Vector2i(21,16))
	var paving: Dictionary = areas.terrain(scope,frame,Vector2i(19,16))
	var path: Dictionary = areas.terrain(scope,frame,Vector2i(26,16))
	var neighbor: Dictionary = areas.terrain(scope,frame,Vector2i(13,16))
	h.observations.unedited_m = areas.terrain(scope,frame,Vector2i(10,12)).height_m
	var actual: Dictionary = world.geography(scope)
	var door: Dictionary = info.fit.entrances[h.doorway]
	var count := 0
	var one := {}
	for placed: Dictionary in areas._terrain._nature.values():
		if placed.plant == GARDEN+"#frost":
			count += 1
			if one.is_empty(): one = placed.duplicate(true)
	var color := "amber" if h.stage == "area-recolor" else "winter"
	h.check("WORLD used effective approach and floor",true,info.fit.floor_m == 318 and info.fit.landing.height_m == 318 and door.height_m == 318 and vertex.height_m == 318 and not actual.terrain.available)
	h.check("both towns and standalone area accompany the named door",true,info.effects.has("packs/hamlets#west") and info.effects.has("packs/hamlets#east") and info.effects.has("packs/hamlets#rock") and door.excluded and vertex.placement.is_empty())
	h.check("loose material, package rotation, preserved gameplay surface",true,door.material == color and door.turns == 1 and door.surface == STOCK+"#grass" and door.water.is_empty())
	h.check("independent paving and path",true,paving.surface == STOCK+"#stone" and path.excluded and path.placement.is_empty())
	h.check("changed geographic climate reaches winter rule",true,info.season == "winter" and info.climate == Geo.ref("climate-232") and actual.region == Geo.ref("region-17") and count > 0)
	var random: Dictionary = h.core.randomness.snapshot()
	var rebuilt := Cell.new()
	var ok := rebuilt.generate(h.host.controller.providers.definitions,PH,"winter",areas._content)
	h.check("actual seasonal placements regenerate with no gameplay draws",true,ok.ok and _same(areas._terrain,rebuilt) and h.core.randomness.snapshot() == random)
	var witness := {"revision":info.revision,"height":door.height_m,"surface":door.surface,"material":door.material,"neighbor":neighbor.height_m,
		"appearance":vertex.appearance,"water":vertex.water,"placements":info.placements,"frost":count,"one":one,
		"heights":Cell.Hash.digest_plain(Array(rebuilt._heights)),"plants":Cell.Hash.digest_plain(rebuilt._nature.values())}
	h.observations.witness = witness.duplicate(true)
	return witness

static func _cells(h, registry: RefCounted, ticket: int) -> void:
	for p: Array in [[0,0],[999,499],[269,407],[1000,0]]:
		var cell := _build(h,registry,p,ticket,"summer")
		if cell == null: return
		var centre: Dictionary = cell.vertex(16,16)
		h.observations[str(p)] = centre
		match p:
			[0,0]:
				h.check("outer edge clamps only neighbor taps",true,cell.summary().source_reads == 4 and cell.summary().placements == 0 and centre.water.mode == "surface-only" and absf(centre.height_m-12) <= 0.65)
				h.check("winter aquatic cover uses ocean level",true,cell.refresh_season(registry,ticket,"winter") and cell.vertex(16,16).placement.get("elevation_m") == 27.2)
			[999,499]: h.check("inland 82 coarse, 95 inner",true,absf(centre.height_m-1036) <= 0.65 and centre.surface == STOCK+"#stone" and centre.water.is_empty())
			[269,407]: h.check("coastal 2 coarse and inner with no stock diving",true,absf(centre.height_m-24) <= 0.65 and centre.water.mode == "surface-only")
			[1000,0]:
				var grid: Dictionary = registry.point_query(Geo.DOMAIN,{"op":"terrain","pixel":p})
				h.check("extension climate and north-down inner rows",true,grid.ok and grid.taps[4].inner.map(func(n): return int(n)) == [7,8,9,12,13,14,17,18,19] and cell.summary().climate == Geo.ref("climate-232") and absf(centre.height_m-268) <= 0.65)
				h.check("extension grants no politics",false,registry.point_query(Geo.DOMAIN,{"op":"political","pixel":p}).ok)
		if not h.result().ok: return
	var coords := [[108,157],[109,157],[108,158],PH]
	var cells := []
	var timing := []
	for p: Array in coords:
		var start := Time.get_ticks_usec()
		var cell := _build(h,registry,p,ticket)
		timing.append(Time.get_ticks_usec()-start)
		if cell == null: return
		cells.append(cell)
	h.observations.group_usec = timing
	var repeats := []
	for i in range(3,-1,-1):
		var start := Time.get_ticks_usec()
		var again := _build(h,registry,coords[i],ticket)
		repeats.append(Time.get_ticks_usec()-start)
		if again == null: return
		h.check("reverse order exact cell "+str(i),true,_same(cells[i],again))
		if not h.result().ok: return
	h.observations.reverse_usec = repeats
	h.check("all four 33-point borders and central corner",true,_edge(cells[0],cells[1],true) and _edge(cells[2],cells[3],true) and _edge(cells[0],cells[2],false) and _edge(cells[1],cells[3],false))
	var placed := {}
	var wet_ok := true
	var total := 0
	for cell: RefCounted in cells:
		total += int(cell.summary().placements)
		for i: int in cell._nature:
			var item: Dictionary = cell._nature[i]
			placed[item.id] = true
			if cell._water[i].is_empty():
				if item.anchor != "terrain" or item.elevation_m != cell._heights[i]: wet_ok = false
			elif item.plant != MARSH+"#lily" or item.anchor != cell._water[i].reference or item.elevation_m != cell._water[i].level_m: wet_ok = false
			if cell._excluded[i]: wet_ok = false
	h.observations.unique_plants = placed.size()
	h.check("unique, anchored and excluded across four cells",true,placed.size() == total and total > 0 and wet_ok)
	var east: RefCounted = cells[3]
	var west: RefCounted = cells[2]
	var inlet: Dictionary = west.vertex(31,5)
	var bank: Dictionary = east.vertex(0,5)
	var headland: Dictionary = east.vertex(0,11)
	h.check("direct grass and stone transitions",true,bank.transitions[3].get("rule") == "grass-bank" and headland.transitions[3].get("rule") == "rock-bank" and inlet.transitions[1].get("rule") == "grass-bank")
	h.check("shore and deep-water anchors",true,bank.placement.get("plant") == MARSH+"#reed" and inlet.placement.get("plant") == MARSH+"#lily" and inlet.water.get("mode") == "depth-enabled" and inlet.water.level_m == 55)
	h.check("height blend reaches across boundary",true,east.vertex(0,22).height_m > 400 and west.vertex(30,22).height_m == 520 and east.vertex(2,22).height_m < 400)
	var town: Dictionary = east.vertex(4,10)
	h.check("two independent sites, visual-only sand and priority road",true,east.vertex(4,4).height_m == 220 and east.vertex(4,4).surface == STOCK+"#stone" and town.height_m == 260 and town.surface == STOCK+"#grass" and town.appearance == STOCK+"#beach" and east.vertex(6,6).height_m == 242 and east.vertex(12,6).excluded)
	var shifted := _build(h,registry,PH,ticket,"summer")
	if shifted == null: return
	h.check("season changes eligible plants alone",true,east.refresh_season(registry,ticket,"summer") and _same(east,shifted) and east.vertex(0,5).placement.get("plant") != MARSH+"#reed" and east.vertex(0,5).surface == bank.surface)
	h.check("season restores stable identity",true,east.refresh_season(registry,ticket,"winter") and east.vertex(0,5) == bank)
	h.check("stale seasonal request refused",false,east.refresh_season(registry,ticket-1,"fall"))
	h.observations.shore = [inlet,bank,headland]
	var orphan: WeakRef = weakref(cells[0])
	cells.clear()
	h.check("released unowned cell",true,orphan.get_ref() == null)

static func _same(a: RefCounted, b: RefCounted) -> bool:
	return a.summary() == b.summary() and a._heights == b._heights and a._water == b._water and a._surface == b._surface and a._visual == b._visual and a._excluded == b._excluded and a._nature == b._nature

static func _winners(h, registry: RefCounted) -> void:
	var row: Dictionary = registry.query(Inputs.DOMAIN,GARDEN,"frost").record
	var art: Dictionary = registry.query(Inputs.DOMAIN,STOCK,"meadow").record
	h.check("broken reference removed, later field survives",true,row.value.surfaces == [STOCK+"#grass"] and row.identity.package == "garden" and row.fields.surfaces.provider == "garden" and row.fields.variants.provider == "grower" and row.value.variants == 5)
	h.check("loose winner and retained B field",true,art.fields.material.provider == "@loose" and art.fields.turns.provider == "grower" and art.value.material == "winter" and art.value.turns == 1)
	var mods: RefCounted = h.host.controller.mods
	var changed := Mods.envelope(Inputs.DOMAIN,STOCK,"patch",[{"id":"meadow","value":{"material":"restart"}}])
	h.check("external replacement after lock",true,Mods._put(mods.root.path_join("Overrides/hue.json"),changed))
	h.check("restart required",true,not registry.prepare(mods,false).ok and registry.query(Inputs.DOMAIN,STOCK,"meadow").record.value.material == "winter")
	var context := Geo.value("context",{"frame":Geo.Formats.FRAME,"unit":"map-pixel","bounds":[999,0,1001,500],"tiles":[MARSH+"#extension"]})
	var subset := {Geo.DOMAIN+":packs/classic":{"records":{"extent":{"value":context},"climate-232":{"value":Geo.value("climate",{})}}},
		Geo.DOMAIN+":"+MARSH:{"records":{"extension":{"value":_extension()}}}}
	h.check("missing interior coverage is not edge clamping",true,Geo.indexes(subset).issues.any(func(issue): return issue.reason.contains("Missing interior")))
	var malformed := edit("unsafe",PH,[10,10,20,20],{"height_m":INF})
	h.check("nonfinite height rejected",true,not Inputs.Schema.validate(malformed.value).is_empty())
	malformed.value.channels = {"water":{"reference":"inlet","level_m":20,"mode":"tile"}}
	h.check("no invented depth from tiles",true,not Inputs.Schema.validate(malformed.value).is_empty())

const GARDEN := "packs/garden"

## Installed A and B, followed by captured loose content. A broken reference
## and an unrelated field on the same row exercise actual recovery attribution.
static func garden(mods: RefCounted, invalid: bool, reverse := false, recolor := false, remap := false, obstruct := false) -> bool:
	var frost := plant("frost","land",[STOCK+"#grass"],["winter"])
	frost.value.climates = [Geo.ref("climate-232" if remap else "climate-231")]
	var rows := [
		frost,
		edit("floor",PH,[410 if obstruct else 450,310,615,520],{"height_m":318},1,25.6 if obstruct else 12.8,Geo.ref("place-04310")),
		edit("paving",PH,[475,390,507,421],{"surface":STOCK+"#stone"}),
		edit("path",PH,[590,400,690,425],{"exclude":true}),
		edit("rise",PH,[700,120,810,250],{"height_m":265})]
	if reverse: rows.reverse()
	var files := {
		"plant.json":Mods.envelope(Inputs.DOMAIN,GARDEN,"add",rows),
		"hue.json":Mods.envelope(Inputs.DOMAIN,STOCK,"patch",[{"id":"meadow","value":{"material":"spring"}}])}
	if remap:
		var data := {"bounds":[0,0,1000,500],"profile":"classic-geography-profile-v1","climates":{},"politic":"source-code-only; 64=no-region; 128+region ordinal"}
		for code in range(223,233): data.climates[str(code)] = Geo.ref("climate-"+str(232 if code == 231 else code))
		files["climate.json"] = Mods.envelope(Geo.DOMAIN,Geo.BASE_PATH,"patch",[{"id":"classic-samples","value":{"data":data}}])
	if invalid:
		var unsupported := plant("harvest","land",[],[])
		unsupported.value.behavior = "harvest"
		files["harvest.json"] = Mods.envelope(Inputs.DOMAIN,GARDEN,"add",[unsupported])
		var gap := _extension()
		gap.data.detail.remove_at(123)
		files["gap.json"] = Mods.envelope(Geo.DOMAIN,GARDEN,"add",[{"id":"gap","value":gap}])
		files["z-overlap.json"] = Mods.envelope(Inputs.DOMAIN,GARDEN,"patch",[{"id":"floor","value":{"rect_m":[410,200,710,520]}}])
		files["wrong.json"] = Mods.envelope(Inputs.DOMAIN,GARDEN,"patch",[{"id":"frost","value":{"surfaces":[STOCK+"#meadow"]}}])
	if not package(mods,"garden",files): return false
	var patch := Mods.envelope(Inputs.DOMAIN,GARDEN,"patch",[{"id":"frost","value":{"variants":5}},{"id":"floor","value":{"provenance":"Reviewed fit"}}])
	var second := {"variants.json":patch,"hue.json":Mods.envelope(Inputs.DOMAIN,STOCK,"patch",[{"id":"meadow","value":{"material":"autumn","turns":1}}])}
	if not package(mods,"grower",second,[{"id":"garden","version":"1.0.0"}]): return false
	var loose := Mods.envelope(Inputs.DOMAIN,STOCK,"patch",[{"id":"meadow","value":{"material":"amber" if recolor else "winter"}}])
	if not Mods._put(mods.root.path_join("Overrides/hue.json"),loose): return false
	mods.rescan()
	return true
