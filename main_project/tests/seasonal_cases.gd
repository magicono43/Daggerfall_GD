extends RefCounted
## DEV-014. Stock selector and representative classic reader observations.
const Art = preload("res://scripts/data/exterior_art.gd")
const Data = preload("res://scripts/data/world_presentation.gd")
const Clock = preload("res://scripts/data/calendar_policy.gd")
const Calendar = Clock.Calendar
const Weather = preload("res://scripts/time/exterior_climate.gd")
const Travel = preload("res://scripts/data/travel_policy.gd")
const Draw = preload("res://tests/climate_cases.gd").Draw
const EXPECTED := [[400,402,403,504,505],[0,2,2,503,503],[0,2,2,503,503],[100,102,103,510,511],
	[400,402,403,500,500],[400,402,403,502,502],[0,2,2,501,501],[300,102,103,506,507],[300,302,303,504,505],[300,302,303,508,509]]
const SHIFT := {"winter":355,"spring":80,"summer":160,"fall":250}
const Mods = preload("res://tests/ph_crossing_mods.gd")
const Fast = preload("res://tests/fast_travel_cases.gd")
const Terrain = preload("res://tests/terrain_play_cases.gd")
const Map = preload("res://tests/map_cases.gd")

static func vectors(h) -> void:
	var providers: RefCounted = h.host.controller.providers
	var registry: RefCounted = providers.definitions
	var av: RefCounted = providers.world_materials
	var archives := {}
	for i in 10:
		var row: Array = EXPECTED[i]
		var climate := "packs/classic#climate-"+str(223+i)
		var actual: Dictionary = registry.query(Art.Geo.DOMAIN,"packs/classic","climate-"+str(223+i))
		h.check("geography "+climate,Art.CATEGORIES[i],actual.record.value.data.category)
		for season in Art.SEASONS:
			var winter := int(season=="winter")
			var request := {"op":"exterior","climate":climate,"category":Art.CATEGORIES[i],"region":"","season":season}
			var a: Dictionary = registry.point_query(Data.DOMAIN,request)
			h.check(climate+" "+season,[row[0],row[1+winter],row[3+winter]],[int(a.base),int(a.ground),int(a.nature)])
			archives[int(a.ground)] = 2
			archives[int(a.nature)] = 12
			var snow := int(winter and row[0]!=0)
			h.check("original surface exceptions "+climate+" "+season,
				[row[0]+69+snow,174,row[0]+74,row[0]+9,row[0]+35+(0 if row[0]==400 else snow),77,82,82+snow,79+snow,210,508,row[0]+79+snow,row[0]+16,141 if row[0]==400 else row[0]+41],
				[Art.model(a,169,0),Art.model(a,174,3),Art.model(a,174,0),Art.model(a,109,4),Art.model(a,135,1),Art.model(a,77,0),Art.model(a,82,2),Art.model(a,82,1),Art.model(a,79,0),Art.model(a,210,0),Art.model(a,508,0),Art.model(a,179,0),Art.model(a,116,0),Art.model(a,141,0)])
	var remap := {"op":"exterior","climate":"packs/mod#hill","category":"MountainWoods","season":"winter"}
	h.check("custom climate ID",103,int(registry.point_query(Data.DOMAIN,remap).ground))
	h.check("bad category",false,registry.point_query(Data.DOMAIN,remap.merged({"category":"missing"},true)).ok)
	h.check("bad season",false,registry.point_query(Data.DOMAIN,remap.merged({"season":"wet"},true)).ok)
	h.observations.banks = {}
	for archive: int in archives:
		var source := {"kind":"classic","archive":archive,"record":archives[archive],"frame":0}
		var read: Dictionary = av.image(source,0 if archive>=500 else -1)
		h.check("actual bank "+str(archive),true,read.ok and not read.image.is_empty())
		if read.ok: h.observations.banks[archive] = [read.provenance,read.image.get_size(),read.scale,read.image.detect_alpha()]
	h.check("required absent record",false,av.image({"kind":"classic","archive":505,"record":127,"frame":0},0).ok)
	h.check("absent frame",false,av.image({"kind":"classic","archive":505,"record":12,"frame":255},0).ok)
	var live: Dictionary = registry.query(Clock.DOMAIN,"policy","world").record.value
	for boundaries in [live.seasons,SHIFT]:
		var policy := Clock.normalized(live.merged({"seasons":boundaries},true))
		for i in 4:
			var id: String = Art.SEASONS[i]
			var start: int = Calendar.YEAR+(int(boundaries[id])-1)*Calendar.DAY
			h.check("midnight "+str(boundaries[id]),[Art.SEASONS[i-1],id],[Calendar.context(start-1,policy).season,Calendar.context(start,policy).season])
		h.check("wrap",["winter","winter"],[Calendar.context(Calendar.YEAR-1,policy).season,Calendar.context(Calendar.YEAR,policy).season])
		h.check("day 340","fall" if boundaries==SHIFT else "winter",Calendar.context(339*Calendar.DAY,policy).season)
		var day := 339*Calendar.DAY
		var small := []
		for step in range(1,102):
			var season: String = Calendar.context(day+step*Calendar.DAY,policy).season
			if small.is_empty() or season!=small.back(): small.append(season)
		h.check("daily sequence around wrap",["fall","winter","spring"] if boundaries==SHIFT else ["winter","spring"],small)
		h.check("jump agrees with daily endpoint",small.back(),Calendar.context(day+101*Calendar.DAY,policy).season)
	for bad in [0,361,80,1.5,null]:
		var starts := SHIFT.duplicate()
		if bad == null: starts.erase("winter")
		else: starts.winter = bad
		h.check("invalid boundary "+str(bad),false,Clock.reason(live.merged({"seasons":starts},true)).is_empty())
	var policy: Dictionary = registry.point_query("world.arrivals",{"op":"travel","host":"packs/ph#exterior"}).policy
	h.check("six groups",Travel.GROUPS,policy.groups)
	var draw := Draw.new()
	for group: String in Travel.ROWS:
		for season: String in Art.SEASONS:
			var row: Dictionary = policy.weather[group][season]
			var cursor := 0
			var correct := true
			for sky in Travel.SKIES:
				var weight := int(Travel.ROWS[group][season].get(sky,0))
				if weight == 0: continue
				for n in [cursor,cursor+weight-1]:
					draw.index = n
					correct = correct and Weather.select(row,draw)==sky
				cursor += weight
			h.check("cumulative "+group+" "+season,true,correct and row==Travel.ROWS[group][season])
	h.observations.weather_draws = draw.draws
	var records := {}
	for entry in JSON.parse_string(FileAccess.get_file_as_string("res://content/av/exterior.json")).entries:
		records[entry.id] = registry.query(Data.DOMAIN,"catalog",entry.id).record
	var bad := records.duplicate(true)
	bad["exterior-woodlands"].value.category = "Ocean"
	var issues := Art.new().compile(bad,{})
	h.check("ambiguity and missing category",true,issues.any(func(issue): return issue.reason.contains("Ambiguous")) and issues.any(func(issue): return issue.reason.contains("Missing all-season")))
	h.check("valid stock remains independent",[],Art.new().compile(records,{}))
	h.check("malformed season map",false,Art.validate("test",records["exterior-ocean"].value.merged({"nature":{"fall":400}},true)).is_empty())
	h.check("malformed exact selector",false,registry.point_query(Data.DOMAIN,{"op":"nature","archive":505}).ok)
	h.check("invalid selected media",false,av.image({"kind":"media","provider":"absent","key":"absent"}).ok)
	var tree: Dictionary = registry.query(Data.DOMAIN,"catalog","classic-scenery-504-12").record.value
	var validator := Data.new()
	h.check("unlit nature allowed","",validator.validate_record("tree",tree.merged({"nature_unlit":true},true)))
	h.check("unlit requires boolean",false,validator.validate_record("tree",tree.merged({"nature_unlit":1},true)).is_empty())
	_banks(h,av)

