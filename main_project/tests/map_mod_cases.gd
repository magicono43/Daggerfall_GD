extends "res://tests/map_cases.gd"
## Controlled issuance only. Every grant, read, expiry and edit goes through
## the real character's WORLD, LOC and TIME owners.
const Mods = preload("res://tests/ph_crossing_mods.gd")
const SHOP := [BURG,BURG,"placement-00000","building-0010"]
const OTHER := [BURG,BURG,"placement-00000","building-0011"]
const HOST := "packs/ph#exterior"
const AREA := "packs/classic#region-17"
const TWIN := "packs/crossroads#west"
const EAST := "packs/crossroads#east"
const HIDDEN := "packs/crossroads#hidden"
const LONG := "Les Jardins de l'Étoile et la Maison des Voyageurs du Nord"
const GRANTS := {"rumor":{"precision":"partial","duration_ms":0,"revocable":true},
	"quest":{"precision":"exact","duration_ms":0,"revocable":true},
	"second":{"precision":"exact","duration_ms":0,"revocable":true},
	"brief":{"precision":"exact","duration_ms":100,"revocable":true}}
var authorized := true
var created := 0
const TRANSLATED := "Vous ne pouvez pas voyager à l’intérieur."

func authorizes_disclosure(_request: Dictionary) -> bool: return authorized
func authorizes_map_link(_request: Dictionary) -> bool: return authorized

class Probe extends Control:
	var seen := {}
	func capabilities() -> Dictionary:
		return {"contract":"place-map-view-v1","targets":["town","region","world"]}
	func display(model: Dictionary) -> bool:
		seen = model
		# A broken view must offer recovery. It cannot mutate the host.
		if model.pins.size()>0: model.pins[0].name = "Changed copy"
		return false

func create() -> Control:
	created += 1
	return Probe.new()
func incompatible() -> Control: return Control.new()

func install_indoor(h) -> bool:
	var mods: RefCounted = h.host.controller.mods
	var root: String = mods.root.path_join("Mods/Atlas")
	var config := {"manifest_version":1,"id":"atlas","version":"1.0.0","name":"Atlas",
		"capabilities":["data.automap-profile-v1"],"content":["maps.json"]}
	var places := {"allow_indoor_browsing":true}
	if h.stage=="area-map": places.view = "atlas"
	if not Mods._put(root.path_join("mod.json"),config): return false
	var patch := Mods.envelope("loc.automap","profiles","patch",[{"id":"default","value":{"places":places}}])
	if not Mods._put(root.path_join("maps.json"),patch): return false
	if h.indoor_map=="loose":
		places.allow_indoor_browsing = false
		places.translations = {"default":{"travel_indoors":TRANSLATED}}
		if not Mods._put(mods.root.path_join("Overrides/indoor.json"),patch): return false
	if not Mods._enable(mods,"atlas"): return false
	return h.stage!="area-map" or h.host.controller.providers.stage_automap_view("atlas","1.0.0",create).ok

func indoor(h) -> bool:
	var registry: RefCounted = h.host.controller.providers.definitions
	var read: Dictionary = registry.query("loc.automap","profiles","default").record
	var installed: bool = h.indoor_map=="installed"
	var ticket: int = registry.content_ticket()
	h.observations.atlas = [read.fields.places,read.value.places]
	h.check("actual map profile winner",true,read.fields.places.provider==("atlas" if installed else "@loose") and read.value.places.allow_indoor_browsing==installed and read.value.places==h.core.automap.profile().value.places)
	h.check("content lock retains Atlas policy",true,registry.prepare(h.host.controller.mods,false).get("kind")=="locked" and registry.content_ticket()==ticket)
	var before := created
	if not h.result().ok: return false
	if installed:
		if not await recover_view(h,KEY_M,"atlas"): return false
		h.check("one custom opening",created,before+1)
		await press(h,KEY_W)
		h.check("indoor overview",true,h.shell.place_map.destinations.region=="")
		return await _close(h,KEY_M)
	if not await admission(h,TRANSLATED): return false
	h.check("loose refusal skips registered view",before,created)
	var hud: Control = h.shell.gameplay_hud
	var sent: int = hud.submitted
	var routes: Dictionary = hud.profile.notices.routes
	routes["travel.indoors"] = "off"
	await press(h,KEY_M)
	routes.erase("travel.indoors")
	h.check("filtered without fallback",true,hud.submitted==sent and created==before and h.shell.windows.top().is_empty())
	return h.result().ok

