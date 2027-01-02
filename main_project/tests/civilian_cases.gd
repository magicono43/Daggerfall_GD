extends "res://tests/settlement_cases.gd"

var ticks := []
var first := -1
var started := 0

func observe(start: int, shell: RefCounted) -> void:
	if ticks.size() < 150: ticks.append(Time.get_ticks_usec()-start)
	if first < 0 and shell.core.world.presence(shell.core.world._scope).town == SITE:
		first = Time.get_ticks_usec()-started

func _begin(h) -> void:
	ticks = []
	started = Time.get_ticks_usec()
	h.core.civilians.motion.probe = {"pairs":0,"steps":0,"sight":0,"owner_us":[]}
	h.host.physics_probe = self

func _end(h, label: String) -> void:
	h.host.physics_probe = null
	var crowd: RefCounted = h.core.civilians
	h.observations[label] = {"us":Time.get_ticks_usec()-started,"ticks":ticks,"first":first,"bodies":h._counts().bodies,
		"count":crowd.actors.size(),"queries":crowd.motion.probe,"limit":crowd.limit(),"town":crowd.town,"blocks":crowd.motion._blocks.size(),"failure":crowd.visuals.failure,
		"visible_leases":crowd.visuals.live.size(),"spare":crowd.visuals._spare.size(),"claims":crowd.motion.poses.size()}
	crowd.motion.probe = {}

func outside(h) -> void:
	var w: RefCounted = h.core.world
	var terrain := preload("res://tests/terrain_play_cases.gd").new()
	h.observations.placements = []
	if not await terrain._settle(h): return
	h.observations.sky = h.core.climate.view.duplicate(true)
	h.check("departure light and control",true,h.core.climate.view.daylight==(h.stage!="town-crowd-mod") and h.core.gates.simulation())
	if not h.result().ok: return
	if h.stage in ["town-crowd-writer","town-crowd-mod"]:
		if not await terrain._place(h,51.2,430,180): return
		if not await terrain._place(h,62.6,856.625,-90): return
		if not await _settle_streets(h,"shop"): return
		await _writer(h)
		return
	if h.stage=="town-crowd-growth":
		await _growth(h)
		return
	_begin(h)
	await h.frames(34)
	_end(h,"quiet")
	if not await terrain._place(h,51.2,430,180): return
	if not await terrain._place(h,51.2,606,180): return
	if not await _settle_streets(h,"approach"): return
	if not await terrain._place(h,48.5,606,180): return
	h.check("outside town","",w.presence(w._scope).town)
	if not h.result().ok: return
	_begin(h)
	var entered := await terrain._walk(h,"town approach",Vector3.BACK,4.0,KEY_W,0)
	_end(h,"cross")
	h.check("walked in",SITE,w.presence(w._scope).town)
	if not entered or not h.result().ok: return
	_begin(h)
	await h.frames(100)
	_end(h,"filling")
	_begin(h)
	await h.frames(34)
	_end(h,"idle")
	var crowd: RefCounted = h.core.civilians
	h.check("real pedestrians",true,crowd.town==SITE and crowd.limit()==24 and not crowd.actors.is_empty() and crowd.actors.size()<=24)
	if not h.result().ok: return
	_begin(h)
	var walked := await terrain._walk(h,"street",Vector3.BACK,3.0,KEY_W,0)
	_end(h,"walking")
	if not walked: return
	if h.stage=="town-crowd-edge":
		await _edge_cases(h,terrain)
		return
	if h.stage=="town-crowd-walk":
		await _walkers(h,terrain)
		return
	if not await terrain._place(h,62.6,856.625,-90): return
	if not await _settle_streets(h,"shop"): return
	_begin(h)
	await _enter(h)
	_end(h,"doors")
	if not h.result().ok: return
	await h.frames(100)
	_begin(h)
	await h.frames(34)
	_end(h,"returned_idle")
	h.check("street populated on return",true,crowd.town==SITE and not crowd.actors.is_empty())

const Policy = preload("res://scripts/data/civilian_policy.gd")
const Seed = preload("res://scripts/rule/seed_derivation.gd")
class Interrupted:
	extends RefCounted
	func bounded(_count): return {"ok":false}

# The two Arkhope arrival archives include both idle and moving directions.
# Use the indexed DATA path as an independent palette expansion oracle.
func _arrival_frames(classic: RefCounted) -> bool:
	var codec := preload("res://scripts/data/classic_image.gd").new()
	for archive in [456,386]:
		var file := "TEXTURE.%03d" % archive
		for record in 6:
			for frame in (4 if record<5 else 2):
				var actual: Dictionary = classic.civilian_frame(archive,record,frame)
				if not actual.ok: return false
				var bytes: PackedByteArray = classic._civilian_sources[actual.provenance.source]
				var indexed := codec.decode(bytes,file,record,frame)
				if not indexed.ok: return false
				var expected := codec.rgba(indexed,classic._mobile_palette,0)
				if not expected.ok or actual.resource.image.get_data()!=expected.rgba: return false
				if actual.metadata!={"width":indexed.width,"height":indexed.height,"scale_x":indexed.scale_x,
					"scale_y":indexed.scale_y,"frames":indexed.frame_count}: return false
	return true

