extends "res://tests/ph_visit_checks.gd"
## Force rare selections using only package/loose definitions. All resulting
## units still originate in fresh WORLD/NPC assignment and checked Grab.
const Mods = preload("res://tests/ph_crossing_mods.gd")
const Reading = preload("res://tests/reading_inventory_cases.gd")
const KEY := "special.loot"
const PROVENANCE := {"source":"controlled inventory course"}
const POWERS := {"regular-014":140,"regular-035":135,"regular-027":115,"regular-018":113}
const BASES := {"book":"book-0","map":"dfu-item-287","recipe":"recipe-221871","candle":"dfu-item-269","plant":"dfu-item-008","dose":"potion-221871"}
var forced := POWERS.duplicate()
var witness := {}
var candle := {}
var retired := []
var retained := []
var _reading := Reading.new()

static func _pool(id: String, profile: String) -> Dictionary:
	return {"id":id,"value":{"kind":"pool","schema":"loot-v1","provider":"item.generated-v1","candidates":[profile],"provenance":PROVENANCE}}

static func _stage(id: String, count := 1) -> Dictionary:
	return {"id":id,"pool":id,"mode":"guaranteed","count":count,"chance":100,"provenance":PROVENANCE}

func install(mods: RefCounted, mode: String) -> bool:
	if mode != "special-items" and not mode.begins_with("book-") and not load("res://tests/enchanted_inventory_cases.gd").install(mods): return false
	var root: String = mods.root.path_join("Mods/SpecialLoot")
	var manifest := {"manifest_version":1,"id":KEY,"name":"Special loot course","version":"1.0.0",
		"capabilities":["data.loot-v1"],"content":["add.json","profiles.json"]}
	var pools := []
	var stages := []
	if mode == "book-info-mod" and not Reading.install_info(mods): return false
	if mode.begins_with("book-"):
		forced.clear()
		var profiles := Reading.INFO_BOOKS
		if mode.begins_with("book-reader-"):
			profiles = ["book-61","book-42","book-0","book-8"]
			if mode not in ["book-reader-stock","book-reader-load"] and not Reading.install(mods,mode): return false
		for profile in profiles:
			pools.append(_pool("sample-"+profile,profile))
			stages.append(_stage("sample-"+profile))
	for name: String in BASES:
		if mode.begins_with("book-") and name not in ["recipe","dose","candle"]: continue
		pools.append(_pool("sample-"+name,BASES[name]))
		if name != "dose": stages.append(_stage("sample-"+name,3 if name == "candle" else 1))
	if mode == "quick-loose":
		for spec in [["filled",["1","10"],[1,2],1],["explicit",["25"],[1],1],["bottles",["potion-239524","potion-4975678"],[3,1],3],["batch",["dfu-item-009"],[1],5]]:
			var pool := "sample-"+str(spec[0])
			pools.append({"id":pool,"value":{"kind":"pool","schema":"loot-v1","provider":"item.filled-trap-v1" if spec[3]==1 else "item.alchemy-v1","candidates":spec[1],"weights":spec[2],"quantity":spec[3],"provenance":PROVENANCE}})
			stages.append(_stage(pool))
		pools.append(_pool("sample-drug","dfu-item-078"))
		stages.append(_stage("sample-drug",2))
		for name in ["oghma","masque","star","rose","skull"]: stages.append(_stage("fixed-"+name))
	if mode == "special-powers":
		var events := {"equipped":{"attribute":"agility","amount":1,"minutes":30},"unequipped":{"attribute":"agility","amount":2,"minutes":30}}
		if not Mods._put(mods.root.path_join("Overrides/events.json"),Mods.envelope("item.loot","catalog","patch",[{"id":"regular-035","value":{"events":events}}])): return false
		forced.merge({"regular-022":133,"regular-029":136,"regular-013":140,"regular-030":269})
		for name in ["namira","razor","star","molag","wabbajack"]: stages.append(_stage("fixed-"+name))
	if mode.begins_with("quick-"):
		forced.merge({"regular-013":140,"regular-030":269})
		if mode == "quick-play": forced["regular-015"] = 135
		pools.append(_pool("sample-ward","potion-221117"))
		stages.append(_stage("sample-dose",7))
		stages.append(_stage("sample-ward"))
	for id: String in forced:
		var pool := "fixed-"+id
		var base := "base-"+id
		pools.append(_pool(base,"dfu-item-"+str(forced[id])))
		pools.append({"id":pool,"value":{"kind":"pool","schema":"loot-v1","provider":"item.magic-v1","candidates":[id],
			"groups":{"0":[base],"1":[base if forced[id] != 269 else "magic-player-weapons"],"2":[base if forced[id] < 132 else "magic-player-weapons"]},"provenance":PROVENANCE}})
		stages.append(_stage(pool,7 if mode.begins_with("quick-") and id == "regular-014" else 1))
	var patch := [{"id":"ph-ordinary-treasure","value":{"stages":stages}},
		{"id":"dungeon-thief-loot","value":{"stages":[_stage("sample-dose",2)]}}]
	if not Mods._put(root.path_join("mod.json"),manifest): return false
	if not Mods._put(root.path_join("add.json"),Mods.envelope("item.loot","catalog","add",pools)): return false
	if not Mods._put(root.path_join("profiles.json"),Mods.envelope("item.loot","catalog","patch",patch)): return false
	if mode == "special-mod":
		# Replace a real installed choice and two stock policies at loose precedence.
		var disabled := {}
		for category in preload("res://scripts/data/loot.gd").ORDER: disabled[category] = 0
		var loose := [{"id":"dungeon-archer-table","value":{"gold":[0,0],"chances":disabled}},
			{"id":"dungeon-archer-loot","value":{"stages":[]}},
			{"id":"sample-plant","value":{"candidates":["dfu-item-009"]}},
			{"id":"regular-014","value":{"powers":[{"trigger":"used","spell":"classic-spell-004","cost":7}]}}]
		if not Mods._put(mods.root.path_join("Overrides/loot.json"),Mods.envelope("item.loot","catalog","patch",loose)): return false
		var spec := {"fuel":24,"interval_ms":25000,"range":8,"energy":1.2,"color":"ffc084","waterproof":true,"warning":4,"depleted":"The candle goes out."}
		if not Mods._put(mods.root.path_join("Overrides/candle.json"),Mods.envelope("item.construction","profiles","patch",[{"id":"dfu-item-269","value":{"special":spec}}])): return false
		if not Reading.install(mods): return false
	return Mods._enable(mods,KEY)

