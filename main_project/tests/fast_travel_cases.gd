extends RefCounted
const Route = preload("res://scripts/time/travel_route.gd")
const Policy = preload("res://scripts/data/travel_policy.gd")
const Fare = preload("res://scripts/econ/travel_fare.gd")
const Map = preload("res://tests/map_cases.gd")
const HOME := Map.SITE
const AWAY := Map.BURG
const WALK := {"cautious":true,"inn":true}
var map := Map.new()
var towns := preload("res://tests/settlement_cases.gd").new()

func indoor_preview(h) -> bool:
	var v: Control = h.shell.place_map
	var travel: RefCounted = h.core.travel
	var before := map._effects(h)
	var serial: int = travel._serial
	h.check("indoor preview refuses quote",true,v.dialog.kind=="preview" and v.dialog.token=={"ok":false,"reason":"indoors"} and v.dialog.trip.modal=="indoors" and v.dialog.trip.pane.is_visible_in_tree() and v.dialog.trip.pane.get_child(0).get_child(0).get_child(0).text==v.text.travel_indoors and travel._draft.is_empty())
	if not h.result().ok: return false
	await map.press(h,KEY_ENTER)
	await map.press(h,KEY_B)
	h.check("Begin displays refusal",true,v.dialog.trip.modal=="indoors" and not travel.active() and travel._draft.is_empty() and not travel.begin(v.destinations,serial,true).ok)
	await map.capture(h,"indoor-begin")
	await map.press(h,KEY_ESCAPE)
	h.check("no draft, debit, RNG, relocation or discovery",true,v.dialog.trip.modal=="" and before==map._effects(h) and serial==travel._serial)
	return h.result().ok

func quote_and_cancel(h) -> bool:
	var v: Control = h.shell.place_map
	var before := map._effects(h)
	await map.press(h,KEY_F)
	if not is_instance_valid(v.dialog.editor): return false
	v.dialog.editor.text = "Burgley"
	await map.press(h,KEY_ENTER)
	if v.dialog.kind=="choices": await map.press(h,KEY_ENTER)
	if not await map.accept_target(h,true): return false
	h.observations.outdoor_quote = v.dialog.token.duplicate()
	h.check("outdoor intercell quote",true,v.dialog.kind=="preview" and v.dialog.token.get("site")==AWAY and v.dialog.token.minutes>0 and not h.core.travel._draft.is_empty())
	if not h.result().ok: return false
	await map.capture(h,"outdoor-quote")
	await map.press(h,KEY_ESCAPE)
	h.check("cancel releases quote without travel",true,v.active() and h.core.travel._draft.is_empty() and not v.destinations.preview().ok and before==map._effects(h))
	return h.result().ok
class LostAcknowledgment extends Fare:
	var attempts := 0
	func complete(owner: Object, outcome: Dictionary) -> Dictionary:
		attempts += 1
		var response := super.complete(owner,outcome)
		return {"ok":false} if attempts==1 else response

class Boundary:
	var id: String
	var at: int
	var scope: String
	var applied := 0
	var receipt := {}
	func service() -> Dictionary:
		return {"provider":self,"lifetime":"session","ready":true,"calendar_due_work":true,
			"calendar_schedule":{"id":id,"version":1,"after":[],"interacts":[]}}
	func calendar_schedule_current(session: String, version: int) -> bool: return session==scope and version==1
	func calendar_next_due(p: Dictionary) -> Dictionary:
		if applied==0 and p.start<at and at<=p.endpoint: return {"kind":"due","timestamp":at,"occurrence":id,"revision":1}
		return {"kind":"none"}
	func calendar_due_current(_packet: Dictionary) -> Dictionary: return {"kind":"current","revision":1}
	func calendar_apply_due(p: Dictionary) -> Dictionary:
		applied += 1
		receipt = p.duplicate(true)
		receipt.kind = "interrupted" if id=="boundary-a" else "completed"
		return receipt.duplicate(true)
	func calendar_due_outcome(_p: Dictionary) -> Dictionary: return receipt.duplicate(true)
	func calendar_release_due(_p: Dictionary) -> Dictionary:
		receipt = {}
		return {"ok":true}

var providers := []
func _interrupt(c: RefCounted, start: int) -> bool:
	var queue: RefCounted = c.calendar.scheduler
	var all := []
	for entry: Dictionary in queue.bindings.values():
		all.append({"provider":entry.provider.get_ref(),"lifetime":"session","ready":true,"calendar_due_work":true,"calendar_schedule":entry.declaration})
	for id in ["boundary-a","boundary-b","boundary-c"]:
		var due := Boundary.new()
		due.scope = c.gates.session
		due.at = start+1800000+int(id=="boundary-c")
		due.id = id
		providers.append(due)
		all.append(due.service())
	queue.budget = 3
	return queue.bind(all).ok

var events := []
var finished := []
var obstacles := {}
var registry: RefCounted

const Mods = preload("res://tests/ph_crossing_mods.gd")
const LOCAL_WARNING := "Road fever may worsen. Continue?"
static func _policy(travel: Dictionary) -> Dictionary:
	return Mods.envelope(Mods.DOMAIN,"packs/ph","patch",[{"id":"entrance","value":{"travel":travel}}])

static func _marker(x: int) -> Dictionary:
	var marker := {"id":"garden-road","position":[x,0.91,-58.575],"yaw":-90}
	return Mods.envelope(Mods.DOMAIN,"packs/classic","patch",[{"id":"gothway","value":{"markers":[marker]}}])

var timing: RefCounted
var clue := 0

static func install(h) -> bool:
	if h.stage.begins_with("town-fast-quest"):
		if not load("res://tests/quest_play_cases.gd").install(h): return false
		if not FileAccess.file_exists(h.sandbox.path_join("standing")) or h.stage.ends_with("-stop"): return true
		# Both exact organizations, with supported authored initiations.
		var policy := preload("res://scripts/data/faction_guild_policy.gd")
		var edits := []
		for id in [42,108]:
			var record := {}
			policy.apply(record,id,"packs/dfu")
			record.fact_v1.guild.rules.recruit.quest = "packs/lantern.pack#child"
			edits.append({"id":"faction-"+str(id),"value":record})
		return Mods._put(h.host.controller.mods.root.path_join("Overrides/oaths.json"),Mods.envelope(policy.Catalog.DOMAIN,"packs/dfu","patch",edits))
	if h.travel_review=="forecast":
		var settings := {"trip_sun_warning":true,"trip_progress":true}
		return Mods._put(h.host.controller.mods.root.path_join("Overrides/forecast.json"),Mods.envelope("loc.automap","profiles","patch",[{"id":"default","value":{"places":settings}}]))
	if h.stage not in ["town-fast-mod","town-fast-mod-read","town-fast-invalid"] and h.travel_review not in ["installed","loose"]: return true
	var mods: RefCounted = h.host.controller.mods
	var root: String = mods.root.path_join("Mods/Roads")
	var config := {"manifest_version":1,"id":"roads","version":"1.0.0","name":"Roads",
		"capabilities":["data.dungeon-crossing-v1","data.automap-profile-v1"],
		"content":["roads.json","garden.json","messages.json"]}
	var rules := {"foot":200,"inn":7,"wait":850,"recovery":["health","fatigue"],"weather":{"Woodlands":{"winter":{"Snow":1}}}}
	var style := {"trip_keys":{"begin":KEY_G},"trip_details":true,"trip_sun_warning":true,"trip_tick_ms":80,
		"trip":{"begin":[221,97,49,11]},"translations":{"default":{"warning":LOCAL_WARNING}}}
	if h.travel_review.is_empty(): style.trip_progress = true
	if h.stage=="town-fast-invalid":
		# A required panorama fails after a different provider edited the
		# same host. Recovery must leave both providers' valid patches.
		config.content.append("bad-art.json")
		var bad := {"atmosphere":{"Rain":{"image":{"provider":"roads","key":"absent"}}}}
		if not Mods._put(root.path_join("bad-art.json"),_policy(bad)): return false
	if not Mods._put(root.path_join("mod.json"),config): return false
	if not Mods._put(root.path_join("roads.json"),_policy(rules)): return false
	if not Mods._put(root.path_join("garden.json"),_marker(407)): return false
	if not Mods._put(root.path_join("messages.json"),Mods.envelope("loc.automap","profiles","patch",[{"id":"default","value":{"places":style}}])): return false
	var overrides: String = mods.root.path_join("Overrides")
	if h.travel_review=="loose":
		var later := {"trip_keys":{"begin":KEY_H},"trip_progress":true,"trip_tick_ms":0,
			"translations":{"default":{"preparing":"Entering Burgley..."}}}
		if not Mods._put(overrides.path_join("display.json"),Mods.envelope("loc.automap","profiles","patch",[{"id":"default","value":{"places":later}}])): return false
	if not Mods._put(overrides.path_join("night.json"),_policy({"inn":9})): return false
	if h.stage=="town-fast-invalid":
		if not Mods._put(overrides.path_join("z-bad-count.json"),Mods.envelope("loc.automap","profiles","patch",[{"id":"default","value":{"places":{"trip_tick_ms":-1}}}])): return false
		if not Mods._put(overrides.path_join("z-sky.json"),_policy({"atmosphere":{"Sunny":{"stars":false}}})): return false
		if not Mods._put(overrides.path_join("z-bad-rate.json"),_policy({"foot":-2})): return false
		if not Mods._put(overrides.path_join("z-bad-site.json"),_policy({"closed":["packs/classic#place-99999"]})): return false
		if not Mods._put(overrides.path_join("z-bad-street.json"),_marker(999)): return false
	return Mods._enable(mods,"roads")