static func _site(id: String, known: bool, region: String, at: Array, label: String) -> Dictionary:
	return {"id":id,"value":{"schema":"geography-inputs-v1","kind":"location","mappings":[],
		"data":{"name":id.capitalize(),"region":region,"position":at,"type":1,"dungeon":255,
			"map_text":{"default":{"name":label,"aliases":["Wayfarer" if known else "Sealed"]}},
			"initial_discovery":{"value":known,"policy":"authored-v1","classic_behavior_verified":false},
			"disclosures":GRANTS}}}

static func install(h) -> bool:
	var mods: RefCounted = h.host.controller.mods
	var root: String = mods.root.path_join("Mods/Crossroads")
	var places := [_site("west",true,AREA,[109,159],LONG),_site("east",true,"packs/classic#region-20",[234,356],LONG),
		_site("hidden",false,AREA,[109,159],"Secret Workshop")]
	var names := {"place-04329/placement-00000/building-0010":{"name":"Burgley Exchange","locked":true},
		"place-04329/placement-00000/building-0011":{"inspect":false,"enter":false,"disclosures":GRANTS.duplicate(true)}}
	names.values()[1].disclosures.quest.merge({"alias":"Supply rendezvous","quest":true})
	var style := {"scope":"world","matching":"prefix","limit":8,"colors":{"shop":"d49336","pin":"ffdd42"},
		"town":{"forward":[126,171,21,19],"backward":[105,171,21,19]},
		"symbols":{"pin":"diamond"},"keys":{"detail":KEY_B},"translations":{"default":{"town":"Villes"}},"view":"crossroads"}
	var config := {"manifest_version":1,"id":"crossroads","version":"1.0.0","name":"Crossroads",
		"capabilities":["data.dungeon-crossing-v1","data.automap-profile-v1","data.geography-inputs-v1"],
		"content":["rules.json","towns.json","maps.json"]}
	if not Mods._put(root.path_join("mod.json"),config): return false
	if not Mods._put(root.path_join("towns.json"),Mods.envelope("geography.inputs","packs/crossroads","add",places)): return false
	var patch := Mods.envelope(Mods.DOMAIN,"packs/ph","patch",[{"id":"entrance","value":{"building_rules":{"overrides":names}}}])
	if not Mods._put(root.path_join("rules.json"),patch): return false
	if not Mods._put(root.path_join("maps.json"),Mods.envelope("loc.automap","profiles","patch",[{"id":"default","value":{"places":style}}])): return false
	var override := {"place-04329/placement-00000/building-0010":{"name":"Burgley Mercantile"}}
	var rules := {"overrides":override}
	if h.stage=="town-map-mod-read": rules.prefix = ["Revised Bank"]
	if not Mods._put(mods.root.path_join("Overrides/market.json"),Mods.envelope(Mods.DOMAIN,"packs/ph","patch",[{"id":"entrance","value":{"building_rules":rules}}])): return false
	if h.stage=="town-map-invalid":
		for fault in [{"allow_indoor_browsing":1},{"indoor_teleport":true}]:
			var filename := "Overrides/z-"+str(fault.keys()[0])+".json"
			if not Mods._put(mods.root.path_join(filename),Mods.envelope("loc.automap","profiles","patch",[{"id":"default","value":{"places":fault}}])): return false
		var broken := {"recipes":{"rulers":{"packs/classic#region-99":"Empress"}}}
		if not Mods._put(mods.root.path_join("Overrides/z-region.json"),Mods.envelope(Mods.DOMAIN,"packs/ph","patch",[{"id":"entrance","value":{"building_rules":broken}}])): return false
		if not Mods._put(mods.root.path_join("Overrides/z-view.json"),Mods.envelope("loc.automap","profiles","patch",[{"id":"default","value":{"places":{"view":"absent.maps"}}}])): return false
	if not Mods._enable(mods,"crossroads"): return false
	h.map_factory = load("res://tests/map_mod_cases.gd").new()
	return h.host.controller.providers.stage_automap_view("crossroads","1.0.0",h.map_factory.create).ok