static func _banks(h, av: RefCounted) -> void:
	var display := preload("res://scripts/av/terrain_display.gd").new()
	display.configure(av,{"seasonal":true,"nature_archive":504,"nature_border":[1,12,12,24]},"winter")
	display.metrics = {"sample":1}
	var samples := []
	var acquired := []
	for climate in [231,231,223,231,226]:
		var start := Time.get_ticks_usec()
		var result := display.acquire("packs/classic#climate-"+str(climate),"")
		h.check("bank acquisition",true,result.ok)
		if not result.ok: return
		while not display.ready(): pass
		samples.append([Time.get_ticks_usec()-start,display._banks.size(),display._ground_images.size(),display._meshes.size(),display.metrics.duplicate()])
		acquired.append(result.bank)
	h.check("same selector shares one bank",true,is_same(acquired[0],acquired[1]) and samples[0][4]==samples[1][4] and samples[2][4]==samples[3][4])
	var mixed: bool = h.seasonal=="mixed"
	h.check("mixed selector growth",[2,2,6 if mixed else 3,8],[samples[2][1],samples[2][2],samples[2][3],samples[2][4].ground_uploads])
	h.check("three climates reuse shared resources",[3,2 if mixed else 3,9 if mixed else 6],[samples[4][1],samples[4][2],display.metrics.tree_uploads])
	var preserved: Texture2D = acquired[0].material.get_shader_parameter("bed")
	var ticket: int = display._ticket
	display._ticket = -1
	h.check("obsolete content cannot publish",true,not display.season("fall").ok and acquired[0].material.get_shader_parameter("bed")==preserved)
	display._ticket = ticket
	h.check("same bank can retry",true,display.season("fall").ok and acquired[0].material.get_shader_parameter("bed")!=preserved)
	for bank in acquired: display.release(bank)
	h.check("last user clears resources",[0,0,0,0],[display._banks.size(),display._ground_images.size(),display._meshes.size(),display._pending.size()])
	h.observations.bank_cost = samples
	display.configure(av,{"ground_archive":302,"nature_archive":504,"nature_border":[127]},"fall")
	var optional := display.acquire("fixture#dry","")
	h.check("absent optional decoration is local",true,optional.ok and not display.ready() and display.ready() and optional.bank.omissions.has(127) and display.failure.is_empty())
	if optional.ok: display.release(optional.bank)
	display.configure(av,{"ground_archive":302,"nature_archive":504},"winter")
	var fixed := display.acquire("fixture#fixed","")
	h.check("fixed layout preserves suppression",true,fixed.ok and display.ready() and fixed.bank.selection.ground==302 and fixed.bank.trees.is_empty())
	if fixed.ok: display.release(fixed.bank)
	display.configure(av,{"seasonal":true,"nature_archive":504},"winter")
	var derived := display.acquire("packs/classic#climate-224","")
	if derived.ok:
		while not display.ready(): pass
		h.observations.desert_omissions = derived.bank.omissions.duplicate()
	h.check("automatic host has desert plants",true,derived.ok and derived.bank.trees.size()==31 and derived.bank.omissions.is_empty() and display.failure.is_empty())
	if derived.ok: display.release(derived.bank)