func inputs(h: RefCounted) -> void:
	preload("res://tests/talk_cases.gd").vectors(h)
	var registry: RefCounted = h.host.controller.providers.definitions
	var read: Dictionary = registry.point_query("world.arrivals",{"op":"civilians","host":"packs/ph#exterior"})
	var sources: Dictionary = registry.query("char.biography","policy","stock")
	h.check("registered street and biography sources",true,read.ok and sources.ok)
	if not h.result().ok: return
	for count in [1,2,12,16,31,32,47,48,63,64]:
		h.check("whole settlement "+str(count),24 if count<32 else (48 if count<48 else (72 if count<64 else 96)),Policy.capacity(count,Policy.DEFAULTS))
	var town := {"site":SITE,"size":[307.2,128,409.6],"region":"packs/classic#region-17"}
	var p := Policy.profile(read.policy,town,"Woodlands",sources.record.value.name_banks)
	h.check("stock admission",true,p.get("bank")=="Breton" and p.limit==24 and p.roles==[31,1] and p.watch==[1,0])
	if not h.result().ok: return
	for pair in [["Mountain","Nord"],["Rainforest","Redguard"],["MountainWoods","Breton"]]:
		var culture := Policy.profile(read.policy,town,pair[0],sources.record.value.name_banks)
		h.check("weather independent people "+pair[0],true,culture.ancestry=={pair[1]:1} and culture.bank=="Breton")
	h.check("interrupted draw",{},Policy.generate(p,Interrupted.new()))
	var material := PackedByteArray()
	material.resize(32)
	var vectors := {"civilian-generation":[0x6b6e83e6,0xbfa8bb45,0x7dedd3c1,0xeb77b037,0xbd2847f5,0xfcf47fde],
		"civilian-navigation":[0xfe1ac8f3,0x1de7d2e3,0x097b5bc2,0x218d77f3,0xef677bcf,0xe73efe9f]}
	for purpose: String in vectors:
		var stream: RefCounted = Seed.derive(material,purpose).source
		var actual := []
		for i in 6: actual.append(stream.raw().value)
		h.check("independent "+purpose,vectors[purpose],actual)
	var rng: RefCounted = Seed.derive(material,"civilian-generation").source
	var other: RefCounted = Seed.derive(material,"civilian-generation").source
	var outcomes := []
	for i in 128:
		var v := Policy.generate(p,rng)
		if not Policy.compatible(v) or Policy.generate(p,other)!=v or (v.role=="watch" and v.gender!="male"):
			h.check("repeatable identity "+str(i),true,false)
			return
		if v.role=="watch": outcomes.append(i)
	h.observations.watch = outcomes
	h.check("repeatable ordinary and watch",true,outcomes.size()>0 and outcomes.size()<128)
	var custom := {"male":[["Àna-Sol"]],"female":[["Éloïse"]],"join":" ","surname":[]}
	h.check("single-component name","Àna-Sol",Policy.name_for(rng,"packs/mod#name",custom,0))
	for bad in [{"roles":[0,0]},{"ordinary":[1,-1]},{"pace":0},{"turn":125},{"banks":{"packs/mod#name":custom.merged({"female":[[]]},true)}},{"looks":{"Breton-male-0":{"archive":399,"portrait":0}}}]:
		h.check("reject "+str(bad.keys()),false,Policy.validate(bad).is_empty())
	var art := preload("res://scripts/av/civilian_visuals.gd").new()
	art.bind(h.shell)
	var at := Time.get_ticks_usec()
	var trial := {"archive":385,"portrait":192}
	h.check("partial art has no target",true,not art.prepare(trial,1) and art.preparing() and art.live.is_empty() and art._bindings.is_empty())
	art.cancel()
	h.check("cancel releases partial frames",true,not art.preparing() and not art._images.has(385))
	h.check("missing portrait cannot publish",true,not art.prepare({"archive":385,"portrait":777}) and art.live.is_empty() and not art.preparing())
	if not h.result().ok: return
	art.clear()
	for race: String in Policy.PEOPLE:
		for sex: Array in Policy.ART[race]:
			for pair: Array in sex:
				h.check("directions and idle "+str(pair),true,art.prepare({"archive":pair[0],"portrait":pair[1]+23}))
				if not h.result().ok:
					h.observations.failed = art.failure
					return
	h.check("watch idle record 15",true,art.prepare({"archive":399,"portrait":0}))
	h.observations.assets_us = Time.get_ticks_usec()-at
	h.check("44 arrival frames match indexed pixels and metadata",true,_arrival_frames(h.host.controller.providers.classic))
	art.clear()