func providers(h) -> void:
	var mods: RefCounted = h.host.controller.mods
	var Views := preload("res://scripts/ui/automap_views.gd")
	var stale := Views.new()
	stale.stage("crossroads","1.0.1",create)
	h.check("stale provider version rejected",false,stale.prepare(mods).ok)
	var bad := Views.new()
	bad.stage("crossroads","1.0.0",incompatible)
	h.check("incompatible provider rejected",false,bad.prepare(mods).ok)
	h.check("active registration sealed",false,h.host.controller.providers.stage_automap_view("crossroads","1.0.0",create).ok)
	var registry: RefCounted = h.host.controller.providers.definitions
	var active: int = registry.content_ticket()
	var denied: Dictionary = registry.prepare(mods,false)
	h.check("locked candidate and available prior winner",true,denied.get("kind")=="locked" and active==registry.content_ticket() and registry.query("loc.automap","profiles","default").record.value.places.view=="crossroads")

func grant(h, target: Variant, source: String, remove := false, host := HOST) -> bool:
	var core: RefCounted = h.core
	var saved: RefCounted = core.provider
	var request := {"session":core.gates.session,"character":core.saves.current_character(),"host":host,
		"action":"withdraw" if remove else "issue","target":target,"source":source}
	core.provider = self
	var read: Dictionary = core.world.discovery.disclosure(self,request)
	core.provider = saved
	if not read.ok: h.observations.grant_failed = read
	return read.ok

func recover_view(h, code: Key, tag: String) -> bool:
	var v: Control = h.shell.place_map
	if not await _open(h,code,tag): return false
	var provider: Control = v.custom
	h.check("failed renderer recovery and sealed result",true,v.dialog.kind=="repair" and is_instance_valid(provider) and not provider.visible and not str(provider.seen).contains("Secret Workshop") and not v.pins.any(func(r):return r.name=="Changed copy"))
	if not h.result().ok: return false
	await press(h,KEY_ENTER)
	h.check("explicit stock recovery",true,v.active() and v.custom==null and v.dialog.layer.is_empty())
	return h.result().ok

func burgley(h, loaded: bool) -> bool:
	var v: Control = h.shell.place_map
	var d: RefCounted = h.core.world.discovery
	var facts: Dictionary = h.core.world._state.knowledge.discovery
	var id := JSON.stringify(OTHER)
	if loaded:
		h.check("dormant label and no revived grant",true,facts.labels.get(id)=="Hidden note" and not facts.buildings.has(id) and d.building(h.core.gates.session,OTHER).precision=="none")
	if not await recover_view(h,KEY_V,"mod_local"): return false
	var marks: Array = v.model.get("marks",[])
	h.observations.mod_marks = marks
	h.check("Burgley winning sign and concealed sibling",true,marks.size()==1 and marks[0].building==SHOP and marks[0].name=="Burgley Mercantile" and marks[0].label==(NOTE if loaded else "Burgley Mercantile") and v.model.tiles[v.model.placements[0].tile].pixels.is_empty())
	h.check("installed text, color and shortcut",true,v.buttons.town.text=="Villes" and v.settings.colors.shop=="d49336")
	if not h.result().ok: return false
	await press(h,KEY_B)
	h.check("changed detail binding",true,v.detail)
	var center: Vector2 = v.surface.center
	await click(h,v.buttons.forward)
	h.check("moved north arrow pans from its new slot",true,v.buttons.forward.position==Vector2(126,171) and v.surface.center.y<center.y)
	await press(h,KEY_HOME)
	if not loaded and not await label(h,marks[0],false): return false
	h.check("attested second building",true,grant(h,OTHER,"quest"))
	await _present(h)
	var other: Dictionary = d.building(v.scope,OTHER)
	h.check("authorized quest layer",true,other.get("quest",false) and other.alias=="Supply rendezvous" and v.model.marks.size()==2 and not v.model.tiles[v.model.placements[0].tile].pixels.is_empty())
	if not h.result().ok: return false
	if not loaded:
		h.check("personal before quest",true,d.edit(d.edit_token(v.scope,OTHER),"set","Hidden note").ok and d.building(v.scope,OTHER).label=="Hidden note")
		h.expected.sibling = other.name
	else:
		h.check("old spelling survives revised bank",true,other.name==h.expected.sibling and other.label=="Hidden note" and not other.name.contains("Revised Bank"))
	await capture(h,"mod-burgley")
	var stale: Dictionary = d.edit_token(v.scope,OTHER)
	h.check("withdraw building and preserve label",true,grant(h,OTHER,"quest",true) and not d.edit(stale,"clear").ok and facts.labels.get(id)=="Hidden note" and not v.surface.camera.visible)
	await _present(h)
	h.check("lost visibility and no stale hits",true,v.model.marks.size()==1 and v.model.marks.front().building==SHOP and v.surface.hits.all(func(hit):return hit.key==SHOP) and v.model.tiles[v.model.placements[0].tile].pixels.is_empty())
	if not h.result().ok: return false
	return await _close(h,KEY_V)