func _corpse(h) -> bool:
	var c: RefCounted = h.core
	for entry: Dictionary in c.world.population.state.sources.values():
		if entry.archetype == "dungeon-thief" and entry.status == "assigned":
			subject = entry.actor
			break
	h.check("real Thief supplied",true,not subject.is_empty())
	if subject.is_empty(): return false
	if not await _kill(h): return false
	var bottles: Array = c.items.collections._records(remains.container).filter(func(r): return r.profile == BASES.dose)
	h.check("supplement doses on corpse",2,bottles.size())
	for row: Dictionary in bottles:
		if not await _take(h,remains.corpse,row): return false
	var inv: RefCounted = h.shell.inventory_view
	if not h.shell.open_inventory().ok: return false
	await h.frames(2)
	var doses: Array = c.items.collections._records(inventory).filter(func(r): return r.profile == BASES.dose)
	h.check("same unknown contents merge",true,doses.size() == 1 and doses[0].quantity == 2 and not doses[0].state.knowledge.identity)
	if doses.size() != 1: return false
	var bottle: Dictionary = doses[0]
	inv.set_mode("use")
	await h.frames(2)
	var target: Dictionary = inv._capture(bottle,inv.context)
	var used: Dictionary = inv.activate(target)
	h.check("unknown dose commits","drank",used.get("kind"))
	if not used.ok:
		h.observations.drink_failure = used
		return false
	h.check("late dose rejected",false,inv.activate(target).ok)
	if not inv.feedback.is_empty(): inv.dismiss_feedback()
	inv.close()
	await h.frames(2)
	var one: Dictionary = c.items.inspect(c.gates.session,bottle.id)
	h.check("exact remaining dose",1,one.get("record",{}).get("quantity"))
	return one.ok