class Outcomes:
	extends RefCounted
	var beast := false
	var suppressed := false
	var threat := false
	var immobilized := ""
	var spoken := []
	var pending := []
	func civilian_context(_scope: String) -> Dictionary:
		return {"beast":beast,"suppressed":suppressed,"threat":threat}
	func civilian_immobilized(token: Dictionary) -> bool: return immobilized==token.actor
	func civilian_outcome_current(token: Dictionary, kind: String) -> bool: return pending==[token,kind]
	func civilian_dialogue(token: Dictionary, person: Dictionary, mode: String) -> bool:
		spoken.append([token,person,mode])
		return true
	func commit(npc, token: Dictionary, kind: String) -> Dictionary:
		pending = [token,kind]
		var result: Dictionary = npc.committed(self,token,kind)
		pending = []
		return result

var provider := Outcomes.new()
var use := preload("res://tests/exterior_area_cases.gd").new()

func _bind(h) -> bool:
	h.check("checked participant",true,h.core.civilians.bind_participant(h.core.provider,h.core.gates.session,provider))
	return h.result().ok

func _fill(h, n: int) -> bool:
	var npc: RefCounted = h.core.civilians
	for i in 400:
		if npc.actors.size()==n: break
		await h.frames(1)
	h.check("capacity "+str(n),n,npc.actors.size())
	return h.result().ok

func _sky(h, day: bool) -> void:
	var climate: RefCounted = h.core.climate
	climate.policy = climate.policy.merged({"schedules":{"default":[6,18,17,8] if day else [14,18,17,8]}},true)
	h.check("controlled daylight "+str(day),true,climate.establish(h.core.gates.session) and climate.view.daylight==day)

func _writer(h) -> void:
	if FileAccess.file_exists(h.sandbox.path_join("talk")):
		await preload("res://tests/talk_cases.gd").new().street(h,self,false)
		return
	var npc: RefCounted = h.core.civilians
	if not _bind(h): return
	if h.stage=="town-crowd-mod":
		await _mod(h,false)
		return
	if not await _fill(h,24): return
	# Same shop pose and sample count as the installed package writer.
	_begin(h)
	await h.frames(34)
	_end(h,"shop_people")
	var first_id: String = npc.actors.keys()[0]
	var victim: Dictionary = npc.actors[first_id].token
	var other: Dictionary = npc.actors.values()[1].token
	h.check("unauthenticated death",{},npc.committed(provider,victim,"death"))
	h.check("attempt attached",true,not provider.commit(npc,other,"attempted").is_empty())
	h.check("committed death",true,not provider.commit(npc,victim,"death").is_empty())
	h.check("duplicate death",{},provider.commit(npc,victim,"death"))
	h.check("current vacancy",true,npc.vacancies=={SITE:1} and npc.actors.size()==23 and not npc.motion.poses.has(first_id))
	if not h.result().ok: return
	h.expected.old_person = other
	h.expected.victim = first_id
	var capture: Dictionary = npc.persistence.snapshot()
	var bad: Dictionary = capture.duplicate(true)
	bad.people[other.actor].person.archive = 777
	h.check("incompatible saved appearance",false,npc.persistence.save_validate(bad).ok)
	bad = capture.duplicate(true)
	bad.people["civilian-0001"] = bad.people[other.actor]
	h.check("noncanonical duplicate actor",false,npc.persistence.save_validate(bad).ok)
	bad = capture.duplicate(true)
	bad.people[other.actor].foot[0] += 500
	var frame: RefCounted = h.core.world.spatial
	var saved: Dictionary = h.core.world._state.merged({"spatial":frame.durable(),"geography":frame.point()},true)
	var joined := {"base/civilians":capture,"base/world":saved,"base/movement":{"player":{"position":npc.persistence.Context.vector(h.core.placement.frame_position())}}}
	h.check("live membership joins",true,npc.persistence.save_validate_links(joined).ok)
	joined["base/civilians"] = bad
	h.check("outside saved town",false,npc.persistence.save_validate_links(joined).ok)
	joined["base/civilians"] = capture.merged({"people":{},"town":""},true)
	h.check("omitted visit rejected",false,npc.persistence.save_validate_links(joined).ok)
	joined["base/civilians"] = capture
	joined["base/npc"] = {"actors":{other.actor:"conflict"}}
	h.check("overlapping enemy identity rejected",false,npc.persistence.save_validate_links(joined).ok)
	if not h.result().ok: return
	if not await h._save("outside"): return