static func install(h) -> bool:
	var mods: RefCounted = h.host.controller.mods
	var mode: String = h.seasonal
	var day := int({"boundary":78,"edge":4,"summer":151,"room":60,"return":60,"incompatible":60,"fault":60,"shift":340,"repair":340,"art":340}.get(mode,4))
	var opening := {"year":405,"month":1+(day-1)/30,"day":1+(day-1)%30,"hour":13,"minute":30,"second":0,"millisecond":0}
	var patch := {"opening":opening}
	if mode in ["shift","repair","art","incompatible","boundary"]: patch.seasons = SHIFT
	var weather := {}
	for season in Art.SEASONS: weather[season] = {"Sunny":1}
	var rules := {"weather":{"Woodlands":weather}}
	if mode in ["desert","snow"]:
		rules.foot = 8
		opening.hour = 23
		rules.ocean = 2
		if mode=="snow": rules.weather.Desert = {"winter":{"Snow":1}}
	var config := {"manifest_version":1,"id":"cal","name":"Seasonal fixtures","version":"1.0.0",
		"content":["calendar.json","sky.json"],"capabilities":["data.calendar-clock-v1","data.dungeon-crossing-v1","data.world-presentation-v1","data.terrain-v1"]}
	var folder: String = mods.root.path_join("Mods/Calendar")
	if not Mods._put(folder.path_join("calendar.json"),Mods.envelope(Clock.DOMAIN,"policy","patch",[{"id":"world","value":patch}])): return false
	if not Mods._put(folder.path_join("sky.json"),Fast._policy(rules)): return false
	if mode in ["desert","snow","mixed"]:
		# Controlled crossing of the otherwise impassable bay for this foot-only
		# fixture. Neither endpoint uses code 223. Mixed remaps the PH woods.
		var mixed := mode=="mixed"
		var category := "MountainWoods" if mixed else "Desert2"
		var data := {"name":category,"interpretation":"authored-climate-category-v1","category":category}
		config.capabilities.append("data.geography-inputs-v1")
		config.content.append("climate.json")
		if not Mods._put(folder.path_join("climate.json"),Mods.envelope(Art.Geo.DOMAIN,"packs/classic","patch",[{"id":"climate-231" if mixed else "climate-223","value":{"data":data}}])): return false
	if mode in ["art","repair","invalid"]:
		config.content.append_array(["art.json","plants.json"])
		var delta := {"ground":{"all":302,"winter":103},"nature":{"all":504,"winter":511}}
		if not Mods._put(folder.path_join("art.json"),Mods.envelope(Data.DOMAIN,"catalog","patch",[{"id":"exterior-woodlands","value":delta}])): return false
		if not Mods._put(folder.path_join("plants.json"),Mods.envelope("world.terrain","packs/stock","patch",[{"id":"woodland","value":{"seasons":["fall"]}}])): return false
		var zip := {"manifest_version":1,"id":"woods","name":"Woodland art","version":"1.0.0","dependencies":[{"id":"cal"}],
			"content":["local.json","style.json"],"capabilities":["data.world-presentation-v1"]}
		var local := {"schema":Data.VERSION,"kind":"exterior","region":"packs/classic#region-17","models":{"winter":{"169/0":369}},"provenance":{"example":"Daggerfall roofs"}}
		var tint := {"tint":{"winter":[0.6,1,0.9]}}
		if mode=="invalid":
			config.content.append_array(["missing.json","broken.json"])
			if not _defects(folder,true): return false
		var files := {"mod.json":JSON.stringify(zip),"local.json":JSON.stringify(Mods.envelope(Data.DOMAIN,"catalog","add",[{"id":"region-roof","value":local}])),
			"style.json":JSON.stringify(Mods.envelope(Data.DOMAIN,"catalog","patch",[{"id":"exterior-woodlands","value":tint}]))}
		if mode=="invalid":
			var patches := [{"id":"absent-region","value":{"tint":{"winter":[1,1,1]}}},{"id":"classic-scenery-504-1","value":{"size":[3,2]}}]
			zip.content.append("sizes.json")
			files["mod.json"] = JSON.stringify(zip)
			files["sizes.json"] = JSON.stringify(Mods.envelope(Data.DOMAIN,"catalog","patch",patches))
		preload("res://tests/mod_cases.gd").new().archive(mods.root.path_join("Mods/Woods.zip"),files)
		if not Mods._put(mods.root.path_join("Overrides/winter.json"),Mods.envelope(Data.DOMAIN,"catalog","patch",[{"id":"exterior-woodlands","value":{"nature":{"all":504,"winter":507}}}])): return false
	if mode=="fault":
		if not Mods._put(mods.root.path_join("Overrides/fault.json"),Mods.envelope(Data.DOMAIN,"catalog","patch",[{"id":"exterior-woodlands","value":{"ground":{"all":499}}}])): return false
	if not Mods._put(folder.path_join("mod.json"),config) or not Mods._enable(mods,"cal"): return false
	if mode in ["art","repair","invalid"] and not Mods._enable(mods,"woods"): return false
	return mods.save_profile().ok