class Submerged extends Node:
	func spatial_context(_ticket, _frame, _position, _excluded) -> Dictionary:
		return {"ok":true,"water":{"pool":"test"}}

func _measure_light(h, active: bool) -> void:
	var c: RefCounted = h.core
	var light: RefCounted = c.items.light
	var start := Time.get_ticks_usec()
	for i in 100:
		var packet: Dictionary = c.calendar_interval(h.shell,1000000)
		light.advance(packet)
	var cost := Time.get_ticks_usec()-start
	h.check("light measurement ends as started "+str(active),active,not light.active.is_empty())
	h.observations["light_100_intervals_us_"+str(active)] = cost

func _fuel(h, id: Dictionary) -> bool:
	var c: RefCounted = h.core
	var a: RefCounted = c.items
	var light: RefCounted = a.light
	var scope: String = c.gates.session
	var current: Dictionary = a.inspect(scope,id).record
	var policy: Dictionary = a.definition(current.profile).record.value.special
	var period := int(policy.interval_ms)*1000000
	var s: Dictionary = current.state.resources
	var step := period-int(s.progress_ms)*1000000-int(s.progress_ns)-1
	var packet: Dictionary = c.calendar_interval(h.shell,step)
	h.check("elapsed clock grant",true,not packet.is_empty() and step > 0)
	if packet.is_empty() or step <= 0: return false
	light.advance(packet)
	light.advance(packet)
	var end: Dictionary = a.inspect(scope,id).record
	h.check("one ns short and no double charge",[s.fuel,int(policy.interval_ms)-1,999999],[end.state.resources.fuel,end.state.resources.progress_ms,end.state.resources.progress_ns])
	light.advance(c.calendar_interval(h.shell,1))
	end = a.inspect(scope,id).record
	h.check("exact fuel boundary",[int(s.fuel)-1,0,0,current.condition],[end.state.resources.fuel,end.state.resources.progress_ms,end.state.resources.progress_ns,end.condition])
	# Synchronous controlled LOC wet point. No pose, actor or player save edit.
	var assembly: Node = c.placement.assembly
	var wet := Submerged.new()
	c.placement.assembly = wet
	light.advance(c.calendar_interval(h.shell,1))
	var extinguished: bool = light.active.is_empty()
	var inv: RefCounted = h.shell.inventory_view
	var underwater: Dictionary = {} if policy.waterproof else a.use_item(inv.requester.get_ref(),inv._capture(a.inspect(scope,id).record,inv.context))
	c.placement.assembly = assembly
	wet.free()
	h.check("resolved immersion rule",not policy.waterproof,extinguished)
	if not policy.waterproof:
		h.check("underwater relighting refused","submerged",underwater.get("kind"))
		if not a.use_item(inv.requester.get_ref(),inv._capture(a.inspect(scope,id).record,inv.context)).ok: return false
	var notice: Dictionary = light.advance(c.calendar_interval(h.shell,period*int(policy.fuel)))
	h.check("exhaust retires only spent unit",true,not notice.is_empty() and light.active.is_empty() and not a.inspect(scope,id).ok)
	return light.active.is_empty()