func _grid(p: Vector2i) -> Dictionary:
	if p.x<0 or p.y<0 or p.x>=8 or p.y>=8: return {"ok":false,"kind":"out_of_bounds"}
	if obstacles.get(p)=="missing": return {"ok":false}
	return {"ok":true,"category":obstacles.get(p,"Desert"),"region":"west" if p.x<2 else "east"}

func _stock(p: Vector2i) -> Dictionary:
	return registry.point_query("geography.inputs",{"op":"travel","pixel":[p.x,p.y]})

func _path(x: int,y: int,options := WALK) -> Dictionary:
	return Route.calculate({"id":"a","pixel":Vector2i.ZERO},{"id":"b","pixel":Vector2i(x,y)},options,Policy.STOCK,_grid,1)

func routes(h) -> void:
	preload("res://tests/climate_cases.gd").run(h)
	registry = h.host.controller.providers.definitions
	var policy: Dictionary = registry.point_query("world.arrivals",{"op":"travel","host":"packs/ph#exterior"})
	h.check("host policy ready",true,policy.ok)
	if not policy.ok: return
	var sheet: Dictionary = h.host.controller.providers.automap_art.sheet("travel")
	h.check("DFU stock TRAV0I04",true,sheet.ok and sheet.texture.get_size()==Vector2(223,96))
	for p in [Vector2i(109,159),Vector2i(110,159),Vector2i(111,159)]:
		var sample := _stock(p)
		h.observations[str(p)] = sample
		h.check("dry travel cell "+str(p),true,sample.ok and sample.category!="Ocean")
	for id in [HOME,AWAY]:
		var site: Dictionary = registry.point_query("world.arrivals",{"op":"area","site":id,"host":"packs/ph#exterior"})
		h.check("real approaches "+id,true,site.ok and not site.area.markers.is_empty())
		if site.ok: h.observations[id] = [site.area.pixel,site.area.markers]
	if not h.result().ok: return
	for p in [Vector2i(3,3),Vector2i(3,0),Vector2i(0,3)]:
		var route := _path(p.x,p.y)
		h.check("destination included "+str(p),true,route.ok and route.segments.size()==3 and route.segments.back().pixel==p and route.minutes==324)
	var local := _path(0,0)
	h.check("same-pixel identities",true,local.ok and local.minutes==0 and local.origin.id!=local.destination.id)
	for i in range(1,4): obstacles[Vector2i(i,0)] = "Woodlands"
	var odd := _path(3,0,{"inn":false,"cautious":false})
	h.check("cumulative rounding",[60,61,60],odd.segments.map(func(v):return v.minutes))
	h.check("political boundary",["west","east","east"],odd.segments.map(func(v):return v.region))
	var custom := Policy.merge(Policy.STOCK,{"rounding":"ceil"})
	h.check("validated alternate rounding",true,Policy.validate(custom).is_empty() and not Policy.validate({"rounding":"wrong"}).is_empty())
	var raised := Route.calculate(odd.origin,odd.destination,odd.options,custom,_grid,1)
	# Ceiling at each division gives a 105 minute land step, then 124 camping.
	h.check("alternate deterministic segments",true,raised.minutes==186 and raised.segments.map(func(v):return v.minutes)==[62,62,62])
	obstacles.clear()
	obstacles[Vector2i(1,0)] = "Ocean"
	var detour := _path(2,0)
	h.check("coastal detour stable",true,detour.ok and detour.detour and detour==_path(2,0) and detour.minutes==432)
	h.observations.detour = detour
	var sea := _path(2,0,WALK.merged({"ship":true}))
	h.check("authored ship assumptions",true,sea.ok and sea.sea==51 and sea.ocean_samples==1)
	obstacles[Vector2i(0,1)] = "Ocean"
	h.check("sealed inland start","no_path",_path(2,0).reason)
	obstacles[Vector2i(1,0)] = "missing"
	h.check("missing data","missing",_path(2,0).reason)
	obstacles.clear()
	var rates := {"Desert":108,"Desert2":108,"Mountain":116,"Rainforest":124,"Swamp":124,"Subtropical":112,"MountainWoods":104,"Woodlands":104,"HauntedWoodlands":104}
	for name_: String in rates:
		obstacles[Vector2i(1,0)] = name_
		var minutes: int = rates[name_]
		h.check("one step "+name_,minutes,_path(1,0).minutes)
	obstacles.clear()
	h.check("horse precedes cart",54,_path(1,0,WALK.merged({"horse":true,"cart":true})).minutes)
	h.check("cart",80,_path(1,0,WALK.merged({"cart":true})).minutes)
	var checkpoint = preload("res://scripts/char/skill_advancement.gd")
	h.check("exactly six hours",false,checkpoint.checkpoint_due("vanilla-ranked-v1",21600000,360))
	h.check("one millisecond later",true,checkpoint.checkpoint_due("vanilla-ranked-v1",21600001,360))
	h.check("live does not double check",false,checkpoint.checkpoint_due("live",21600001,360))
	var passives = preload("res://scripts/magic/career_passives.gd")
	for instant in [21599999,21600000,64799999,64800000]:
		var exposure: Dictionary = passives.exposure(instant,{"outside":true,"holy":false,"prison":false,"dungeon":false},{"dawn_hour":6,"dusk_hour":18})
		h.check("daylight "+str(instant),instant>=21600000 and instant<64800000,exposure.sun)
	h.check("no regeneration class",true,preload("res://scripts/char/rest_recovery.gd").recovery_traits({},{"ability_spell_points":8}).no_magicka)
	var land := [{"region":"west","minutes":1440,"mode":"land"}]
	h.check("one day",5,Fare.price(land,true,5).gold)
	land.append({"region":"east","minutes":1,"mode":"land"})
	h.check("one day and one minute",10,Fare.price(land,true,5).gold)
	h.check("waiver at join",5,Fare.price(land,true,5,{"east":true}).gold)
	h.check("camp",0,Fare.price(land,false,5).gold)
	h.check("free",0,Fare.price(land,true,0).gold)
	var slow := Fare.price([{"mode":"land","minutes":144000001,"region":"west"}],true,7)
	h.check("aggregated slots",true,slow.slots==100001 and slow.gold==700007)
	var long_path := Route.calculate({"id":"a","pixel":Vector2i.ZERO},{"id":"b","pixel":Vector2i(8300,0)},WALK,policy.policy,func(_p):return {"ok":true,"category":"Woodlands","region":"r"},1)
	h.check("bounded search gives no false impossibility",true,long_path.reason=="incomplete" and long_path.visited==8192)
	for length in [2,400]:
		var start := Time.get_ticks_usec()
		var result := Route.calculate({"id":"a","pixel":Vector2i.ZERO},{"id":"b","pixel":Vector2i(length,0)},WALK,policy.policy,func(_p):return {"ok":true,"category":"Woodlands","region":"r"},1)
		h.observations["grid_"+str(length)] = [Time.get_ticks_usec()-start,result.visited,result.minutes]
		h.check("linear samples "+str(length),length,result.visited)

static func carried(c: RefCounted) -> Dictionary:
	var payer: Dictionary = c.interactions.player_inventory_context(c.gates.session,c.player_actor)
	if not payer.ok: return {}
	var context: Dictionary = payer.context
	var owner: Object = payer.requester.get_ref()
	var measure: Dictionary = c.items.capacity.projection(owner,context,context.inventory)
	var wallet: Dictionary = preload("res://scripts/ui/inventory_currency.gd").snapshot_context(c,owner,context)
	if not measure.ok or not wallet.ok: return {}
	return {"load":measure.load,"coins":wallet.quantity}

static func facts(h) -> Dictionary:
	var c: RefCounted = h.core
	var coins := {}
	for row: Dictionary in c.items._possessions.values():
		if row.has("money"): coins[c.items._id_key(row.id)] = [row.profile,row.quantity,row.revision,row.custody.duplicate(true)]
	return {"weather":c.world._state.weather.duplicate(true),"coins":coins,"fraction":c.calendar.query().fraction,
		"progression":c.actors._actors[c.player_actor].record.progression.duplicate(true),"conditions":c.conditions._states.duplicate(true)}

static func funds(c: RefCounted) -> int:
	return c.travel.fare.terms(c.gates.session,c.player_actor,{"ok":true,"gold":0}).get("funds",-1)