static func _defects(folder: String, broken: bool) -> bool:
	var rule := {"schema":Data.VERSION,"kind":"exterior","region":"packs/classic#region-99" if broken else "packs/classic#region-46","nature":{"all":503},"provenance":{"test":true}}
	var frame := {"kind":"media","provider":"cal","key":"absent"} if broken else {"kind":"classic","archive":504,"record":1,"frame":0}
	return Mods._put(folder.path_join("missing.json"),Mods.envelope(Data.DOMAIN,"catalog","add",[{"id":"absent-region","value":rule}])) and Mods._put(folder.path_join("broken.json"),Mods.envelope(Data.DOMAIN,"catalog","patch",[{"id":"classic-scenery-504-1","value":{"frames":[frame]}}]))

static func repair(h) -> void:
	var controller: RefCounted = h.host.controller
	var registry: RefCounted = controller.providers.definitions
	var bad: Dictionary = controller.prepared_content
	h.observations.rejected = bad.get("issues",[])
	var blame := {}
	for issue: Dictionary in h.observations.rejected: blame[issue.get("provider",{}).get("file","")] = issue.reason
	h.check("original selector owner",true,blame.get("missing.json","").contains("geography"))
	h.check("original frame owner",true,blame.get("broken.json","").contains("export"))
	h.check("bad publication stays private",true,not bad.ok and registry.content_ticket()<0 and not registry.check_commit(bad.ticket,controller.mods).ok)
	if not h.result().ok: return
	h.check("repair files",true,_defects(controller.mods.root.path_join("Mods/Calendar"),false))
	controller.mods.rescan()
	controller.settings.effective["startup/show_setup"] = true
	controller.check_content()
	var ready: Dictionary = controller.prepared_content
	h.observations.repair = [bad.ticket,ready.get("ticket",-1),controller.menu_entered,registry.content_ticket()]
	if not ready.ok: h.observations.failure = ready
	h.check("repair replaces candidate",true,ready.ok and registry.check_commit(ready.ticket,controller.mods).ok and not registry.reserve_commit(bad.ticket,controller.mods).ok)