func _mixed_drop(h, second: Dictionary, other: Dictionary) -> bool:
	var c: RefCounted = h.core
	var a: RefCounted = c.items
	var inv: RefCounted = h.shell.inventory_view
	if not h.shell.open_inventory().ok: return false
	inv.set_mode("use")
	await h.frames(2)
	var lamp: Dictionary = a.inspect(c.gates.session,second.id).record
	if not inv.activate(inv._capture(lamp,inv.context)).ok: return false
	if not await h.dismiss_light_notice(): return false
	inv.set_mode("remove")
	await h.frames(2)
	lamp = a.inspect(c.gates.session,second.id).record
	var dropped: Dictionary = inv.activate(inv._capture(lamp,inv.context),1)
	h.check("drop active light",true,dropped.ok and dropped.has("pile"))
	if not dropped.ok or not dropped.has("pile"):
		h.observations.failure = dropped
		return false
	abandoned = dropped.pile
	h.check("transfer douses",true,a.light.active.is_empty() and a.inspect(c.gates.session,second.id).record.state.resources.lit == 0)
	await h.frames(2)
	var sent: Dictionary = inv.activate(inv._capture(a.inspect(c.gates.session,other.id).record,inv.context),1)
	h.check("second item into same dropped pile",true,sent.ok)
	if not sent.ok:
		h.observations.failure = sent
		return false
	inv.close()
	await h.frames(3)
	var contents: Array = a.collections._records(abandoned.container)
	h.check("distinct dropped items",2,contents.size())
	retired.append_array(contents.map(func(r): return r.id))
	var instance: Area3D = h.shell.interaction_targets.instances.get(abandoned.id)
	if instance == null or not _activate(h,abandoned.id,instance.global_position): return false
	h.check("reopened mixed pile",abandoned.container,inv.context.get("remote",{}).get("inventory"))
	inv.close()
	await h.frames(2)
	return true

func _lights(h, candles: Array, other: Dictionary) -> bool:
	var c: RefCounted = h.core
	var a: RefCounted = c.items
	var inv: RefCounted = h.shell.inventory_view
	_measure_light(h,false)
	if h.rendered: await h.capture(h.host,"before-candle")
	if not await _mixed_drop(h,candles[1],other): return false
	if not h.shell.open_inventory().ok: return false
	inv.set_mode("use")
	await h.frames(2)
	var before: int = inv._generation
	for i in 4: await h.host.get_tree().process_frame
	h.check("idle inventory did not rebuild",before,inv._generation)
	if h.stage == "special-items":
		if not await load("res://tests/inventory_refresh_cases.gd").new().measure(h): return false
		before = inv._generation
	var refresh_start := Time.get_ticks_usec()
	h.shell.render()
	h.observations.inventory_refresh = {"elapsed_us":Time.get_ticks_usec()-refresh_start,"visible_buttons":inv.buttons.size(),"carried_entries":a.collections._records(inventory).size()}
	h.check("one explicit redraw",true,inv._generation > before)
	var slots: Dictionary = a.equipment._actors[actor].items.duplicate(true)
	candle = candles[0].id
	for r: Dictionary in [candles[0],candles[2]]:
		var item: Dictionary = a.inspect(c.gates.session,r.id).record
		var target: Dictionary = inv._capture(item,inv.context)
		var used: Dictionary = inv.activate(target)
		h.check("one active source "+r.id.number,"lit",used.get("kind"))
		if not used.ok or not await h.dismiss_light_notice(): return false
		h.check("paused source uses no fuel",0,a.inspect(c.gates.session,r.id).record.state.resources.progress_ms)
		h.check("no occupied hand",slots,a.equipment._actors[actor].items)
		h.check("exact active source",a._id_key(r.id),a.light.active)
	h.check("one visible source",true,is_instance_valid(h.shell._carried_light))
	h.check("resolved initial fuel",24 if h.stage == "special-mod" else 20,a.inspect(c.gates.session,candle).record.state.resources.fuel)
	inv.close()
	await h.frames(9)
	_measure_light(h,true)
	if h.rendered: await h.capture(h.host,"holy-candle")
	if not _fuel(h,candles[2].id): return false
	if not h.shell.open_inventory().ok: return false
	inv.set_mode("use")
	await h.frames(2)
	var first: Dictionary = a.inspect(c.gates.session,candle).record
	if not inv.activate(inv._capture(first,inv.context)).ok: return false
	if not await h.dismiss_light_notice(): return false
	inv.close()
	await h.frames(5)
	var current: Dictionary = a.inspect(c.gates.session,candle).record
	h.check("ordinary fraction advances",true,current.state.resources.progress_ms > 0)
	if not h.shell.open_inventory().ok: return false
	inv.set_mode("use")
	await h.frames(2)
	current = a.inspect(c.gates.session,candle).record
	var doused: Dictionary = inv.activate(inv._capture(current,inv.context))
	h.check("douse retains fraction","doused",doused.get("kind"))
	if not await h.dismiss_light_notice(): return false
	var off: Dictionary = a.inspect(c.gates.session,candle).record
	h.check("no reset on douse",current.state.resources.progress_ms,off.state.resources.progress_ms)
	var lit: Dictionary = inv.activate(inv._capture(off,inv.context))
	h.check("relight exact unit","lit",lit.get("kind"))
	if not await h.dismiss_light_notice(): return false
	inv.close()
	await h.frames(3)
	return lit.ok