func restored(h) -> void:
	if FileAccess.file_exists(h.sandbox.path_join("talk")):
		await preload("res://tests/talk_cases.gd").new().street(h,self,true)
		return
	var npc: RefCounted = h.core.civilians
	if not _bind(h): return
	if h.stage=="town-crowd-mod-read":
		await _mod(h,true)
		return
	h.check("one retained vacancy",{SITE:1},npc.vacancies)
	h.check("expired after load",true,npc.subject(h.expected.old_person).is_empty() and provider.commit(npc,h.expected.old_person,"death").is_empty())
	if not h.result().ok: return
	if h.stage=="town-crowd-reader":
		h.check("attempt survived",true,npc.actors[h.expected.old_person.actor].person.attempted)
		h.check("victim absent",true,not npc.actors.has(h.expected.victim) and npc.actors.size()==23)
		if not await _settle_streets(h,"reader"): return
		await _refuse_door(h)
		if not h.result().ok: return
		if not await _trip(h,use,"building"): return
		await h.frames(8)
		h.check("only outstanding capacity retained",true,npc.actors.is_empty() and npc.motion.poses.is_empty() and npc.visuals.live.is_empty() and npc.visuals._spare.is_empty() and npc.vacancies=={SITE:1})
		if h.result().ok and await load("res://tests/placed_cases.gd").new().visit(h):
			h.expected.clerk = h.core.placed_people.people.duplicate(true)
			h.expected.token = h.core.interactions.target().target.placed
			await h._save("occupied")
		return
	h.check("restored exact clerk",h.expected.clerk,h.core.placed_people.people)
	h.check("old placed incarnation revoked",true,h.expected.token.incarnation!=h.core.placed_people._incarnation)
	if not h.result().ok or not await load("res://tests/placed_cases.gd").new().visit(h): return
	provider.suppressed = true
	await _leave(h)
	if not h.result().ok: return
	h.check("suppressed exit released once",true,npc.vacancies.is_empty() and npc.actors.is_empty())
	provider.suppressed = false
	if not await _fill(h,24): return
	h.check("fresh people after building",true,not npc.actors.has(h.expected.victim) and npc.actors.values().all(func(row):return not row.person.attempted))
	await _night_return(h)

func _refuse_door(h) -> void:
	var w: RefCounted = h.core.world
	var npc: RefCounted = h.core.civilians
	await use._press(h,KEY_2)
	h.check("door ready","shop-east",h.core.interactions.target().get("target",{}).get("id",""))
	if not h.result().ok: return
	await use._click_entrance(h)
	h.check("held door",true,w.crossing.phase()=="greeting")
	if not h.result().ok: return
	var before: Dictionary = npc.actors.values().map(func(row):return row.token).reduce(func(a,b): a[b.actor]=b;return a,{})
	var prior: Callable = w.crossing.observer
	w.crossing.observer = func(phase: String, usec: int):
		prior.call(phase,usec)
		if phase=="collision": _obstruct(h)
	await use._press(h,KEY_ENTER)
	for i in 500:
		if not w.crossing.busy(): break
		await h.frames(1)
	w.crossing.observer = prior
	await h.frames(5)
	var outcome: Dictionary = h.outcomes.back()
	h.observations.door_refusal = outcome
	h.check("door obstruction and rollback",true,not outcome.ok and outcome.reason.contains("Arrival clearance") and w.playable(w._scope) and npc.vacancies=={SITE:1} and before.values().all(func(token): return npc.current(token)))

func _night_return(h) -> void:
	h.aim(h.shell.view_camera.global_position+Vector3.LEFT)
	await h.frames(4)
	await use._press(h,KEY_2)
	var npc: RefCounted = h.core.civilians
	var w: RefCounted = h.core.world
	var events := []
	var track := func(e): events.append(e)
	w.context_changed.connect(track)
	var first: Dictionary = npc.actors.values()[0].token
	provider.commit(npc,first,"death")
	_sky(h,false)
	if not await _trip(h,use,"building"): return
	await h.frames(8)
	h.check("same actor on building return",h.expected.clerk,h.core.placed_people.people)
	if not h.result().ok or not await load("res://tests/placed_cases.gd").new().visit(h,"record-00661","reentry"): return
	await _leave(h)
	w.context_changed.disconnect(track)
	h.check("night return released without admissions",true,npc.vacancies.is_empty() and npc.actors.is_empty() and not h.core.climate.view.daylight)
	if not h.result().ok: return
	_sky(h,true)
	if not await _fill(h,24): return
	provider.commit(npc,npc.actors.values()[0].token,"death")
	npc.changed(w.spatial,events.back())
	h.check("old return cannot release newer vacancy",{SITE:1},npc.vacancies)