static func _owners(c) -> Dictionary:
	return {"weather":c.world._state.weather.duplicate(true),"random":c.randomness.snapshot().sources,
		"quests":c.quests.snapshot(),"knowledge":c.world._state.knowledge.duplicate(true),
		"piles":c.world.piles.records.duplicate(true),"position":c.world.spatial.point()}

static func before_display(change: Dictionary, h) -> void:
	if change.new==405*Calendar.YEAR+354*Calendar.DAY:
		h.seasonal_before = _owners(h.core)

## Compare the complete upload, including every byte of the original base level.
static func ground_matches(actual: Image, source: Image) -> bool:
	if source.has_mipmaps(): return false
	var expected: Image = source.duplicate()
	if expected.generate_mipmaps() != OK: return false
	return actual != null and actual.has_mipmaps() and actual.get_size()==source.get_size() and actual.get_data()==expected.get_data()

static func inspect(h, label: String) -> void:
	var w: RefCounted = h.core.world
	var coverage: RefCounted = w.residency._window.coverage
	var av: RefCounted = h.host.controller.providers.world_materials
	var season: String = h.core.calendar.query().calendar.season
	var cells := []
	var views := []
	var valid: bool = coverage.display._season==season and coverage.art_error.is_empty()
	var sampled := {}
	var checked_banks := {}
	for surface: RefCounted in coverage.active.values():
		var bank: Dictionary = surface.art
		var archive := int(bank.selection.ground)
		var image: Dictionary = av.image({"kind":"classic","archive":archive,"record":2,"frame":0})
		var texture: Texture2D = bank.material.get_shader_parameter("meadow")
		valid = valid and image.ok and texture.get_size()==Vector2(image.image.get_size()) and surface.mesh.surface_get_material(0)==bank.material
		if h.rendered: valid = valid and ground_matches(texture.get_image(),image.image)
		if h.rendered and not checked_banks.has(bank.key):
			checked_banks[bank.key] = true
			for index in 4:
				var tile: Dictionary = av.image({"kind":"classic","archive":archive,"record":index,"frame":0})
				var bound: Texture2D = bank.material.get_shader_parameter(coverage.display.NAMES[index])
				valid = valid and ground_matches(bound.get_image(),tile.image)
			for record in bank.trees:
				if bank.omissions.has(record): continue
				var selected: Dictionary = av.nature_profile(bank.selection.nature,record,coverage.display._options.nature_archive)
				var flat: Dictionary = av.image(selected.value.frames[0],0)
				var tree: Material = bank.trees[record].material
				var texture_art: Texture2D = tree.get_shader_parameter("plant") if tree is ShaderMaterial else tree.albedo_texture
				var color: Color = tree.get_shader_parameter("tint") if tree is ShaderMaterial else tree.albedo_color
				var tint: Array = bank.selection.tint
				valid = valid and color.is_equal_approx(Color(tint[0],tint[1],tint[2])) and texture_art.get_image().get_data()==flat.image.get_data()
		cells.append([surface.pixel,bank.context,bank.selection,bank.trees.size(),surface.cell.summary().placements,image.provenance])
	for ref_: WeakRef in coverage._views.values():
		var art: RefCounted = ref_.get_ref()
		if art == null: continue
		valid = valid and art._season==season
		var records := {}
		for model: MeshInstance3D in art.models:
			var palette: Dictionary = model.get_meta("world_palette")
			records.merge(palette.effective)
			if not h.rendered or av.selected!="classic": continue
			for key in ["169/0","69/0","302/2"]:
				if not palette.effective.has(key) or sampled.has(key): continue
				var source: Dictionary = art.pixels(palette.effective[key],int(key.get_slice("/",1)))
				var area: Vector4 = palette.regions[palette.keys.find(key)]
				var atlas: Texture2D = model.get_active_material(0).get_shader_parameter("albedo_texture")
				var crop := atlas.get_image().get_region(Rect2i(int(area.x),int(area.y),int(area.z),int(area.w)))
				valid = valid and crop.get_data()==source.image.get_data()
				sampled[key] = [palette.effective[key],source.provenance.source,crop.get_size()]
		var plants := []
		for group in art.scenery:
			for profile in group.view._profiles.values(): plants.append(profile.provenance[0].source)
		for floor_ in art.floors:
			var record: int = floor_.records[0]
			var pixels: Dictionary = art.pixels(art.selection.ground,record)
			var texture: Texture2D = floor_.node.get_active_material(0).albedo_texture
			if h.rendered: valid = valid and texture.get_image().get_data()==pixels.image.get_data()
		views.append([art._context.site,art.selection.ground,art.selection.nature,records,plants])
	h.observations[label] = {"samples":sampled,"cells":cells,"views":views,"season":season,"weather":h.core.climate.view,"resources":av.resource_counts(),"metrics":coverage.display.metrics.duplicate()}
	h.check(label+" committed images",true,valid and not views.is_empty() and not cells.is_empty())