func setup(h) -> bool:
	var c: RefCounted = h.core
	actor = c.player_actor
	inventory = c.interactions._context.inventory.duplicate(true)
	prior = c.world._state.visit.duplicate(true)
	treasure = c.world.treasure.records.duplicate(true)
	h.check("all eight forced piles",8,treasure.size())
	h.check("locked session rejects another candidate","locked",c.items.definitions.preparation_gate().get("kind"))
	if h.stage == "special-mod":
		var patched: Dictionary = c.items.loot.definition("sample-plant","pool").record
		h.check("loose winner on installed pool","@loose",patched.fields.candidates.provider)
		var enemy: Dictionary = c.items.loot.definition("dungeon-thief-loot","profile").record
		h.check("installed enemy stage wins",KEY,enemy.fields.stages.provider)
		var archers := 0
		for resident: Dictionary in c.enemies._residents.values():
			if resident.request.archetype != "dungeon-archer": continue
			archers += 1
			var gear: Array = c.items.collections._records(resident.inventory)
			h.check("opt-out preserves outfit without filler "+resident.actor,true,gear.any(func(r): return r.state.equipped) and gear.all(func(r): return not r.state.enchanted and r.kind in ["weapon","armor","ammo"]))
		h.check("real archer opt-out",true,archers > 0)
	var pile: Dictionary = treasure.values()[0]
	var rows: Array = c.items.collections._records(pile.container)
	if h.stage == "book-info-entry":
		for row: Dictionary in rows:
			if row.profile == "book-84" and await _take(h,pile.id,row):
				return await _reading.entry(h,row)
		return false
	if h.stage.begins_with("book-reader-"):
		for row: Dictionary in rows:
			if row.kind=="book" and not await _take(h,pile.id,row): return false
		return await load("res://tests/book_reader_cases.gd").new().books(h)
	if h.stage.begins_with("book-info"):
		for row: Dictionary in rows:
			if row.profile in Reading.INFO_BOOKS or row.profile in [BASES.recipe,BASES.candle]:
				if not await _take(h,pile.id,row): return false
		return await _reading.info(h)
	var selected := {}
	var candles := []
	for r: Dictionary in rows:
		var power: String = r.state.provenance.get("enchantment","")
		if power in forced and r.profile == "dfu-item-"+str(forced[power]): selected[power] = r
		if r.state.enchanted: continue
		if r.profile == BASES.candle: candles.append(r)
		if r.profile in [BASES.book,BASES.map,BASES.recipe,"dfu-item-009" if h.stage == "special-mod" else BASES.plant]: selected[r.kind] = r
	h.check("authored powers, readable copies and light",true,selected.has_all(forced.keys()+["book","map","recipe","ingredient"]) and candles.size() >= 3)
	if selected.size() < forced.size()+4 or candles.size() < 3: return false
	var weight: Dictionary = c.items.capacity.unit_weight(selected.map,{"quantum_nanokg":1000000})
	h.check("physical map with explicit no encumbrance",[250000000,0],[selected.map.weight_nanokg,weight.get("value")])
	for other: Dictionary in treasure.values().slice(1):
		for r: Dictionary in c.items.collections._records(other.container):
			if r.state.enchanted: retired.append(r.id)
	h.check("untouched enchanted drops",true,retired.size() >= 28)
	if h.stage == "special-powers":
		for power: String in forced:
			if not await _take(h,pile.id,selected[power]): return false
		for item: Dictionary in rows:
			if item.state.provenance.get("enchantment","").begins_with("artifact-"):
				if not await _take(h,pile.id,item): return false
		return await load("res://tests/enchanted_inventory_cases.gd").new().run(h)
	if not await _reading.remote(h,pile.id,selected.book): return false
	for r: Dictionary in selected.values()+candles.slice(0,3):
		if not await _take(h,pile.id,r):
			h.observations.failure = [r.profile,r.state]
			return false
	if not await _corpse(h): return false
	if not await _reading.run(h): return false
	if not await _lights(h,candles,selected.ingredient): return false
	if h.stage == "special-items": return true
	if not await load("res://tests/enchanted_inventory_cases.gd").new().run(h): return false
	retained = [candle,selected.book.id,selected.recipe.id]
	witness = {"candle":candle,"retired":retired,"retained":retained,"mixed":abandoned.id}
	h.observations.special = witness
	return true