func outside(h, loaded: bool) -> void:
	var terrain := preload("res://tests/terrain_play_cases.gd").new()
	var w: RefCounted = h.core.world
	h.observations.placements = []
	if not await terrain._settle(h): return
	if not loaded:
		var a: Dictionary = w.residency.site(HOME).area
		var x: float = a.center[0]+318.6
		if not await terrain._place(h,x,430,180): return
		if not await terrain._place(h,x,a.center[2]-58.575,-90): return
	if h.stage in ["town-fast-day","town-fast-retry"]:
		if not await towns._settle_streets(h,"source_street"): return
		if h.stage=="town-fast-day" and not await _home_shop(h,false): return
		var crowd := preload("res://tests/civilian_cases.gd").new()
		if not crowd._bind(h): return
		providers.append(crowd.provider)
		var npc: RefCounted = h.core.civilians
		for i in 140:
			if npc.actors.size()>=3: break
			await h.frames(1)
		h.check("occupied departure",true,npc.town==HOME and npc.actors.size()>=3)
		if not h.result().ok: return
		var victim: Dictionary = npc.actors.values()[0].token
		h.check("vacancy before preview",true,crowd.provider.commit(npc,victim,"death").get("actor")==victim.actor and npc.vacancies=={HOME:1})
		if not h.result().ok: return
		if h.stage=="town-fast-day":
			# The two 121-minute journeys fit before dusk. Use an actual
			# outward trip so the second trip also proves visit release.
			if not await map._open(h,KEY_M,"world"): return
			var menu: Control = h.shell.place_map
			menu.select_place(AWAY,"picker")
			await h.frames(3)
			h.check("early outward trip",true,menu.dialog.kind=="preview" and menu.dialog.token.get("ok",false))
			if not h.result().ok: return
			await map.press(h,KEY_S)
			await map.press(h,KEY_N)
			h.check("outward camp",true,menu.dialog.token.minutes==121 and menu.dialog.token.gold==0 and npc.vacancies=={HOME:1})
			if not h.result().ok: return
			await map.press(h,KEY_B)
			if not await map.await_departure(h): return
			for i in 540:
				if not h.core.travel.active() or h.core.travel.failed(): break
				await h.frames(1)
			h.observations.burgley_start = [h.core.travel.projection(),w.presence(w._scope),npc.vacancies.duplicate()]
			h.check("committed departure retains reservation",true,npc.town==AWAY and npc.vacancies=={HOME:1} and not h.core.travel.active())
			if not h.result().ok: return
			loaded = true
	if not await terrain._settle(h) or not await towns._settle_streets(h,"origin_street"): return
	var place := AWAY if loaded else HOME
	var target := HOME if loaded else AWAY
	if loaded and h.stage=="town-fast-reader" and not await _shop(h): return
	h.observations.departure = [w.spatial.context(w._scope),facts(h),h.core.calendar.query(),h.core.climate.view,h.core.gates._holds.duplicate(true)]
	h.check("actual street",place,w.presence(w._scope).town)
	h.check("known destination",true,w.discovery.exact(w._scope,target))
	if h.travel_review in ["play","cost","installed","loose"]:
		h.check("created traveler funded",true,funds(h.core)>=5)
		if h.result().ok: await load("res://tests/travel_review.gd").new().run(h,self)
		return
	h.check("real player tender",145 if loaded and h.stage=="town-fast-reader" else (150 if not loaded or h.stage=="town-fast-day" else 141),funds(h.core))
	h.check("activity binding",true,h.core.calendar._activities.has("fast-travel"))
	if not h.result().ok: return
	if h.stage.begins_with("town-fast-quest"):
		if FileAccess.file_exists(h.sandbox.path_join("standing")):
			var clock: RefCounted = h.core.calendar
			var standing: RefCounted = h.core.factions
			var lead := 2400000 if h.stage.ends_with("-stop") else 600000
			var setup_clock := preload("res://tests/placed_cases.gd").new()
			var threshold: int = standing.normalization-lead+600000
			if not setup_clock._advance(h,threshold-259200000-clock.committed_ms(w._scope),"deed-time"): return
			var contacts: RefCounted = standing.membership.recruitment
			for i in 13:
				var packet := {"session":w._scope,"actor":h.core.player_actor,"character":h.core.saves.current_character(),"sequence":i+1,"deed":"theft" if i<10 else "civilian-murder","outcome":"success","committed":true}
				h.check("committed crime "+str(i),true,contacts.deed(h.core.provider,packet).ok)
			if not h.result().ok: return
			if not setup_clock._advance(h,threshold-600000-clock.committed_ms(w._scope),"travel-standing"): return
			h.observations.travel_boundary = standing.normalization
			h.observations.power_boundary = standing.politics.drift
			h.check("both due at ten minutes",true,contacts.records.size()==2 and contacts.next_ms==threshold)
			h.check("chapter before departure",-1,standing.standing(w._scope,"packs/lantern.pack#chapter").get("value"))
			if not h.result().ok: return
		timing = load("res://tests/quest_time_cases.gd").new()
		if not timing.start_activity(h): return
		if FileAccess.file_exists(h.sandbox.path_join("quest-sites")):
			var setup := preload("res://tests/quest_execution_cases.gd")
			var r: RefCounted = h.core.quests
			var request := setup.request(h.core,2,setup.PACK+"clue","",0)
			request.mode = "scheduled"
			h.check("no inferred settlement","missing_origin",r.start(h.core.provider,request).kind)
			request.settlement = HOME
			h.check("previously unknown",true,not w.discovery.exact(w._scope,setup.PACK+"secret") and not w.discovery.exact(w._scope,setup.PACK+"words"))
			var initial: int = w.discovery.revision
			h.check("queued no knowledge",true,r.start(h.core.provider,request).kind=="queued" and w.discovery.revision==initial)
			if not h.result().ok: return
			var image: Dictionary = r.snapshot()
			h.check("pending origin retained",true,not image.is_empty() and r.restore(h.core.provider,w._scope,image))
			await h.frames(10)
			clue = r.start(h.core.provider,request).get("instance",0)
			h.check("real bound route",true,clue==2 and r.acknowledge(h.core.provider,w._scope,2) and r.view(clue).sites.road.site==target)
			if clue==2:
				h.check("Clue retains its first entry and all later updates",["1","2","3","4","5"],r.view(clue).journal)
			if not h.result().ok: return
			for id in ["words","rumor","secret"]:
				var result: Dictionary = w.discovery.site(w._scope,"packs/lantern.pack#"+id)
				h.check("clue "+id,{"words":"none","rumor":"partial","secret":"exact"}[id],result.get("precision"))
				if id!="secret": h.check("no exact player data "+id,true,not result.has("name") and not result.has("pixel"))
			if not h.result().ok: return
	if h.stage=="town-fast-live":
		h.shell.windows.no_ui_pause = true
		await map.press(h,KEY_M)
		h.check("live World Map",true,h.shell.place_map.active() and h.core.gates.simulation())
		if not h.result().ok or not await map.current_region(h): return
	elif not await map._open(h,KEY_M,"world"): return
	var v: Control = h.shell.place_map
	if clue:
		var hits: Array = v.destinations.search("Lantern Couriers").rows
		h.check("exact ranks first among fuzzy matches",true,not hits.is_empty() and hits.front().id=="packs/lantern.pack#fading" and hits[1].id=="packs/lantern.pack#secret")
		h.check("Find sees both exact twins only",["packs/lantern.pack#fading","packs/lantern.pack#secret"],hits.filter(func(row):return row.id.begins_with("packs/lantern.pack#")).map(func(row):return row.id))
		h.check("preview cannot select partial",false,v.destinations.choose("packs/lantern.pack#rumor","pin").ok)
		if not h.result().ok: return
	if h.stage=="town-fast-retry":
		# Controlled regional dawn at 14:00 and dusk at 15:00. The MAGIC
		# career provider must apply its 12-point hourly pulse at dawn only.
		var passive: RefCounted = h.core.timed_effects.career
		passive._traits.sun = true
		passive._period = 3600000
		h.core.climate.policy = h.core.climate.policy.merged({"schedules":{"default":[14,15,17,8]}},true)
		h.check("controlled dawn",true,h.core.climate.establish(w._scope) and not h.core.climate.view.daylight and passive.refresh_environment().ok)
	if h.stage in ["town-fast-mod","town-fast-retry","town-fast-reader","town-fast-interrupt"]:
		h.check("controlled deficits through CHAR",true,h.shell.ground.retry_activity().ok and _drain(h.core,"health") and _drain(h.core,"magicka"))
		if not h.result().ok: return
	await map.press(h,KEY_F)
	if v.dialog.editor==null:
		h.check("Find",true,false)
		return
	v.dialog.editor.text = "Gothway Garden" if loaded else "Burgley"
	await map.press(h,KEY_ENTER)
	if v.dialog.kind=="choices":
		var index: int = v.dialog.rows.map(func(row):return row.id).find(target)
		h.observations.choices = [v.dialog.rows.size(),index]
		if index>=0 and index<v.dialog.entries.size(): v.dialog.entries[index].grab_focus()
		await map.press(h,KEY_ENTER)
	if not await map.accept_target(h): return
	if not h.core.travel._draft.is_empty():
		h.observations.visited = h.core.travel._draft.terms.route.visited
	h.observations.selected = v.destinations.preview().get("destination",{})
	h.check("exact selected",target,v.destinations.preview().get("site",""))
	var host: Dictionary = w.spatial._route
	if not loaded:
		var arch: Dictionary = w.crossing.travel_plan(host.site,[int(host.pixel[0]),int(host.pixel[1])])
		var door: Dictionary = w._assembly().traversal_binding(w._ticket,host.doorway)
		h.observations.arch = [arch,host.pixel,door.get("ok"),door.get("layout_position"),door.get("route",{}).get("version"),host.version]
		h.check("validated host arch for PH",true,arch.ok and arch.targets[0].marker==host.doorway)
	var approach: Dictionary = w.residency.site(target)
	var marker: Vector3 = w.crossing.Frame.vector(approach.area.markers[0].position)
	h.observations.approach = [w.crossing.busy(),w.crossing._permitted(),w.playability_failure(w._scope),w.residency.waiting(),marker,w.crossing.Routes.exterior_point(w.spatial._route,marker),w.crossing.Frame.origin_bounded(marker)]
	h.observations.setup = [v.dialog.kind,v.dialog.token,h.core.gates._holds.duplicate(true),w.crossing.travel_plan(target,approach.area.pixel)]
	if h.stage=="town-fast-live":
		var ground: RefCounted = h.shell.ground
		h.observations.motion = [ground.frame_ready(),ground.travel_preview_ready(w._scope),ground.crossing_ready(w._scope),ground._pending.is_empty(),ground._must_settle,w.crossing._settled(w._scope,true),h.core.placement.air.airborne]
	h.check("checked quote",true,v.dialog.kind=="preview" and v.dialog.token.get("ok",false))
	await map.capture(h,"quote")
	if not h.result().ok or h.stage=="town-fast-setup":
		if v.active(): v.close()
		return
	if clue:
		var before := funds(h.core)
		await map.press(h,KEY_E)
		h.check("cancel quote leaves objective pending",true,not h.core.travel.active() and h.core.travel._draft.is_empty() and funds(h.core)==before and h.core.quests.view(clue).tasks.arrive.run==0)
		if not h.result().ok: return
		v.select_place(target,"picker")
		h.check("unchanged destination on reselection",true,v.dialog.kind=="preview" and v.dialog.token.get("site")==target)
		if not h.result().ok: return
	if h.stage=="town-fast-live" and h.result().ok:
		var opened: int = h.core.travel._draft.terms.start
		await h.frames(8)
		h.check("ordinary clock runs while reading",true,h.core.calendar.committed_ms(w._scope)>opened)
	if h.stage=="town-fast-arch":
		await map.press(h,KEY_E)
		v.select_place(host.site,"picker")
		h.observations.home_quote = v.dialog.token
		h.check("known Privateer's Hold",true,v.dialog.kind=="preview" and v.dialog.token.get("ok",false) and v.dialog.token.site==host.site)
		if h.result().ok: await _ride(h,v,host.site,false)
		return
	if h.stage=="town-fast-payment":
		var m: RefCounted = h.core.factions.membership
		var order := "packs/dfu#faction-368"
		var balance := funds(h.core)
		m._commit(m.qualify(w._scope,order),4,"joined")
		await map.press(h,KEY_B)
		var panel: Control = v.dialog.trip
		h.check("new eligibility requires consent",true,panel.modal=="changed" and v.dialog.token.gold==0 and v.dialog.token.waived==1 and funds(h.core)==balance)
		if not h.result().ok: return
		await map.press(h,KEY_ENTER)
		h.observations.free = [v.dialog.token,panel.labels[1].text]
		h.check("waiver updates visible total",true,panel.details==null and panel.labels[1].text=="0" and v.dialog.token.waived==1)
		await map.capture(h,"waiver")
		await map.press(h,KEY_N)
		h.check("camp no credit",true,v.dialog.token.gold==0 and v.dialog.token.waived==0)
		await map.press(h,KEY_N)
		m._commit(m.qualify(w._scope,order),-1,"resigned")
		await map.press(h,KEY_B)
		h.check("waiver lost before Begin",true,panel.modal=="changed" and v.dialog.token.gold==5 and funds(h.core)==balance)
		await map.press(h,KEY_ENTER)
		if not h.result().ok: return
	if h.stage=="town-fast-quote":
		await _refusals(h,v)
		if v.active(): v.close()
		return
	var modified: bool = h.stage.begins_with("town-fast-mod")
	if modified:
		if not loaded:
			var effect := _poison(h,h.core)
			if effect.is_empty(): return
			effect.knowledge = "identified"
			h.core.conditions._publish(h.core.player_actor)
			await map.press(h,KEY_S)
			await map.press(h,KEY_G)
			h.check("translated popup displayed",true,v.dialog.trip.modal=="warning" and v.dialog.trip.pane.get_child(0).get_child(0).get_child(0).text==LOCAL_WARNING)
			if not h.result().ok: return
			await map.capture(h,"localized")
			await map.press(h,KEY_N)
			h.core.conditions._states.erase(h.core.player_actor)
			h.core.conditions._publish(h.core.player_actor)
			await map.press(h,KEY_S)
		h.check("installed speed and wait, loose fare",true,v.dialog.token.minutes==1010 and v.dialog.token.wait==850 and v.dialog.token.gold==9)
		h.check("retained resolved weather","Snow",h.core.climate.view.weather)
		h.check("travel shortcut",KEY_G,int(v.settings.trip_keys.begin))
		await map.press(h,KEY_B)
		h.check("replaced shortcut cannot confirm",true,v.active() and not h.core.travel.active())
		if not h.result().ok: return
	if loaded:
		if h.stage!="town-fast-day":
			await map.press(h,KEY_S)
			await map.press(h,KEY_N)
		else:
			h.check("outward options retained",true,v.dialog.token.gold==0 and v.dialog.token.minutes==121)
		await map.capture(h,"camp")
		h.check("free reckless camp",true,v.dialog.token.ok and v.dialog.token.gold==0 and v.dialog.token.minutes==(943 if modified else 121))
	elif h.stage!="town-fast-mod":
		h.check("paid cautious inn",true,v.dialog.token.gold==5 and v.dialog.token.minutes==208 and v.dialog.token.slots==1)
	if not h.result().ok: return
	await _ride(h,v,target,loaded)