func _growth(h) -> void:
	var maps := preload("res://tests/map_cases.gd").new()
	var npc: RefCounted = h.core.civilians
	if not await maps._open(h,KEY_M,"world"): return
	var v: Control = h.shell.place_map
	v.select_place(maps.CITY,"picker")
	await h.frames(3)
	h.observations.city = [v.dialog.kind,v.dialog.token]
	h.check("city quote",true,v.dialog.kind=="preview" and v.dialog.token.get("ok",false))
	if not h.result().ok:
		v.close()
		return
	await maps.press(h,KEY_N)
	await maps.press(h,KEY_B)
	if not await maps.await_departure(h): return
	for i in 1200:
		if not h.core.travel.active() or h.core.travel.failed(): break
		await h.frames(1)
	h.observations.city_trip = [h.core.travel.projection(),h.core.world.presence(h.core.gates.session),h.core.climate.view]
	h.check("Daggerfall arrival",true,not h.core.travel.active() and npc.town==maps.CITY and npc.limit()==96)
	if not h.result().ok: return
	var coverage: RefCounted = h.core.world.residency._window.coverage
	var city := Vector2i(207,213)
	var south := city+Vector2i.DOWN
	h.check("distant registered seam",true,coverage.path({city:true,south:true}) and coverage.active[city].body.position!=Vector3.ZERO and coverage._bank(coverage.active[city],Vector2i.DOWN) and coverage._bank(coverage.active[south],Vector2i.UP))
	if not h.result().ok: return
	h.observations.city_frame = [coverage.active[city].body.position,coverage.root.global_position,npc.site.get("size")]
	if not h.core.climate.view.daylight:
		h.core.climate.policy = h.core.climate.policy.merged({"schedules":{"default":[0,24,17,8]}},true)
		h.check("growth daylight",true,h.core.climate.establish(h.core.gates.session) and h.core.climate.view.daylight)
	# At the south edge the safety rule leaves the open street in
	# front under observation. Turn back towards the approach.
	await h.frames(90)
	h.observations.city_before_turn = [npc.actors.size(),h.shell.view.facing]
	h.shell.view.place_facing(h.core.gates.session,{"version":1,"yaw":180.0,"pitch":0.0})
	for tick in 720:
		if npc.actors.size()==96: break
		await h.frames(1)
	await h.frames(34)
	_begin(h)
	await h.frames(34)
	_end(h,"large")
	h.check("larger active crowd",true,npc.actors.size()>24 and npc.actors.size()<=96 and npc.actors.size()==npc.visuals.live.size())

func _mod(h, loaded: bool) -> void:
	await load("res://tests/civilian_mod_cases.gd").new().street(h,self,loaded)

func _target(h, id: String) -> Dictionary:
	var npc: RefCounted = h.core.civilians
	var center: Vector3 = npc.motion.poses[id].foot+h.core.world.spatial.translation+Vector3.UP*1.25
	h.aim(center)
	return h.core.interactions.target().get("target",{})