func check_outside(h) -> void:
	var a: RefCounted = h.core.items
	h.check("mixed drop dormant",true,h.core.world.piles.records.has(abandoned.id))
	h.check("untouched enchantments dormant",true,retired.all(func(id): return a.inspect(h.core.gates.session,id).ok))
	h.check("carried sources survive",true,retained.all(func(id): return a.inspect(h.core.gates.session,id).ok))

func before_retry(h) -> void:
	possession_before = h.core.items._possessions.duplicate(true)
	random_before = h.core.randomness.snapshot().sources

func check_retry(h) -> bool:
	var c: RefCounted = h.core
	for purpose in ["loot","npc-generation","npc-population","world-discovery"]:
		h.check("failed return keeps "+purpose,random_before[purpose],c.randomness.snapshot().sources[purpose])
	h.check("untouched enchantments remain after failed return",true,retired.all(func(id): return c.items.inspect(c.gates.session,id).record == possession_before[c.items._id_key(id)]))
	h.check("reservation retained",true,c.world.visit.reserving())
	return c.world.visit.reserving()

func check_return(h) -> void:
	var c: RefCounted = h.core
	h.check("reservation released",false,c.world.visit.reserving())
	h.check("mixed drop retired",false,c.world.piles.records.has(abandoned.id))
	h.check("untouched enchantments retired",true,retired.all(func(id): return not c.items.inspect(c.gates.session,id).ok))
	h.check("same carried copies",true,retained.all(func(id): return c.items.inspect(c.gates.session,id).ok))
	h.check("one active partly spent carried light",c.items._id_key(candle),c.items.light.active)

func verify_restored(h) -> void:
	_reading.verify_restored(h)
	load("res://tests/enchanted_inventory_cases.gd").verify_restored(h)
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(h.sandbox.path_join(h.case_mode+"-result.json"))).observations.special
	abandoned = {"id":data.mixed}
	candle = data.candle
	retained = data.retained
	retired = data.retired
	h.check("cold light index restored",h.core.items._id_key(candle),h.core.items.light.active)
	h.check("cold carried units restored",true,retained.all(func(id): return h.core.items.inspect(h.core.gates.session,id).ok))

func _kill(h) -> bool:
	var c: RefCounted = h.core
	var lab := preload("res://tests/magic_casting_cases.gd").Laboratory.new()
	lab.core = weakref(c)
	var bound: Dictionary = c._validate_vital_bindings([{"role":"controlled-population-setup","owner":"CHAR","lifetime":"session","ready":true,"provider":lab,"vital_intake":"casting-laboratory"}])
	if not bound.ok: return false
	c._vital_bindings.merge(bound.bindings,true)
	var death: Dictionary = lab.set_pool(subject,"health",0)
	for key in bound.bindings: c._vital_bindings.erase(key)
	if not death.ok: return false
	await h.frames(4)
	remains = c.corpses.projection(c.gates.session,subject)
	h.check("actual corpse",true,remains.get("ready",false))
	if not remains.get("ready",false): return false
	var node: CharacterBody3D = c.enemies.placement._bodies[subject].node
	h.check("retained death pose does not collide",[0,0],[node.collision_layer,node.collision_mask])
	h.shell.interaction_targets.synchronize()
	await h.frames(2)
	return true