var issued := {}
func vital_operation_current(r: Dictionary) -> bool: return issued==r

func _drain(c: RefCounted, pool: String) -> bool:
	var id := "travel-test"
	var auth: Dictionary = c._validate_vital_bindings([{"owner":"MAGIC","lifetime":"session","vital_intake":id,"provider":self}])
	if not auth.ok: return false
	c._vital_bindings.merge(auth.bindings)
	var v: Dictionary = c.actors.vital_projection(c.gates.session,c.player_actor)
	issued = {"schema":"vital-intake-v1","session":v.session,"actor":v.actor,"caller":id,"operation":id+"-"+pool,
		"content":v.content,"revision":v.revision,"action":"drain","pool":pool,"unit":"points","amount":3,
		"attribution":{"source":id,"cause":"controlled-drain","component":pool}}
	var intake: Dictionary = c.actors.vital_intake(self,issued)
	if intake.ok: c.actors.acknowledge_vital(self,issued)
	if intake.ok: c.actors.release_vital(self,issued)
	c._vital_bindings.erase(get_instance_id())
	issued = {}
	return intake.ok and intake.applied==3

func _poison(h, c: RefCounted) -> Dictionary:
	var illness: RefCounted = c.conditions
	var model: Dictionary = illness.model("inflict-poison-nux-vomica")
	h.check("real poison profile",true,model.ok)
	if not model.ok: return {}
	var profile: String = model.value.candidates[0].profile
	var actor: String = c.player_actor
	# DEV-only waiting onset. MAGIC owns the resulting knowledge projection.
	illness._application = {"operation":"fast-poison","phase":"create","model":model.value,"actor":actor,"profile":profile,"profile_model":model.value.profiles[profile],
		"source":{"kind":"spell","caster":actor,"spell":"test","cast":"near","effect":"inflict-poison-nux-vomica"},"onset":1,"remaining":2}
	var created: Dictionary = illness._apply()
	h.check("waiting condition",true,created.ok and illness.release("fast-poison").ok)
	if not h.result().ok: return {}
	return illness._states[actor].values()[0]

func _countdown(h, v: Control) -> bool:
	var c: RefCounted = h.core
	var panel: Control = v.dialog.trip
	var original: Dictionary = c.climate.policy
	var start := [funds(c),c.calendar.query().timestamp,c.placement.placement_serial(),c.travel.fare.revision]
	h.check("only classic controls",true,panel.details==null and panel.scroll==null and v.dialog.entries.size()==8 and panel.labels.map(func(l):return l.text)==["150","5","1"])
	c.climate.policy = original.merged({"wait":2880-208},true)
	await map.press(h,KEY_S)
	await map.press(h,KEY_S)
	h.check("exact days",true,v.dialog.token.minutes==2880 and panel.labels[2].text=="2")
	if not h.result().ok: return false
	var revision: int = v.dialog.token.revision
	var cues: int = v.providers.creation_art.click_submissions
	for key in [KEY_B,KEY_B,KEY_N,KEY_S]:
		h.key(key,true)
		h.key(key,false)
	h.check("one accepted action",true,panel.counting() and not c.travel.active() and revision==v.dialog.token.revision and v.trip_options==WALK)
	if h.rendered: h.check("no duplicate cue",cues+1,v.providers.creation_art.click_submissions)
	if not h.result().ok: return false
	# Controlled real-clock boundaries, without driving an owner update.
	var at := Time.get_ticks_usec()
	panel.tick(at)
	panel.tick(at+50000)
	h.check("strict cadence","1",panel.labels[2].text)
	var hold: int = c.gates.acquire("countdown-test",v.scope,["simulation"])
	panel.tick(at+50001)
	await h.frames(3)
	h.check("independent pause","1",panel.labels[2].text)
	c.gates.release(hold,"countdown-test")
	panel.tick(at+50001)
	h.check("visible zero before handoff",true,panel.labels[2].text=="0" and not c.travel.active())
	if not h.result().ok: return false
	c.climate.policy = original.merged({"wait":2880-209},true)
	await h.frames(4)
	h.check("invisible one-minute change requires fresh acceptance",true,panel.modal=="changed" and not panel.counting() and v.dialog.token.minutes==2879 and v.dialog.token.revision!=revision and panel.labels[2].text=="2")
	if not h.result().ok: return false
	await map.press(h,KEY_ENTER)
	c.climate.policy = original.merged({"wait":2881-208},true)
	await map.press(h,KEY_S)
	await map.press(h,KEY_S)
	h.check("round remainder up","3",panel.labels[2].text)
	h.key(KEY_B,true)
	h.key(KEY_B,false)
	var ticks := []
	var last := "3"
	for i in 90:
		await h.host.get_tree().process_frame
		if not v.active(): break
		if panel.labels[2].text!=last:
			last = panel.labels[2].text
			ticks.append([last,panel._count.next-panel._count.interval])
			if h.rendered: _save_draw(h,"day-"+last)
			if last=="0": break
	h.observations.ticks = ticks
	h.check("paced days",true,ticks.map(func(row):return row[0])==["2","1","0"] and ticks[1][1]-ticks[0][1]>50000 and ticks[2][1]-ticks[1][1]>50000 and not c.travel.active())
	if not h.result().ok: return false
	h.key(KEY_E,true)
	h.key(KEY_B,true)
	h.key(KEY_B,false)
	await h.frames(3)
	h.check("release pending at zero",true,v.active() and panel.counting() and not c.travel.active())
	h.key(KEY_E,false)
	c.climate.policy = original
	await h.frames(3)
	h.check("cancel at zero releases everything",true,v.dialog.layer.is_empty() and c.travel._draft.is_empty() and not c.travel.active() and start==[funds(c),c.calendar.query().timestamp,c.placement.placement_serial(),c.travel.fare.revision])
	if not h.result().ok: return false
	v.select_place(AWAY,"picker")
	await h.frames(2)
	return h.result().ok