var terrain := Terrain.new()
var fast := Fast.new()

func outside(h, loaded: bool) -> void:
	var c: RefCounted = h.core
	var w: RefCounted = c.world
	var mode: String = h.seasonal
	h.observations.placements = []
	if loaded and mode=="room":
		await _leave(h)
		return
	if not await terrain._settle(h): return
	inspect(h,"initial-art")
	if not h.result().ok: return
	if loaded:
		if not await fast.towns._settle_streets(h,"loaded_street"): return
		inspect(h,"cold")
		await fast.map.capture(h,"cold")
		return
	if mode=="mixed":
		_banks(h,h.host.controller.providers.world_materials)
		if not await terrain._place(h,55,-463,0): return
		if not await terrain._settle(h): return
		h.aim(Vector3(56,-100,-469)+w.spatial.translation)
		await h.frames(5)
		inspect(h,"border")
		await fast.map.capture(h,"border")
		return
	if mode in ["edge","summer","shift","art"]:
		if not await terrain._place(h,101,-42,90): return
		if not await terrain._walk(h,"walk off clearing",Vector3.RIGHT,3.0,KEY_W,0): return
		if not terrain._contact(h,"before contact"): return
		await fast.map.capture(h,"clearing")
		inspect(h,"streamed")
		if mode=="summer": return
		var window: RefCounted = w.residency._window
		var coverage: RefCounted = window.coverage
		var av: RefCounted = h.host.controller.providers.world_materials
		var display: RefCounted = coverage.display
		display.metrics = {"sample":1}
		var body: StaticBody3D = coverage.active[Terrain.HOME].body
		var before: Array = [body.get_instance_id(),coverage.revision,coverage.active[Terrain.HOME].cell._source,w.spatial.point(),w._state.visit.duplicate(true)]
		var setup := preload("res://tests/placed_cases.gd").new()
		if mode in ["art","shift"]:
			h.check("altered day 340","fall",c.calendar.query().calendar.season)
			if mode=="art":
				var row: Dictionary = av.definitions.query(Data.DOMAIN,"catalog","exterior-woodlands").record
				h.check("independent folder ZIP loose winners",["cal","woods","@loose"],[row.fields.ground.provider,row.fields.tint.provider,row.fields.nature.provider])
				h.check("locked current publication","locked",av.definitions.preparation_gate().kind)
			var start := Time.get_ticks_usec()
			if not setup._advance(h,Calendar.DAY,"same-season"): return
			h.observations.same_day_cost = [Time.get_ticks_usec()-start,display.metrics.duplicate()]
			var advance: int = 14*Calendar.DAY-c.calendar.query().timestamp%Calendar.DAY
			var pile := {}
			var target: Area3D
			if mode=="shift":
				# A fourteen-day advance would legitimately expire an ordinary
				# outdoor drop. Isolate the art boundary with a recent drop.
				if not setup._advance(h,advance-60000,"one-minute-before"): return
				advance = 60000
				var visit := preload("res://tests/ph_visit_checks.gd").new()
				visit.actor = c.player_actor
				visit.inventory = c.interactions._context.inventory
				pile = visit._drop(h,"exterior")
				if pile.is_empty(): return
				h.shell.interaction_targets.synchronize()
				target = h.shell.interaction_targets.instances.get(pile.id)
				h.check("physical terrain pile ready",true,is_instance_valid(target) and w.piles.records[pile.id].support.policy=="terrain-static-v1")
			var delayed := Terrain.HOME+Vector2i.RIGHT
			var waiting := {}
			var woodland := _woodland(coverage)
			if mode=="art":
				window._admission = func(lease: Dictionary):
					if lease.pixel != delayed: return true
					waiting.lease = lease
					return false
				h.check("hold replacement",true,window.replace([delayed]))
				for frame in 120:
					if waiting.has("lease"): break
					await h.frames(1)
				h.check("only private candidate held",true,waiting.has("lease") and coverage.usable(delayed))
				if not h.result().ok: return
			start = Time.get_ticks_usec()
			if not setup._advance(h,advance,"to-winter"): return
			h.observations.rollover_cost = [Time.get_ticks_usec()-start,display.metrics.duplicate()]
			if mode=="art":
				h.check("obsolete candidate refused",false,window.complete(waiting.lease,{"ok":true}))
				window._admission = Callable()
			if mode=="shift":
				var after := _owners(c)
				for key in after:
					h.check(key+" unchanged by presentation",true,h.seasonal_before.has(key) and h.seasonal_before[key]==after[key])
				h.seasonal_before.clear()
				h.check("same interaction target after rollover",true,w.piles.records.has(pile.id) and is_instance_valid(target) and target==h.shell.interaction_targets.instances.get(pile.id))
			h.check("inclusive altered winter","winter",c.calendar.query().calendar.season)
			h.check("one rollover",1,display.metrics.get("changes",0))
			window.refresh_season("winter")
			h.check("duplicate ignored",1,display.metrics.get("changes",0))
			if not await terrain._settle(h): return
			inspect(h,"rolled")
			h.observations.woodland = [woodland,_woodland(coverage)]
			h.check("season-limited placement only",true,woodland>0 and _woodland(coverage)==(0 if mode=="art" else woodland))
			h.check("calendar reaches sky",true,c.climate.view.season=="winter" and c.climate.view.weather=="Sunny")
			h.check("ground and plant selection",true,coverage.active[Terrain.HOME].art.selection.ground==(103 if mode=="art" else 303) and coverage.active[Terrain.HOME].art.selection.nature==(507 if mode=="art" else 505))
			await fast.map.capture(h,"rolled")
		h.check("physical support unchanged",before,[coverage.active[Terrain.HOME].body.get_instance_id(),coverage.revision,coverage.active[Terrain.HOME].cell._source,w.spatial.point(),w._state.visit])
		if not terrain._contact(h,"after contact"): return
		h.check("enhanced",true,av.apply_preset("enhanced").ok)
		await fast.map.capture(h,"enhanced")
		h.check("classic",true,av.apply_preset("classic").ok)
		inspect(h,"classic")
		if mode=="edge": return
	if not h.result().ok: return
	var a: Dictionary = w.residency.site(Map.SITE).area
	var x: float = a.center[0]+318.6
	if not await terrain._place(h,x,430,180): return
	if not await terrain._place(h,x,a.center[2]-58.575,-90): return
	if not await terrain._settle(h) or not await fast.towns._settle_streets(h,"origin_street"): return
	inspect(h,"gothway")
	await fast.map.capture(h,"street")
	if not h.result().ok: return
	if mode=="boundary":
		var display: RefCounted = w.residency._window.coverage.display
		display.metrics = {"sample":1}
		var setup := preload("res://tests/placed_cases.gd").new()
		if not setup._advance(h,Calendar.DAY-c.calendar.query().timestamp%Calendar.DAY,"midnight-79"): return
		var start := Time.get_ticks_usec()
		if not setup._advance(h,Calendar.DAY,"midnight-80"): return
		h.observations.street_rollover_us = Time.get_ticks_usec()-start
		inspect(h,"changed")
		h.check("altered spring at midnight",true,c.calendar.query().timestamp%Calendar.DAY==0 and c.calendar.query().calendar.season=="spring" and c.climate.view.season=="spring" and display.metrics.get("changes")==1)
		if h.rendered: h.check("same street roof changes",[370,369],[h.observations.gothway.samples.get("169/0",[-1])[0],h.observations.changed.samples.get("169/0",[-1])[0]])
		if h.result().ok and await h._save("outside"): await fast.map.capture(h,"changed")
		return
	if mode=="room":
		h.check("Gothway snowy roof",370,h.observations.gothway.samples.get("169/0",[-1])[0] if h.rendered else h.observations.gothway.views[1][3].get("169/0"))
		h.aim(Vector3(60.8,129.175,856.625)+w.spatial.translation)
		await h.frames(5)
		await fast.map.press(h,KEY_2)
		if not await fast.towns._trip(h,fast.map.move,"building"): return
		await h.frames(8)
		var duration: int = Calendar.DAY-c.calendar.query().timestamp%Calendar.DAY-1200000
		if not preload("res://tests/placed_cases.gd").new()._advance(h,duration,"near-midnight"): return
		if not h.shell.rest_view.open().ok or not c.rest.start("loiter","1").ok:
			h.check("loiter accepted",true,false)
			return
		for i in 1200:
			if not c.rest.active(): break
			c.rest.advance(0.05,true)
			if i%24==0: await h.frames(1)
		h.shell.rest_view.close()
		await h.frames(4)
		h.check("indoor spring",true,not c.rest.active() and c.calendar.query().calendar.season=="spring")
		if not h.result().ok or not await h._save("occupied"): return
		await _leave(h)
	elif mode in ["snow","desert"]:
		await _journey(h)
	if h.result().ok: await h._save("outside")