func _wall(h, center: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	h.shell.view_camera.get_parent().add_child(body)
	body.global_position = center
	body.force_update_transform()
	return body

func _walkers(h, terrain) -> void:
	var c: RefCounted = h.core
	var npc: RefCounted = c.civilians
	var w: RefCounted = c.world
	if c.player_combat.drawn_intent(): h.check("sheathe weapon",true,c.player_combat.request_ready().ok)
	if not await _fill(h,24): return
	var m: RefCounted = npc.motion
	var saved: Dictionary = npc.persistence.snapshot()
	await h.frames(20)
	var one: String = npc.actors.keys()[0]
	var two: String = npc.actors.keys()[1]
	var reserved: Dictionary = m.poses[one]
	h.check("second walker refused across occupied step",true,not m.available(two,reserved.goal+Vector3.RIGHT*0.4,reserved.goal+Vector3.LEFT*0.4))
	h.check("own start occupied even for point claims",true,not m.available(two,reserved.foot,reserved.foot))
	var moving := []
	var far := ""
	var occluded := 0
	for id: String in npc.actors:
		if not saved.people.has(id): continue
		var p: Dictionary = m.poses[id]
		if p.foot.distance_to(Vector3(saved.people[id].foot[0],saved.people[id].foot[1],saved.people[id].foot[2]))>0.1: moving.append(id)
		var sight: int = m.sight(npc._eye,p.foot)
		if sight==0: occluded += 1
		if sight==1 and m.player.distance_to(p.foot)>8 and _target(h,id).get("actor")==id: far = id
	h.observations.motion = [moving,far,occluded,m.player,npc._eye,c.player_combat.drawn_intent()]
	h.check("walking with genuine street support",true,moving.size()>0)
	if not h.result().ok: return
	if not far.is_empty():
		_target(h,far)
		await h.frames(2)
		if h.rendered: await h.capture(h.host,"walking")
		await use._press(h,KEY_3)
		await h.frames(68)
		_target(h,far)
		var cues: int = h.host.controller.providers.creation_art.click_submissions
		var too_far := await use._click_entrance(h)
		h.observations.far = too_far
		h.check("far mobile",true,too_far.get("notice_key")=="too_far" and too_far.reason=="You are too far away...")
		if h.rendered:
			await h.capture(h.host,"far")
			var notice: Dictionary = h.shell.gameplay_hud.notices.announcement.duplicate()
			h.observations.distance_notice = notice
			h.check("DFU distance text and duration",true,notice.get("key")=="interaction.too_far" and notice.text==too_far.reason and is_equal_approx(notice.until-notice.last,1.5))
			h.check("no activation cue or focus capture",true,cues==h.host.controller.providers.creation_art.click_submissions and h.shell.windows.top().is_empty() and c.gates.gameplay_input())
	else: h.check("visible distant mobile",true,false)
	if not h.result().ok: return
	var chosen := ""
	var start := Vector3.ZERO
	for id: String in moving:
		if not npc.actors.has(id): continue
		var p: Dictionary = m.poses[id]
		if not p.walking: continue
		for dir: Vector3 in m.DIRECTIONS:
			if dir.dot(p.facing)<0: continue
			var stand: Vector3 = m.support(p.foot+dir*3.8)
			if not stand.is_finite() or not m.clear_segment(id,p.foot,stand): continue
			chosen = id
			start = stand
			break
		if not chosen.is_empty(): break
	h.check("approach clearance",true,not chosen.is_empty())
	if not h.result().ok: return
	var token: Dictionary = npc.actors[chosen].token
	var row: Dictionary = npc.actors[chosen]
	var pose: Dictionary = m.poses[chosen]
	if not await terrain._place(h,start.x,start.z,0): return
	_target(h,chosen)
	await h.frames(3)
	h.key(KEY_W,true)
	for i in 75:
		await h.frames(1)
		_target(h,chosen)
		if Vector2(m.player.x-pose.foot.x,m.player.z-pose.foot.z).length()<2.0: break
	h.key(KEY_W,false)
	await h.frames(5)
	var hit := _target(h,chosen)
	h.observations.near = [row.duplicate(true),pose.duplicate(),m.player,hit,npc._calm,c.player_combat.drawn_intent(),m.sight(npc._eye,pose.foot)]
	h.check("calm visible idle",true,row.idle and not pose.walking and pose.foot==pose.goal and hit.get("civilian")==token)
	if not h.result().ok: return
	if h.rendered:
		var notices: RefCounted = h.shell.gameplay_hud.notices
		for frame in 105:
			if notices.announcement.is_empty(): break
			await h.frames(1)
		h.observations.distance_expired = notices._last_time-h.observations.distance_notice.last
		h.check("natural dismissal while idling",true,notices.announcement.is_empty() and h.observations.distance_expired>=1.49 and row.idle and c.gates.gameplay_input())
		if not h.result().ok: return
		await h.frames(2)
		await h.capture(h.host,"idle")
	var toward: Vector3 = (pose.foot-m.player).normalized()
	h.aim(npc._eye+Vector3(toward.x,0,toward.z).rotated(Vector3.UP,deg_to_rad(80)))
	await h.frames(3)
	h.check("outside screen still protected",true,not npc._hidden(pose.foot) and m.sight(npc._eye,pose.foot)==1)
	_target(h,chosen)
	await h.frames(2)
	if not h.result().ok: return
	var random_before: Dictionary = c.randomness.snapshot()
	var projection: Dictionary = npc.subject(token)
	projection.name = "Detached"
	h.check("detached reads never roll",true,npc.subject(token).name!="Detached" and random_before==c.randomness.snapshot())
	var info := await use._click_entrance(h)
	h.observations.description = info
	h.check("ordinary Info",true,info.reason.contains(npc.subject(token).name) and not row.hold and c.gates.gameplay_input() and not c.conversation.busy())
	if not h.result().ok: return
	if h.rendered: await h.capture(h.host,"description")
	await use._press(h,KEY_4)
	if not _bind(h): return
	var accepted := await use._click_entrance(h)
	h.check("controlled dialogue from Talk",true,accepted.ok and provider.spoken.size()==1 and provider.spoken[0][1]==npc.subject(token) and provider.spoken[0][2]=="talk")
	if not h.result().ok: return
	var held: Vector3 = pose.foot
	provider.threat = true
	_sky(h,false)
	await h.frames(12)
	h.check("conversation holds through night",true,npc.current(token) and held==pose.foot and row.hold)
	_sky(h,true)
	h.check("checked release",true,npc.release_dialogue(provider,token))
	await h.frames(3)
	h.check("threat resumes movement",true,not row.idle)
	provider.threat = false
	await h.frames(2)
	h.check("calm again",true,row.idle)
	if not h.result().ok: return
	for combo in [[KEY_2,"grab"],[KEY_4,"talk"]]:
		await use._press(h,combo[0])
		_target(h,chosen)
		var result: Dictionary = await use._click_entrance(h)
		h.check("selected "+combo[1],true,result.ok and provider.spoken.back()[0]==token and provider.spoken.back()[2]==combo[1] and npc.release_dialogue(provider,token))
		if not h.result().ok: return
	await use._press(h,KEY_1)
	await use._click_entrance(h)
	h.check("no steal side effect",true,not row.person.attempted and provider.spoken.size()==3)
	var middle: Vector3 = npc._eye.lerp(pose.foot+w.spatial.translation+Vector3.UP,0.5)
	var obstacle := _wall(h,middle,Vector3(0.4,2.0,0.4))
	await h.frames(3)
	h.check("wall blocks idle and targeting",true,not row.idle and _target(h,chosen).get("actor")!=chosen and not c.interactions._current(hit))
	obstacle.free()
	await h.frames(2)
	h.check("drawn weapon",true,c.player_combat.request_ready().ok)
	await h.frames(3)
	h.check("drawn releases calm",true,not row.idle)
	provider.immobilized = chosen
	await h.frames(3)
	var still: Vector3 = pose.foot
	var blocked: int = row.failures
	await h.frames(12)
	h.check("no failure while immobilized",true,pose.foot==still and row.failures==blocked and pose.goal==still)
	var pause: int = c.gates.acquire("pedestrian-probe",w._scope,["simulation"])
	var frozen: Dictionary = npc.persistence.snapshot()
	await h.frames(5)
	h.check("pause gates all motion",frozen,npc.persistence.snapshot())
	c.gates.release(pause,"pedestrian-probe")
	provider.immobilized = ""
	h.check("sheath again",true,c.player_combat.request_ready().ok)
	if not h.result().ok: return
	await _blocked(h,chosen)

func _blocked(h, id: String) -> void:
	var c: RefCounted = h.core
	var npc: RefCounted = c.civilians
	var m: RefCounted = npc.motion
	var p: Dictionary = m.poses[id]
	var row: Dictionary = npc.actors[id]
	var w: RefCounted = c.world
	provider.beast = true
	var held: Vector3 = p.foot
	var obstacle := _wall(h,held+w.spatial.translation+Vector3.UP,Vector3(0.25,1.6,0.25))
	await h.frames(165)
	h.observations.stuck = [row.failures,p.foot,npc.current(row.token),npc._hidden(p.foot)]
	h.check("visible persistent blockage waits",true,npc.current(row.token) and row.failures>=npc.policy.failures and p.foot==held and p.goal==held)
	obstacle.free()
	await h.frames(45)
	h.check("route recovered without teleport",true,p.foot.distance_to(held)>0.05 and p.foot.distance_to(held)<1.6 and row.failures==0)
	provider.beast = false
	if not h.result().ok: return
	var old: Dictionary = w.spatial._policy
	var generation: int = w.spatial.generation()
	w.spatial._policy = old.merged({"horizontal_m":1.0,"vertical_m":0.5},true)
	var before: Vector3 = p.foot
	h.key(KEY_S,true)
	await h.frames(22)
	w.spatial._policy = old
	h.key(KEY_S,false)
	await h.frames(5)
	h.check("rebased same actor",true,w.spatial.generation()>generation and p.foot.distance_to(before)<1.0 and npc.current(row.token) and npc.visuals.live[id].area.global_position.distance_to(p.foot+w.spatial.translation)<0.001)
	h.check("departure resumes walking",true,not row.idle and p.foot!=before)
	if not h.result().ok: return
	if h.rendered: await h.capture(h.host,"resume")
	await _watch(h)

func _watch(h) -> void:
	var npc: RefCounted = h.core.civilians
	var m: RefCounted = npc.motion
	var w: RefCounted = h.core.world
	var terrain := preload("res://tests/terrain_play_cases.gd").new()
	# Retire at night by turning away. The stock seed has watch rolls
	# at 35 and 45, without adjusting the role selector.
	_sky(h,false)
	var pos := _position(h)
	for yaw in [0.0,90.0,180.0,-90.0]:
		h.shell.view.place_facing(w._scope,{"version":1,"yaw":yaw,"pitch":0.0})
		await h.frames(16)
	h.check("night clears by visibility",true,npc.actors.is_empty() and m.poses.is_empty() and m._buckets.is_empty())
	if not h.result().ok: return
	_sky(h,true)
	h.shell.view.place_facing(w._scope,{"version":1,"yaw":0.0,"pitch":0.0})
	if not await _fill(h,24): return
	var watch := ""
	var point := Vector3.ZERO
	for id: String in npc.actors:
		if npc.actors[id].person.role!="watch": continue
		var pose: Dictionary = m.poses[id]
		for dir: Vector3 in m.DIRECTIONS:
			var stand: Vector3 = m.support(pose.foot+dir*2.15)
			if not stand.is_finite() or not m.clear_segment(id,pose.foot,stand): continue
			watch = id
			point = stand
			break
		if not watch.is_empty(): break
	h.observations.watch = [watch,pos,npc._serial]
	h.check("stock watch",true,not watch.is_empty())
	if not h.result().ok: return
	if not await terrain._place(h,point.x,point.z,0): return
	_target(h,watch)
	await h.frames(4)
	var row: Dictionary = npc.actors[watch]
	h.check("watch idle and no hostility",true,row.idle and npc.visuals.live[watch].record==5 and row.person.archive==399 and not h.core.sensing.civilian_threat(w._scope,h.core.player_actor,18.0).blocked)
	if h.rendered: await h.capture(h.host,"watch")
	h.check("conversion keeps actor",watch,provider.commit(npc,row.token,"conversion").get("actor",""))
	h.check("no civilian vacancy or abandoned claims",true,npc.vacancies.is_empty() and not m.poses.has(watch) and not npc.current(row.token))

func _edge_cases(h, terrain) -> void:
	var c: RefCounted = h.core
	var npc: RefCounted = c.civilians
	var w: RefCounted = c.world
	var m: RefCounted = npc.motion
	if not _bind(h) or not await _fill(h,24): return
	var former: Dictionary = npc.actors.values()[0].token
	h.check("committed edge vacancy",true,provider.commit(npc,former,"death").get("actor")==former.actor)
	if not h.result().ok: return
	# Pick the east block which will actually leave WORLD's 128 m
	# lookahead. The adjacent central block stays loaded in the west.
	var stale := {}
	for actor: String in npc.actors:
		if m.block(m.poses[actor].foot).box.position.x>40:
			stale = npc.actors[actor].token
			break
	h.check("eastern assignment",true,not stale.is_empty())
	if not h.result().ok: return
	var start: Vector3 = m.poses[stale.actor].foot
	var first: Dictionary = m.block(start)
	provider.suppressed = true
	# Drop a real obstruction across the remaining stride. Validate a second
	# clear direction before the test, leaving the choice of turn with NPC.
	var detour := false
	for id: String in npc.actors:
		var p: Dictionary = m.poses[id]
		if p.foot.distance_to(p.goal)<1.3: continue
		var at: Vector3 = p.foot
		var forward: Vector3 = p.facing
		var other: Vector3 = m.support(at-forward*m.STEP)
		if not other.is_finite() or not m.clear_segment(id,at,other): continue
		var wall := _wall(h,at+forward*0.65+w.spatial.translation+Vector3.UP,Vector3(0.26,1.5,0.26))
		for frame in 90:
			await h.frames(1)
			if p.facing!=forward and p.foot.distance_to(at)>0.35: break
		h.observations.detour = [id,at,forward,p.foot,p.facing]
		detour = p.facing!=forward and p.foot.distance_to(at)>0.35 and (p.foot-at).dot(forward)<0.4
		wall.free()
		break
	h.check("turn around solid obstruction",true,detour)
	if not h.result().ok: return
	if not await terrain._place(h,51.2,710.4,180): return
	if not await _settle_streets(h,"central"): return
	if not await terrain._place(h,-153.6,710.4,180): return
	if not await _settle_streets(h,"western"): return
	await h.frames(8)
	h.observations.streaming = [first.assignment,m.block(start).get("assignment",-1),npc.town,npc.vacancies.duplicate(),npc.actors.size(),m.poses.size(),npc.visuals._spare.size()]
	h.check("actual assignment lost",true,npc.town==SITE and m.block(start).is_empty() and not npc.current(stale) and not m.poses.has(stale.actor) and not npc.visuals.live.has(stale.actor))
	h.check("streaming preserves vacancy",true,npc.vacancies=={SITE:1} and m._buckets.values().all(func(cell):return not cell.has(stale.actor)))
	if not h.result().ok: return
	_sky(h,false)
	await h.frames(15)
	_sky(h,true)
	await h.frames(15)
	h.check("night and dawn keep reservation",true,npc.vacancies=={SITE:1} and npc.actors.is_empty())
	if not h.result().ok: return
	if not await terrain._place(h,48.5,612.0,0): return
	if not await _settle_streets(h,"boundary"): return
	if not await terrain._walk(h,"walk out",Vector3.FORWARD,6.0,KEY_W,0): return
	h.observations.departed = [npc.town,npc.actors.size(),m._buckets.size(),npc.visuals._spare.size(),npc.visuals.live.size(),npc.visuals._images.size()]
	h.check("walked out and released scene",true,npc.town.is_empty() and npc.actors.is_empty() and npc.vacancies=={SITE:1} and m._buckets.is_empty() and npc.visuals._spare.is_empty() and npc.visuals._images.is_empty())
	if not h.result().ok: return
	if not await terrain._walk(h,"walk back",Vector3.BACK,6.0,KEY_S,0): return
	h.check("foot return during suppression",true,npc.town==SITE and npc.vacancies.is_empty() and npc.actors.is_empty())
	provider.suppressed = false
	if not await _fill(h,24): return
	h.check("new leases",true,not npc.current(stale) and not npc.actors.has(former.actor) and provider.commit(npc,stale,"death").is_empty())