func _save_draw(h, tag: String) -> void:
	var frame: Image = h.host.get_viewport().get_texture().get_image()
	h.check(tag+" saved",true,not frame.is_empty() and frame.save_png(h.sandbox.path_join(tag+".png"))==OK)

func _refusals(h, v: Control) -> void:
	var c: RefCounted = h.core
	var t: RefCounted = c.travel
	var w: RefCounted = c.world
	var panel: Control = v.dialog.trip
	var now: int = c.calendar.query().timestamp
	var beginning := [w.spatial.point(),facts(h).coins]
	var before: Dictionary = v.dialog.token.duplicate()
	var first: Dictionary = t._draft.terms.route
	h.check("resolved stock segments",true,first.segments.map(func(r): return [r.pixel,r.minutes,r.region,r.terrain])==[
		[Vector2i(110,159),104,"packs/classic#region-17","Woodlands"],[Vector2i(111,159),104,"packs/classic#region-17","Woodlands"]])
	var idle := Time.get_ticks_usec()
	await h.frames(18)
	h.observations.map_idle = [Time.get_ticks_usec()-idle,t._serial]
	h.check("no idle quote or automatic departure",true,before==v.dialog.token and not t.active())
	await map.click(h,panel.controls.inn,Vector2.INF,MOUSE_BUTTON_WHEEL_UP)
	h.check("wheel selects free cautious camp",true,v.dialog.token.gold==0 and v.dialog.token.minutes==242)
	await map.click(h,panel.controls.camp,Vector2.INF,MOUSE_BUTTON_WHEEL_DOWN)
	h.check("opposite wheel restores inn",true,v.dialog.token.gold==5 and v.dialog.token.minutes==208)
	if not h.result().ok: return
	if not await _countdown(h,v): return
	panel = v.dialog.trip
	var opts := []
	for code in [KEY_S,KEY_N,KEY_N,KEY_S]:
		var started := Time.get_ticks_usec()
		h.key(code,true)
		opts.append([v.dialog.token.minutes,v.dialog.token.gold,Time.get_ticks_usec()-started])
		h.key(code,false)
		await h.frames(1)
	h.observations.toggles = opts
	h.check("stock terms",[[104,5],[121,0],[104,5],[208,5]],opts.map(func(row):return row.slice(0,2)))
	h.check("superseded revision rejected",false,t.begin(v.destinations,before.revision,true).ok)
	await map.press(h,KEY_T)
	h.check("ship visible but unavailable","ship",panel.modal)
	await map.press(h,KEY_ESCAPE)
	if not h.result().ok: return
	# A controlled current form only exercises the daytime admission gate.
	var actor_record: Dictionary = c.actors._actors[c.player_actor].record
	var previous_form: Variant = actor_record.get("transformation")
	actor_record.transformation = {"vampire":true}
	await map.press(h,KEY_B)
	h.check("daytime vampire block with no forecast",true,panel.modal=="sunlight" and not v.dialog.token.ok and panel.labels[1].text=="-" and not t.active())
	if previous_form==null: actor_record.erase("transformation")
	else: actor_record.transformation = previous_form
	if not h.result().ok: return
	await map.press(h,KEY_ENTER)
	await map.press(h,KEY_B)
	h.check("recovered quote needs fresh Begin",true,panel.modal=="changed" and v.dialog.token.gold==5 and not panel.counting())
	await map.press(h,KEY_ENTER)
	if not h.result().ok: return
	for invalid in [{"trip_details":1},{"trip_progress":"yes"},{"trip_sun_warning":0},{"trip_tick_ms":0.5},{"trip_tick_ms":5001},
			{"trip_details":true,"trip":{"begin":[50,130,48,10]}},{"translations":{"default":{"travelling":"{minutes}"}}}]:
		h.check("invalid presentation "+str(invalid),true,not v.Profile.validate(invalid).is_empty())
	# Controlled live capability/price change between the two checks.
	var original: Dictionary = c.climate.policy
	c.climate.policy = original.merged({"inn":151},true)
	await map.press(h,KEY_B)
	h.check("changed terms require consent",true,panel.modal=="changed" and v.dialog.token.gold==151)
	await map.press(h,KEY_ENTER)
	await map.press(h,KEY_B)
	h.check("funds message","funds",panel.modal)
	await map.capture(h,"funds")
	await map.press(h,KEY_ENTER)
	c.climate.policy = original
	if not h.result().ok: return
	var illness: RefCounted = c.conditions
	var actor: String = c.player_actor
	var effect := _poison(h,c)
	if effect.is_empty(): return
	effect.knowledge = "hidden"
	illness._publish(actor)
	await map.press(h,KEY_S)
	h.check("no hidden warning",false,v.dialog.token.warning)
	effect.knowledge = "identified"
	illness._publish(actor)
	await map.press(h,KEY_B)
	h.check("newly known risk replaces acceptance",true,panel.modal=="changed" and v.dialog.token.warning)
	if not h.result().ok: return
	await map.press(h,KEY_ESCAPE)
	await map.press(h,KEY_B)
	h.check("sickness consent",true,panel.modal=="warning" and v.dialog.entries[0].has_focus())
	await map.capture(h,"warning")
	await map.press(h,KEY_N)
	h.check("decline stays at setup",true,panel.modal.is_empty() and not v.trip_options.cautious)
	illness._states.erase(actor)
	illness._publish(actor)
	await map.press(h,KEY_S)
	h.check("no side effects on decline",true,[w.spatial.point(),facts(h).coins]==beginning and c.calendar.query().timestamp==now and not t.active())
	var actions: RefCounted = h.shell.action_input
	var previous: int = actions.selected_controller
	actions.connection_changed(88,true)
	actions.select_controller(88)
	var focused: Control = v.get_viewport().gui_get_focus_owner()
	await map._pad(h,JOY_BUTTON_X)
	var pad: Control = v.get_viewport().gui_get_focus_owner()
	h.check("controller advances within quote",true,pad!=focused and pad in panel.controls.values() and pad.get_theme_stylebox("focus") is StyleBoxFlat)
	actions.select_controller(previous)
	actions.connection_changed(88,false)
	await map.press(h,KEY_TAB)
	h.check("Tab stays on visible controls",true,v.get_viewport().gui_get_focus_owner() in panel.controls.values())
	if not h.result().ok: return
	var revision: int = v.dialog.token.revision
	var choice: RefCounted = v.destinations
	h.key(KEY_E,true)
	h.check("exit release required","preview",v.dialog.kind)
	h.key(KEY_E,false)
	await h.frames(2)
	h.check("closed stale quote",true,v.active() and v.dialog.layer.is_empty() and not t.begin(choice,revision,true).ok and t._draft.is_empty())
	if not h.result().ok: return
	# Give this otherwise permanently known site a temporary exact grant.
	var d: RefCounted = w.discovery
	var mark: Dictionary = d.site(w._scope,AWAY)
	var source: int = d._exact[AWAY]
	var record: Dictionary = d._record(mark.site)
	record.grants["test/limited"] = {"precision":"exact","until":str(now)}
	d._watch("sites",AWAY,"test/limited",now)
	d._expire(now)
	h.check("surviving exact source",true,d.exact(w._scope,AWAY))
	d._exact.erase(AWAY)
	record = d._record(mark.site)
	record.grants["test/limited"] = {"precision":"exact","until":str(now)}
	d._refresh(AWAY,record.grants)
	d._watch("sites",AWAY,"test/limited",now)
	# Let the map consume the new disclosure generation before pressing B.
	v.refresh()
	v.select_place(AWAY,"search")
	revision = v.dialog.token.revision
	h.key(KEY_B,true)
	h.key(KEY_B,false)
	h.check("accepted before expiry",true,v.dialog.trip.counting() and not t.active())
	d._expire(now)
	h.check("expired grant cannot authorize Begin",true,not t.begin(choice,revision,true).ok and not choice.preview().ok and not t.active())
	await h.frames(3)
	h.check("revocation drops countdown and draft",true,not is_instance_valid(v.dialog.trip) and t._draft.is_empty() and not t.active())
	d._exact[AWAY] = source
	d._changed()
	v.refresh()
	h.check("expiry spends nothing",true,[w.spatial.point(),facts(h).coins]==beginning and c.calendar.query().timestamp==now)

func _home_shop(h, returning: bool) -> bool:
	var people := preload("res://tests/placed_cases.gd").new()
	var w: RefCounted = h.core.world
	if returning:
		for corner in [Vector2(152,848),Vector2(62.6,848),Vector2(62.6,856.625)]:
			if not await towns._leg(h,"home "+str(corner),corner): return false
	h.aim(Vector3(60.8,129.175,856.625)+w.spatial.translation)
	await h.frames(5)
	await map.press(h,KEY_3)
	await towns._clear_feedback(h)
	var info: Dictionary = await map.move._click_entrance(h)
	h.check("home sign","First Class Supply Store",info.get("reason",""))
	if not h.result().ok: return false
	await map.press(h,KEY_2)
	if not await towns._trip(h,map.move,"building"): return false
	await h.frames(8)
	var label := "revisit" if returning else "before"
	if not await people.visit(h,people.CLERK,label): return false
	var shelf: Dictionary = await people._aim_fixture(h,"record-00652")
	h.check("same shop shelf "+label,"record-00652",shelf.get("fixture",{}).get("record"))
	if not h.result().ok: return false
	h.observations[label].shelf = shelf.fixture
	if returning: h.check("same stock source after return",h.observations.before.shelf,shelf.fixture)
	if returning:
		var before: Dictionary = h.observations.before
		var after: Dictionary = h.observations.revisit
		h.check("same actor, name and service after travel",true,before.actor==after.actor and before.people==after.people and before.grab.interaction.service==after.grab.interaction.service and before.target.incarnation!=after.target.incarnation)
		if not h.result().ok: return false
	await towns._leave(h)
	return h.result().ok