static func _woodland(coverage: RefCounted) -> int:
	var count := 0
	for b in coverage.active.values():
		if b.cell.detail!=null and b.cell._climate=="packs/classic#climate-231":
			count += b.cell.detail.count
		for placement in b.cell._nature.values():
			if placement.plant=="packs/stock#woodland": count += 1
	return count

func _leave(h) -> void:
	var w: RefCounted = h.core.world
	var link: Dictionary = w._assembly().building_link(w._ticket,"shop-east")
	h.aim(link.exit.position)
	await h.frames(5)
	if not await fast.towns._trip(h,fast.map.move,"exterior"): return
	if not await terrain._settle(h) or not await fast.towns._settle_streets(h,"return_street"): return
	inspect(h,"returned")
	if h.rendered: h.check("spring roof",369,h.observations.returned.samples.get("169/0",[-1])[0])
	await fast.map.capture(h,"returned")

func _journey(h) -> void:
	var registry: RefCounted = h.host.controller.providers.definitions
	var target := "packs/classic#place-11927"
	var home := Map.SITE
	var dest: Dictionary = h.core.world.discovery.site(h.core.world._scope,target)
	var tile: Dictionary = registry.point_query(Art.Geo.DOMAIN,{"op":"travel","pixel":[int(dest.pixel[0]),int(dest.pixel[1])]})
	h.check("desert location",true,tile.category in ["Desert","Desert2"])
	h.observations.desert = target
	h.check("real desert known",true,target!="")
	if not h.result().ok: return
	for site: String in [target,home]:
		if not await fast.map._open(h,KEY_M,"world"): return
		var menu: Control = h.shell.place_map
		menu.change_region(h.core.world.discovery.site(h.core.world._scope,site).region)
		menu.select_place(site,"picker")
		await h.frames(3)
		h.observations["quote"+site] = [menu.dialog.kind,menu.dialog.token.duplicate(true),menu.destinations.preview(),h.core.world.crossing.travel_plan(site,h.core.world.discovery.site(h.core.world._scope,site).pixel)]
		h.check("valid preview "+site,true,menu.dialog.kind=="preview" and menu.dialog.token.get("ok",false))
		if not h.result().ok: return
		var before: int = Fast.funds(h.core)
		var fare: int = menu.dialog.token.gold
		var time: int = h.core.calendar.query().timestamp+menu.dialog.token.minutes*60000
		await fast.map.press(h,KEY_B)
		if not await fast.map.await_departure(h): return
		for i in 1400:
			if not h.core.travel.active() or h.core.travel.failed(): break
			await h.frames(1)
		h.observations["arrival"+site] = [h.core.travel.projection(),h.core.world.presence(h.core.world._scope),h.core.calendar.query()]
		h.check("arrived at "+site,true,not h.core.travel.active() and h.core.world.presence(h.core.world._scope).town==site and Fast.funds(h.core)==before-fare and absi(h.core.calendar.query().timestamp-time)<30000)
		if not h.result().ok or not await terrain._settle(h) or not await fast.towns._settle_streets(h,"settled"+site): return
		inspect(h,site)
		var desert := site==target
		var lighting: Node = h.core.provider._lighting
		if desert:
			var match_town := false
			for view in h.observations[site].views:
				if view[0]==site and view[1]==2 and view[2]==503 and view[3].get("69/0")==69 and not view[4].is_empty(): match_town = true
			h.check("daylight dry desert with dry roofs and plants",true,match_town and h.core.climate.view.daylight and h.core.climate.view.category=="Desert" and h.core.climate.view.season=="winter")
			h.check("desert winter weather",h.seasonal=="snow",h.core.climate.view.weather=="Snow")
		else:
			h.check("clear return retires flakes",true,not lighting._showers.has("snow") and h.core.climate.view.weather=="Sunny")
		h.check("snow emitter "+site,h.seasonal=="snow" and desert,lighting._fall=="snow" and is_instance_valid(lighting._precipitation))
		await fast.map.capture(h,"desert" if desert else "home")