func journal(h, v: Control, id: String, precision: String) -> Dictionary:
	var c: RefCounted = h.core
	var saved: RefCounted = c.provider
	var request := {"session":c.gates.session,"character":c.saves.current_character(),"site":id,"precision":precision}
	c.provider = self
	var result: Dictionary = v.destinations.journal(self,request)
	if result.get("precision")=="exact":
		result = v.destinations.preview()
		v.destinations.cancel()
	c.provider = saved
	return result

func _can_find(v: Control, id: String) -> bool:
	return v.pins.any(func(row):return row.id==id) and v.destinations.search("Sealed").rows.any(func(row):return row.id==id)

func _present(h) -> void:
	# Several physics ticks can precede a single rendered frame.
	await h.host.get_tree().process_frame
	await h.host.get_tree().process_frame

func world(h) -> bool:
	var v: Control = h.shell.place_map
	if not await recover_view(h,KEY_M,"mod_world"): return false
	h.check("changed symbols and open search",true,v.settings.symbols.pin=="diamond" and v.settings.scope=="world")
	var at := Vector2(70.5,53.5)
	var start := Time.get_ticks_usec()
	var absent: Dictionary = v.destinations.search("Sealed")
	var initial := Time.get_ticks_usec()-start
	var peak := 0
	for i in 4:
		start = Time.get_ticks_usec()
		v.destinations.search("Wayfarer")
		peak = maxi(peak,Time.get_ticks_usec()-start)
	h.observations.global_us_rows = [initial,peak,absent.examined]
	h.observations.pregrant = [absent,v.surface.hit(at),h.core.world.discovery.site(v.scope,HIDDEN)]
	h.check("hidden place absent from previews and counts",true,absent.rows.is_empty() and not absent.capped and not v.destinations.choose(HIDDEN,"pin").ok and not journal(h,v,HIDDEN,"exact").ok and not v.surface.hit(at).any(func(row):return row.id==HIDDEN))
	h.check("narrow capped results",true,v.destinations.search("d").capped and v.destinations.search("d").rows.size()==8)
	if not h.result().ok: return false
	await press(h,KEY_F)
	v.dialog.editor.text = "Wayfarer"
	await press(h,KEY_ENTER)
	var choices: Array = v.dialog.rows
	h.check("cross-region alias, no implicit choice",true,v.dialog.kind=="choices" and choices.size()>=2 and choices[0].id==EAST and choices[1].id==TWIN and choices[0].name==LONG and not v.destinations.preview().ok)
	if not h.result().ok: return false
	await capture(h,"ambiguity")
	var late: Button = v.dialog.entries.front()
	var callback: Callable = late.pressed.get_connections()[0].callable
	await press(h,KEY_ENTER)
	if not await _preview(h,v,EAST): return false
	h.check("cross-region selection goes to correct sheet",20,v.sheet)
	await press(h,KEY_A)
	if callback.is_valid(): callback.call()
	h.check("late result ignored",true,v.destinations.region==AREA and not v.destinations.preview().ok)
	await click(h,v.surface,at)
	h.check("shared pixel cannot auto-select",true,v.dialog.kind=="choices" and v.dialog.rows.size()==2 and v.dialog.rows.any(func(r):return r.id==SITE) and v.dialog.rows.any(func(r):return r.id==TWIN))
	if not h.result().ok: return false
	var i: int = v.dialog.rows.find_custom(func(r):return r.id==TWIN)
	await click(h,v.dialog.entries[i])
	if not await _preview(h,v,TWIN): return false
	h.check("attested partial clue",true,grant(h,HIDDEN,"rumor"))
	await _present(h)
	var clue := journal(h,v,HIDDEN,"exact")
	h.observations.clue = clue
	h.check("partial clue has no name, pixel or preview",true,clue=={"ok":true,"precision":"partial","region":AREA} and not _can_find(v,HIDDEN) and not v.destinations.choose(HIDDEN,"search").ok and not v.surface.hit(at).any(func(r):return r.id==HIDDEN))
	if not h.result().ok: return false
	h.check("independent exact sources",true,grant(h,HIDDEN,"quest") and grant(h,HIDDEN,"second"))
	await _present(h)
	h.check("visible in all projections",true,_can_find(v,HIDDEN) and v.surface.hit(at).any(func(r):return r.id==HIDDEN))
	await click(h,v.buttons.towns)
	authorized = false
	h.check("unattested journal refused",false,journal(h,v,HIDDEN,"exact").ok)
	authorized = true
	var result := journal(h,v,HIDDEN,"exact")
	h.check("attested journal bypasses one manual filter",true,result.get("site")==HIDDEN and v.filters.has("towns") and not v.destinations.choose(HIDDEN,"picker").ok)
	await click(h,v.buttons.towns)
	if not h.result().ok: return false
	v.select_place(HIDDEN,"search")
	h.check("independent withdrawal",true,grant(h,HIDDEN,"second",true))
	await _present(h)
	h.check("surviving grant keeps preview",true,v.dialog.kind=="preview" and v.destinations.preview().get("site")==HIDDEN)
	h.check("last exact withdrawn",true,grant(h,HIDDEN,"quest",true) and v.surface.hit(at).is_empty() and v.canvas.modulate.a==0)
	await _present(h)
	h.observations.after_loss = [v.frame.revision,h.core.world.discovery.revision,v.dialog.kind,v.surface.hit(at)]
	h.check("lost preview and hits",true,v.dialog.kind=="missing" and not v.destinations.preview().ok and not _can_find(v,HIDDEN) and not v.surface.hit(at).any(func(row):return row.id==HIDDEN))
	if not h.result().ok: return false
	await press(h,KEY_ESCAPE)
	if not await _close(h,KEY_M): return false
	# Live profile. Let the real calendar discharge the only timed mark.
	h.shell.windows.no_ui_pause = true
	await press(h,KEY_M)
	if v.dialog.kind=="repair": await press(h,KEY_ENTER)
	var before: int = h.core.calendar.committed_ms(v.scope)
	h.check("live mark present",true,h.core.gates.simulation() and grant(h,HIDDEN,"brief") and v.destinations.choose(HIDDEN,"pin").ok)
	for tick in 40:
		await h.frames(1)
		if not h.core.world.discovery.exact(v.scope,HIDDEN): break
	await _present(h)
	h.check("clock expires a mark during live browsing",true,h.core.calendar.committed_ms(v.scope)>=before+100 and not _can_find(v,HIDDEN) and not v.destinations.preview().ok)
	h.check("withdraw remaining partial",true,grant(h,HIDDEN,"rumor",true))
	await press(h,KEY_M)
	h.shell.windows.no_ui_pause = false
	return h.result().ok