func _shop(h) -> bool:
	var w: RefCounted = h.core.world
	var owner: Dictionary = w.residency._jobs.get(AWAY+"/placement-00000",{})
	h.check("stock market active",true,not owner.is_empty() and owner.unit.doors.has(towns.SHOP))
	if not h.result().ok: return false
	if not await map._open(h,KEY_V,"town"): return false
	h.check("local map at arrival",AWAY,h.shell.place_map.model.site)
	await map.capture(h,"local")
	if not await map._close(h,KEY_V): return false
	var door: Dictionary = owner.unit.doors[towns.SHOP].link.exterior
	var target: Vector3 = owner.unit.root.global_position+door.position
	var near: Vector3 = target+door.normal*1.7-w.spatial.translation
	h.check("market approach",true,near.distance_to(Vector3(1612.7,117.175,837.775))<0.02)
	if not h.result().ok: return false
	for turn in [Vector2(1606,862.5),Vector2(1606,837.775),Vector2(near.x,near.z)]:
		if not await towns._leg(h,"walk"+str(turn),turn): return false
	h.aim(target)
	await h.frames(6)
	h.check("walked to market",towns.SHOP,h.core.interactions.target().get("target",{}).get("id",""))
	if not h.result().ok: return false
	await map.press(h,KEY_3)
	await h.frames(68)
	var info: Dictionary = await map.move._click_entrance(h)
	h.observations.info = info
	h.check("published market name",towns._preview(w._assembly().registry,owner.unit.definition.buildings[10]),info.get("reason",""))
	await map.capture(h,"info")
	if not h.result().ok: return false
	var sky: Dictionary = w._state.weather.duplicate(true)
	await map.press(h,KEY_2)
	if not await towns._trip(h,map.move,"building"): return false
	await h.frames(8)
	if not await load("res://tests/placed_cases.gd").new().visit(h,"record-00602","market"): return false
	var link: Dictionary = w._assembly().building_link(w._ticket,towns.SHOP)
	h.check("market return",true,not link.is_empty())
	if not h.result().ok: return false
	h.aim(link.exit.position)
	await h.frames(5)
	await map.capture(h,"inside")
	if not await towns._trip(h,map.move,"exterior"): return false
	await h.frames(8)
	h.check("same street and climate",true,w.presence(w._scope).town==AWAY and w._state.weather.groups==sky.groups and h.core.climate.view.weather==sky.id)
	return h.result().ok