func stock(h) -> bool:
	var c: RefCounted = h.core
	actor = c.player_actor
	inventory = c.interactions._context.inventory.duplicate(true)
	treasure = c.world.treasure.records.duplicate(true)
	var rows := {}
	var places := {}
	for pile: Dictionary in treasure.values():
		for r: Dictionary in c.items.collections._records(pile.container):
			if r.kind not in ["map","book","ingredient","accessory"]: continue
			rows[r.kind] = r
			places[r.kind] = pile.id
	h.check("unmodified entry yields actual book, map, ingredient and enchantment",true,rows.has_all(["map","book","ingredient","accessory"]))
	if rows.size() != 4: return false
	h.check("zero seed real work", "book-83",rows.book.profile)
	var rolls: Dictionary = c.randomness.snapshot().sources.loot
	for kind: String in rows:
		var row: Dictionary = rows[kind]
		if not await _take(h,places[kind],row): return false
		var taken: Dictionary = c.items.inspect(c.gates.session,row.id)
		h.check("same stock item "+kind,true,taken.ok and taken.record.custody.container == inventory and taken.record.state == row.state)
		if not taken.ok: return false
	var origin := {}
	for resident: Dictionary in c.enemies._residents.values():
		if resident.request.archetype != "dungeon-archer": continue
		for r: Dictionary in c.items.collections._records(resident.inventory):
			if r.kind == "armor" and r.state.enchanted:
				subject = resident.actor
				origin = r.duplicate(true)
				break
		if not origin.is_empty(): break
	h.check("actual stock Archer carries enchanted armor",true,not origin.is_empty())
	if origin.is_empty() or not await _kill(h): return false
	var corpse: Array = c.items.collections._records(remains.container)
	var found := corpse.filter(func(r): return r.id == origin.id)
	var paper := corpse.filter(func(r): return r.kind == "recipe")
	h.check("existing Archer loot survives death",[1,1],[found.size(),paper.size()])
	if found.is_empty() or paper.is_empty(): return false
	h.check("unclaimed power state",origin.state,found[0].state)
	if not await _take(h,remains.corpse,paper[0]): return false
	var power: Dictionary = c.items.enchantments.profile("regular-011").powers[0]
	var school: String = c.items.enchantments.held._definition(power).model.school
	var before: Dictionary = c.actors.magic_context(c.gates.session,actor,[school])
	var price := maxi(5,200*(110-int(before.skills[school]))/100)
	if not await _take(h,remains.corpse,found[0],"equip"): return false
	var taken: Dictionary = c.items.inspect(c.gates.session,origin.id)
	h.check("direct Equip keeps hidden stock power",true,taken.ok and taken.record.state.equipped and not taken.record.state.knowledge.identity and taken.record.state.provenance == origin.state.provenance)
	if not taken.ok: return false
	h.check("held armor pays exactly on direct Equip",price,origin.condition-taken.record.condition)
	var held: Array = c.timed_effects._states.get(actor,{}).values().filter(func(e): return e.origin.get("item") == c.items._id_key(origin.id))
	h.check("one genuine equipped source",1,held.size())
	h.check("inspection, death and transfer do not draw loot",rolls,c.randomness.snapshot().sources.loot)
	if not h.shell.open_inventory().ok: return false
	var inv: RefCounted = h.shell.inventory_view
	inv.set_mode("use")
	await h.frames(2)
	var book: Dictionary = c.items.inspect(c.gates.session,rows.book.id).record
	var read: Dictionary = inv.activate(inv._capture(book,inv.context))
	h.check("stock book opens real content",true,read.ok and is_instance_valid(c.world.readables._view))
	if not read.ok: return false
	await h.frames(2)
	if h.rendered: await h.capture(h.host,"stock-reader")
	c.world.readables.back()
	await h.frames(2)
	inv.close()
	h.observations.stock_loot = {"sources":places,"actor":subject,"gear":origin.profile,"power":origin.state.provenance.enchantment,"paper":paper[0].profile}
	return true