func _ride(h, v: Control, target: String, loaded: bool) -> void:
	var c: RefCounted = h.core
	var w: RefCounted = c.world
	var t: RefCounted = c.travel
	var q: Dictionary = v.dialog.token
	var interruption: String = v.text.interrupted
	var before := facts(h)
	var balance := funds(c)
	var inventory := carried(c)
	h.check("inventory and ECON agree",balance,inventory.get("coins"))
	if not h.result().ok: return
	var now: int = c.calendar.committed_ms(w._scope)
	var source_people: Dictionary = c.civilians.persistence.snapshot()
	var depart := func(e):
		events.append(e)
		if h.stage=="town-fast-live":
			h.observations.live_handoff = [e.start,c.calendar.query().fraction]
	var finish := func(e):
		finished.append([e,facts(h),c.calendar.committed_ms(w._scope),w.spatial.point(),c.actors.vital_projection(w._scope,c.player_actor)])
		if h.observations.has("travel_boundary"):
			var invitations: RefCounted = c.factions.membership.recruitment
			h.check("gate still held before arrival release",true,not c.gates.simulation() and invitations.waiting.size()==2 and invitations.queued.is_empty() and invitations.records.values().all(func(row):return row.status=="due"))
	t.departed.connect(depart,CONNECT_ONE_SHOT)
	t.finished.connect(finish,CONNECT_ONE_SHOT)
	var interrupt: bool = h.stage in ["town-fast-interrupt","town-fast-quest-stop"]
	var payment: bool = h.stage=="town-fast-payment"
	var retry: bool = h.stage=="town-fast-retry"
	if payment: t.fare = LostAcknowledgment.new(c)
	if interrupt:
		h.check("additional controlled deadlines",true,_interrupt(c,now))
		if not h.result().ok: return
	var counts := {"passes":0,"committed":0,"ordinary":0,"events":[]}
	var tick := func(e):
		if e.reason!="travel" and events.is_empty(): counts.ordinary += e.new-e.old
		if e.reason=="travel":
			counts.committed += e.new-e.old
			if counts.events.size()<12: counts.events.append([e.old-now,e.new-now])
	c.calendar.committed.connect(tick)
	var selection: RefCounted = v.destinations
	var start_pools: Dictionary = c.actors.vital_projection(w._scope,c.player_actor).current
	var serial: int = c.placement.placement_serial()
	var started := Time.get_ticks_usec()
	var modified: bool = h.stage.begins_with("town-fast-mod")
	var begin := KEY_G if modified else KEY_B
	var art: RefCounted = v.providers.creation_art
	var clicks: int = art.click_submissions
	h.key(begin,true)
	h.shell.deliver_input()
	if h.rendered: h.check("one click at Begin",clicks+1,art.click_submissions)
	var forecast: bool = h.travel_review=="forecast"
	if forecast:
		h.check("exposure requires affirmative consent",true,q.sun and q.warning and v.active() and v.dialog.trip.modal=="warning")
		h.key(begin,false)
		if h.result().ok:
			h.key(KEY_Y,true)
			h.key(KEY_Y,false)
	elif retry: h.check("stock exposure without forecast",true,not q.sun and not q.warning)
	await map.await_departure(h)
	h.check("progress policy at departure",modified or forecast,is_instance_valid(h.shell._travel_label))
	h.observations.begin = [t.projection(),events,c.gates._holds.duplicate(true)]
	h.check("one Begin under exclusive gates",true,t.active() and c.gates.blocked("save") and not c.gates.gameplay_input() and not t.begin(selection,q.revision,true).ok)
	h.check("active trip cannot capture TIME",false,c.calendar.capture_snapshot().ok)
	if h.stage=="town-fast-live":
		h.shell.windows.no_ui_pause = false
		if h.observations.has("live_handoff"):
			h.check("live clock through countdown",true,counts.ordinary>0 and now+counts.ordinary==h.observations.live_handoff[0])
			now = h.observations.live_handoff[0]
			before.fraction = h.observations.live_handoff[1]
	if retry: c.sensing._busy = true
	if interrupt:
		h.shell.request_quit()
		h.check("quit offers independent choice",true,h.shell.quit_phase=="confirmation" and h.shell._arrival_layer.layer==-1)
		h.shell.cancel_quit()
		h.check("cancel restores cover",true,h.shell._arrival_layer.layer==110 and not is_instance_valid(h.shell._travel_label))
		# Input delivery may precede the first travel dispatch. Suspend an
		# actual in-flight TIME operation in either display mode.
		for step in 12:
			await h.frames(1)
			if c.calendar.pending() or t.phase()!="advance": break
		h.observations.suspended_at = [t.projection(),c.calendar.pending()]
		var hold: int = c.gates.acquire("test-independent",w._scope,["simulation"])
		var suspended := [t.projection(),c.calendar.query().timestamp]
		await h.frames(4)
		h.check("pause preserves pending advance",true,t.active() and c.calendar.pending() and [t.projection(),c.calendar.query().timestamp]==suspended)
		c.gates.release(hold,"test-independent")
	h.key(begin,false)
	if payment or retry:
		for tick_index in 180:
			if t.failed() or not t.active(): break
			await h.frames(1)
		if retry: c.sensing._busy = false
		await h.frames(2)
		var top: Dictionary = h.shell.windows.top()
		h.observations.fault = [top,t.projection(),c.calendar.query().timestamp,serial,c.placement.placement_serial()]
		h.check("covered retry",true,t.failed() and top.get("data",{}).get("reason")=="travel" and c.gates.blocked("save") and not c.gates.simulation())
		h.check("only the committed fare",balance-q.gold,funds(c))
		h.check("no premature pose",serial,c.placement.placement_serial())
		if retry:
			var current: Dictionary = c.actors.vital_projection(w._scope,c.player_actor).current
			h.check("placement refusal kept source people and vacancies",source_people,c.civilians.persistence.snapshot())
			h.check("one MAGIC pulse at region dawn",start_pools.health-12,current.health)
			h.check("pending magicka refill",start_pools.magicka,current.magicka)
		h.check("no spurious departure",0 if payment else 1,events.size())
		h.check("no extra elapsed time",now if payment else now+q.minutes*60000,c.calendar.query().timestamp)
		h.check("opaque recovery without progress",true,h.shell._arrival_cover.color==Color.BLACK and h.shell._arrival_layer.layer==-1 and not is_instance_valid(h.shell._travel_label))
		if h.rendered: await map.capture(h,"retry")
		if h.result().ok:
			h.shell.recovery._retry(top,false)
			h.shell.recovery._retry(top,false)
			h.check("retry restores cover policy",true,h.shell._arrival_layer.layer==110 and is_instance_valid(h.shell._travel_label)==forecast)
	if h.rendered and h.stage in ["town-fast-writer","town-fast-mod"]: await h.capture(h.host,"departure")
	if v.active():
		h.observations.denied = [v.dialog.token,v.dialog.trip.modal]
		v.close()
	h.check("departure took custody",true,t.active())
	if not h.result().ok:
		c.calendar.committed.disconnect(tick)
		if t.departed.is_connected(depart): t.departed.disconnect(depart)
		if t.finished.is_connected(finish): t.finished.disconnect(finish)
		return
	# One readback from the first frame exposed through the fade. Capture
	# committed state with it, independently of the fully uncovered street.
	var reveal := func():
		if h.observations.has("reveal") or t.phase()!="fade" or h.shell._arrival_cover.color.a>=1.0: return
		var frame: Image = h.host.get_viewport().get_texture().get_image()
		if h.stage in ["town-fast-writer","town-fast-reader","town-fast-interrupt"]:
			var coverage: RefCounted = w.residency._window.coverage
			var pixel: Array = w.spatial.point().pixel
			var surface: RefCounted = coverage.active[Vector2i(pixel[0],pixel[1])]
			var bank: Dictionary = surface.art
			h.observations.uncovered_art = [pixel,coverage.display._season,bank.selection,bank.context]
			h.check("settled ground at first reveal",true,coverage.art_error.is_empty() and coverage.display._season==c.climate.view.season and bank.context.category==c.climate.view.category and bank.selection.ground==303 and surface.mesh.surface_get_material(0)==bank.material)
		h.observations.reveal = {"people":c.civilians.actors.size(),"alpha":h.shell._arrival_cover.color.a,"clock":c.calendar.committed_ms(w._scope),
			"playable":w.playable(w._scope),"controlled":c.gates.gameplay_input(),"sky":c.climate.view.duplicate(true),
			"position":w.spatial.point(),"saved":not frame.is_empty() and frame.save_png(h.sandbox.path_join("reveal.png"))==OK}
	if h.rendered: RenderingServer.frame_post_draw.connect(reveal)
	var phases := []
	var previous := ""
	var peak := 0
	var last := Time.get_ticks_usec()
	for i in 540:
		var progress: Dictionary = t.projection()
		if progress.is_empty(): break
		if progress.phase!=previous:
			phases.append([i,Time.get_ticks_usec()-started,progress])
			previous = progress.phase
		if t.failed(): break
		counts.passes += 1
		if h.rendered and progress.phase=="placement" and previous=="placement" and not h.observations.has("cover"):
			h.observations.cover = true
			await h.capture(h.host,"preparing")
		await h.frames(1)
		peak = maxi(peak,Time.get_ticks_usec()-last)
		last = Time.get_ticks_usec()
	if t.departed.is_connected(depart): t.departed.disconnect(depart)
	if t.finished.is_connected(finish): t.finished.disconnect(finish)
	if h.rendered:
		RenderingServer.frame_post_draw.disconnect(reveal)
		var first: Dictionary = h.observations.get("reveal",{})
		h.check("first uncovered frame already settled",true,not first.is_empty() and first.saved and first.playable and not first.controlled and finished.size()==1 and first.clock==finished[0][2] and first.position==finished[0][3] and first.sky.weather==finished[0][1].weather.id)
	h.observations.phases = phases
	h.observations.peak_us = peak
	h.observations.finished = finished
	h.observations.last = [t.projection(),w.crossing.phase(),c.gates._holds.duplicate(true),w.playability_failure(w._scope)]
	h.observations.settlement = counts
	c.calendar.committed.disconnect(tick)
	h.check("no lingering label or cover",true,not is_instance_valid(h.shell._travel_label) and not is_instance_valid(h.shell._arrival_cover))
	h.check("exact delivered fare lifetime",true,t.fare._pending.is_empty() and c.items.money._receipts.is_empty())
	if payment: h.check("acknowledgment only",2,t.fare.attempts)
	h.check("trip completed",true,not t.active() and finished.size()==1 and events.size()==1 and finished[0][0].kind==("interrupted" if interrupt else "arrived"))
	if not h.result().ok: return
	if h.stage=="town-fast-interrupt":
		var notices: RefCounted = h.shell.gameplay_hud.notices
		h.check("interruption reaches HUD without progress",interruption,notices.text_for(notices.announcement))
		if h.rendered: await map.capture(h,"interruption")
	h.check("stale controls have no authority",true,not t.retry(h.shell.recovery,events[0].id) and not t.begin(selection,q.revision,true).ok)
	h.check("no time drift",1800000 if interrupt else q.minutes*60000,counts.committed)
	h.check("paid as quoted",balance-q.gold,funds(c))
	var after := carried(c)
	h.observations.carried = [inventory,after]
	h.check("carried display",balance-q.gold,after.get("coins"))
	h.check("carried load",true,not after.is_empty() and (after.load<inventory.load if q.gold>0 else after.load==inventory.load))
	h.check("coin identity preserved",before.coins.keys(),finished[0][1].coins.keys())
	h.check("fraction preserved",before.fraction,finished[0][1].fraction)
	h.check("ready",true,c.gates.simulation() and w.playable(w._scope))
	if timing!=null:
		timing.finish_activity(h,interrupt)
		if h.observations.has("travel_boundary"):
			var endpoint: int = c.calendar.committed_ms(w._scope)
			h.observations.travel_endpoint = endpoint
			var projected: Dictionary = c.factions.regional(w._scope,"packs/classic#region-17")
			h.check("regional endpoint without remote interactions",true,projected.ok and projected.at==endpoint and c.factions.politics.period==endpoint/(38*86400000) and not c.conversation.busy() and projected.market.ready and projected.market.day==endpoint/86400000)
			h.check("power advances to actual endpoint",true,c.factions.politics.week==endpoint/(7*86400000) and (endpoint<h.observations.power_boundary)==interrupt)
			h.check("only crossed boundary applies",true,(endpoint<h.observations.travel_boundary)==interrupt and c.factions.standing(w._scope,"packs/lantern.pack#chapter").value==(-1 if interrupt else 0))
			var contacts: RefCounted = c.factions.membership.recruitment
			for i in 90:
				if contacts.records.values().all(func(row):return row.status in ["closed","blocked"]): break
				await h.frames(1)
			h.observations.invitations = contacts.records.duplicate(true)
			h.check("pair after gate release",true,contacts.records.size()==2 and contacts.records.values().all(func(row):return row.status==("blocked" if interrupt else "closed")))
			if interrupt:
				var current: int = contacts.version
				await h.frames(6)
				h.check("no blocked retries",true,current==contacts.version and contacts.queued.is_empty() and contacts.recover(c.provider,w._scope))
				await h.frames(4)
				h.check("explicit recovery keeps exact claims",h.observations.invitations,contacts.records)
			else:
				h.check("two independent admissions",true,c.factions.membership.members.size()==2 and contacts.active.is_empty() and contacts.queued.is_empty() and contacts.waiting.is_empty())
		if clue:
			await h.frames(10)
			var state: Dictionary = c.quests.view(clue)
			h.observations.quest_site = state
			h.check("arrival and independent observer",true,state.locals.arrived==not interrupt and state.locals.other==not interrupt and state.tasks.arrive.run==int(not interrupt) and state.tasks.arrive.claim.is_empty())
		if not h.result().ok: return
	var endpoint: Dictionary = finished[0][4]
	if interrupt:
		var cover: RefCounted = w.residency._window.coverage
		var stop: Dictionary = cover.active[Vector2i(110,159)].art
		h.observations.interrupted_art = [stop.context,stop.selection,cover.display._season,c.climate.view]
		h.check("art at actual interruption",true,cover.display._season==c.calendar.query().calendar.season and cover.art_error.is_empty() and stop.context.category==c.climate.view.category and stop.selection.ground==303)
		h.check("same instant settled once and later omitted",[1,1,0],providers.map(func(p):return p.applied))
		h.check("due work released",true,providers.all(func(p):return p.receipt.is_empty()))
		h.check("stops at thirty minutes",now+1800000,finished[0][2])
		h.check("intervening cell only",true,finished[0][3].pixel==[110,159] and not finished[0][0].has("site") and w.presence(w._scope).town!=AWAY)
		h.check("no arrival benefits",true,endpoint.current==start_pools and before.progression==finished[0][1].progression)
		c.calendar.scheduler.budget = 64
		return
	if loaded: h.check("reckless leaves pools unchanged",start_pools,endpoint.current)
	else:
		h.check("cautious health and fatigue",true,endpoint.current.health==endpoint.maximum.health and endpoint.current.fatigue==endpoint.maximum.fatigue)
		h.check("eligible magicka",endpoint.maximum.magicka-(3 if modified else 0),endpoint.current.magicka)
		if modified:
			h.check("new day resolves selected climate under cover",true,finished[0][1].weather.day==before.weather.day+1 and c.climate.view.weather=="Snow" and c.climate.view.daylight)
			h.check("qualified long journey",finished[0][2],finished[0][1].progression.last_advancement.instant)
	h.check("one checkpoint phase",1,phases.filter(func(row): return row[2].phase=="checkpoint").size())
	if h.stage=="town-fast-arch":
		var position: Vector3 = towns._position(h)
		h.observations.threshold = [position,w.spatial.point(),finished[0][0].placement]
		h.check("outside the paired entrance",true,position.distance_to(Vector3(65.004,0.898,-70.36))<0.03 and finished[0][3].pixel==[109,158] and finished[0][0].placement.marker=="main-entrance")
		return
	h.check("arrival",target,w.presence(w._scope).town)
	var position: Vector3 = towns._position(h)
	var expected := Vector3(151 if modified else 152,128.91,856.625) if loaded else Vector3(1587.2,116.91,862.5)
	if loaded and modified: h.check("package marker","garden-road",finished[0][0].placement.marker)
	h.check("pinned approach",true,position.distance_to(expected)<0.06 and finished[0][0].placement.correction==0)
	h.observations.arrival = [position,c.climate.view.duplicate(true)]
	if h.rendered and modified:
		h.check("one exterior snow emitter",true,c.provider._lighting._fall=="snow" and is_instance_valid(c.provider._lighting._precipitation))
	h.check("settled timestamp",now+q.minutes*60000,finished[0][2])
	if not h.result().ok: return
	await map.capture(h,"arrival")
	if not await towns._settle_streets(h,"arrival_street"): return
	if h.stage=="town-fast-writer":
		var lamps := []
		for connection in c.climate.lamps_changed.get_connections():
			var fixture: Object = connection.callable.get_object()
			if fixture is OmniLight3D: lamps.append(fixture)
		h.observations.city_lamps = [lamps.size(),c.climate.view.minute,c.climate.view.city_lights]
		h.check("real street lights match arrival",true,not lamps.is_empty() and lamps.all(func(l): return l.visible==c.climate.view.city_lights))
		var sky: RefCounted = c.provider._lighting.classic_sky
		var before_uploads: int = sky.uploads
		var t0 := Time.get_ticks_usec()
		for repeat in 120: c.provider._lighting.apply(c.climate.view,false)
		h.observations.environment_idle = [Time.get_ticks_usec()-t0,before_uploads,sky.uploads,OS.get_static_memory_usage(),h.shell.local_audio.voices.size(),h.shell.dungeon_music.projection()]
		h.check("unchanged sky no uploads",true,before_uploads>0 and before_uploads==sky.uploads)
	if clue:
		const Setup = preload("res://tests/quest_execution_cases.gd")
		var site := Setup.PACK+"words"
		var r: RefCounted = c.quests
		var short: Dictionary = r.start(c.provider,Setup.request(c,3,Setup.PACK+"temporary","",0))
		h.observations.disclosure = short
		h.check("temporary grant",true,short.ok and r.acknowledge(c.provider,w._scope,3))
		if not h.result().ok: return
		await h.frames(14)
		h.check("actual disclosure and withdrawal",true,w.discovery.exact(w._scope,site) and r.abandon(c.provider,w._scope,short.instance,"return-loan"))
		await h.frames(14)
		h.check("only temporary grant released",true,not w.discovery.exact(w._scope,site) and w.discovery.exact(w._scope,Setup.PACK+"secret") and w.discovery.exact(w._scope,AWAY) and not w.discovery._temporary.has(short.instance))
	if h.stage in ["town-fast-writer","town-fast-reader","town-fast-day","town-fast-retry"]:
		var npc: RefCounted = c.civilians
		for i in 120:
			if not c.climate.view.daylight or not npc.actors.is_empty(): break
			await h.frames(1)
		var before_walk: Dictionary = npc.persistence.snapshot()
		await h.frames(24)
		var after_walk: Dictionary = npc.persistence.snapshot()
		h.observations.crowd = [npc.town,npc.limit(),after_walk.people.size(),c.climate.view.daylight,npc.visuals.failure]
		h.check("committed pedestrian destination",true,npc.town==target and npc.limit()==24 and c.gates.gameplay_input())
		if h.stage=="town-fast-day": h.check("one return releases capacity",true,npc.vacancies.is_empty() and npc.limit()==24 and finished[0][0].placement.marker=="east-street")
		if h.stage=="town-fast-retry": h.check("departure retains reservation after retry",true,npc.vacancies=={HOME:1})
		if h.stage=="town-fast-reader":
			h.check("no new people after dark",true,not c.climate.view.daylight and after_walk.people.is_empty() and after_walk.serial==source_people.serial)
		elif h.stage!="town-fast-retry":
			h.check("daylight walkers",true,c.climate.view.daylight and before_walk.people.keys().any(func(id):return after_walk.people.has(id) and before_walk.people[id].foot!=after_walk.people[id].foot))
			if h.rendered: h.check("settled daylight before fade",true,h.observations.reveal.sky.daylight and h.observations.reveal.people>0)
		if not h.result().ok: return
	if h.stage=="town-fast-day":
		if h.rendered: await _show_return(h)
		if not h.result().ok or not await _home_shop(h,true): return
	var job: Dictionary = w.residency._jobs.get(AWAY+"/placement-00000",{})
	if not job.is_empty():
		h.observations.doors = {}
		for id in job.unit.doors:
			var link: Dictionary = job.unit.doors[id].link.exterior
			h.observations.doors[id] = [job.unit.root.global_position+link.position-w.spatial.translation,link.normal]
	if h.stage in ["town-fast-writer","town-fast-mod"]: await h._save("outside")
	if h.stage=="town-fast-writer":
		var markers := []
		var observe := func(name_: String, at: int): markers.append([name_,at%86400000])
		c.climate.schedule_crossed.connect(observe)
		var already: bool = c.climate.view.city_lights
		for step in 480:
			if c.climate.view.city_lights: break
			if not h.shell.advance_calendar(1.0/60): break
		c.climate.schedule_crossed.disconnect(observe)
		var count := 0
		for connection in c.climate.lamps_changed.get_connections():
			var fixture: Object = connection.callable.get_object()
			if fixture is OmniLight3D and fixture.visible: count += 1
		h.observations.lamps_on = [count,markers,c.climate.view.minute]
		h.check("street lamps illuminated by five",true,count>0 and c.climate.view.city_lights)
		if not already: h.check("exact city marker",[["city_lights_on",61200000]],markers)
		await map.capture(h,"lamps_on")
		if h.rendered: await preload("res://tests/climate_cases.gd").retarget(h)
	if clue and h.result().ok: await _rapid(h)

func _rapid(h) -> void:
	var c: RefCounted = h.core
	var w: RefCounted = c.world
	var r: RefCounted = c.quests
	var request := {"session":w._scope,"layout":w._state.layout,"generation":w.spatial.generation(),"intent":"general","site":AWAY}
	var denied := func(_ticket,_site,_marker): return false
	var allow := func(_ticket,_site,_marker): return true
	var frame: RefCounted = w.spatial
	var baseline: Dictionary = r.view(clue)
	var result: Dictionary = w.crossing.teleport(c.provider,request,denied)
	h.check("denied arrival",true,not result.ok and r.view(clue)==baseline and w.presence(w._scope).town==AWAY)
	if not h.result().ok: return
	var delivered := []
	var copy := func(change): delivered.append(change)
	w.context_changed.connect(copy)
	var box := preload("res://scripts/data/exterior_areas.gd").box(w.residency.site(AWAY).area)
	var outside := Vector3(box.end.x+5,0,862.5)
	var terrain: Dictionary = w.residency._window.coverage.at(outside+frame.translation)
	h.observations.edge = [box,outside,terrain]
	h.check("ready terrain beyond Burgley",true,terrain.available)
	if not h.result().ok:
		w.context_changed.disconnect(copy)
		return
	outside.y = terrain.local_y-frame.translation.y+0.935
	for destination in ["outside",AWAY]:
		if destination=="outside":
			request.erase("site")
			request.intent = "coordinate"
			request.point = {"position":[outside.x,outside.y,outside.z],"yaw":0.0}
		else:
			request.erase("point")
			request.intent = "general"
			request.site = destination
		request.generation = frame.generation()
		result = w.crossing.teleport(c.provider,request,allow)
		if result.get("kind")=="pending":
			for tick in 480:
				if not w.crossing.busy(): break
				await h.frames(1)
			if not h.outcomes.is_empty(): result = h.outcomes.back()
		h.observations["teleport_"+destination] = [result,r.view(clue).tasks]
		h.check("committed teleport "+destination,true,result.ok and (w.presence(w._scope).town==AWAY)==(destination==AWAY))
		if not h.result().ok:
			w.context_changed.disconnect(copy)
			return
	w.context_changed.disconnect(copy)
	var state: Dictionary = r.view(clue)
	h.check("pending out and back before pass",true,not state.tasks.depart.claim.is_empty() and not state.tasks.arrive.claim.is_empty() and not delivered.is_empty())
	if not h.result().ok: return
	r.sites.changed(frame,delivered.back())
	var image: Dictionary = r.snapshot()
	h.check("pending restore with no duplicate delivery",true,r.view(clue)==state and not image.is_empty() and r.restore(c.provider,w._scope,image) and state==r.view(clue))
	if not h.result().ok: return
	await h.frames(12)
	state = r.view(clue)
	h.check("consume actual crossings only",true,state.locals.departed and state.tasks.depart.run==1 and state.tasks.arrive.run==2 and state.tasks.second.run==2 and state.tasks.arrive.claim.is_empty())

## Landing faces the protected street. After the motion sample, turn to
## a visible walker without moving the player or changing any placement.
func _show_return(h) -> void:
	var npc: RefCounted = h.core.civilians
	var course := preload("res://tests/civilian_cases.gd").new()
	await h.frames(110)
	var closest := INF
	var selected := ""
	for id: String in npc.actors:
		var pose: Dictionary = npc.motion.poses[id]
		var distance: float = npc.motion.player.distance_to(pose.foot)
		if not pose.walking or distance<3.0 or distance>=closest: continue
		if npc.motion.sight(npc._eye,pose.foot)!=1 or course._target(h,id).get("actor")!=id: continue
		closest = distance
		selected = id
	h.check("visible walker on the return street",true,not selected.is_empty())
	if selected.is_empty(): return
	var token: Dictionary = npc.actors[selected].token
	var start: Vector3 = npc.motion.poses[selected].foot
	course._target(h,selected)
	await map.capture(h,"east-street")
	await h.frames(15)
	if not npc.current(token):
		h.check("same return lease",true,false)
		return
	var end: Vector3 = npc.motion.poses[selected].foot
	h.observations.return_walker = [selected,closest,start,end]
	h.check("walked on the revealed street",true,start.distance_to(end)>0.1 and npc.visuals.live[selected].area.is_visible_in_tree() and h.core.gates.gameplay_input())
	await map.capture(h,"east-street-step")
