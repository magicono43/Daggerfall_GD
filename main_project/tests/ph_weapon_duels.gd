extends RefCounted
## Play after the spent-weapon checkpoint. Positions, one learned remedy and
## the defense roll are controlled. Both combatants use their live attacks.
const P = preload("res://tests/ph_weapon_poison.gd")
const Rest = preload("res://tests/ph_rest_cases.gd")
const Roster = preload("res://tests/ph_ambient_roster_cases.gd")
const Lane = preload("res://tests/ph_stronghold_cases.gd")
const Visits = preload("res://tests/ph_visit_checks.gd")
const PLAYER := Vector3(16,38.4,-19.2)
const ANTIDOTE := "starter-cure-poison"
var c: RefCounted
var t := Rest.new()
var scope: String
var hits := []
var cues := {}
var attacks := []
var request := {}

func calendar_activity_current(value: Dictionary) -> bool: return request == value
func calendar_release_current(value: Dictionary) -> bool: return request == value

func icon_encounter(h) -> void:
	c = h.core
	scope = c.gates.session
	t.host = h.host
	t.shell = h.shell
	t.core = c
	t.sandbox = h.sandbox
	t.stage = "marker"
	t.player_level = 2
	var progression: Dictionary = c.actors._actors[c.player_actor].record.progression
	progression.actual_level = 2
	progression.earned_target = 2
	P.verify(h,h.case_mode)
	var actors: Dictionary = h.observations.coatings.back().actors
	var candidates: Array = actors.keys().filter(func(a): return P.source_for(c,a,actors[a][1]).get("kind")=="weapon" and c.enemies.placement._bodies.has(a))
	h.check("available equipped encounter",true,not candidates.is_empty())
	if not h.result().ok: return
	var target: String = candidates.front()
	var saved: RefCounted = c.randomness._active.sources["magic-conditions"]
	var dice := P.Fixed.new()
	dice.maximize = true
	c.randomness._active.sources["magic-conditions"] = dice
	var movement: Node = t.shell.placement
	movement._actor.position = PLAYER+Vector3.UP*(movement._shape.shape.height*0.5+0.01)
	movement._state.position = movement._actor.position
	t.shell.view.place_origin(PLAYER+Vector3.UP*1.55)
	c.physical.component_settled.connect(observe)
	await assault(h,target)
	c.physical.component_settled.disconnect(observe)
	c.randomness._active.sources["magic-conditions"] = saved
	h.observations.duel = {"contacts":hits,"images":attacks,"condition_bounds":dice.bounds}
	if not h.result().ok: return
	var row: Dictionary = c.conditions._states[c.player_actor].values().front()
	h.check("weapon attribution",["weapon",target,actors[target][1].number,"waiting","hidden"],[row.source.kind,row.source.caster,row.source.item,row.state,row.knowledge])
	await P.kill(h,target)
	if h.result().ok: await symptoms(h)
	h.checks.append_array(t.checks)

func check_dock(h, phase: String) -> void:
	var ui: Control = h.shell.vitals_view
	for style in ["labeled","minimal"]:
		h.host.controller.providers.view_composition.select("hud_style",style)
		await h.frames(4)
		ui.refresh()
		h.check("weapon "+phase+" "+style,[0,0,0,0,phase=="symptoms"],[ui._order.size(),ui.passive_effects.size(),ui._effects.get_child_count(),ui._model.overflow,ui.has_disclosed_effects()])
		h.check("no poison name in details",false,str(ui._model.effects).to_lower().contains("nux"))
		if h.rendered and phase=="symptoms": await h.capture(h.host,"weapon-"+style)

func run(h) -> void:
	c = h.core
	scope = c.gates.session
	t.host = h.host
	t.shell = h.shell
	t.core = c
	t.sandbox = h.sandbox
	t.stage = "marker"
	t.player_level = 16
	h.host.set_physics_process(false)
	await symptoms(h)
	h.host.set_physics_process(true)
	if not h.result().ok: return
	var held := await recover(h)
	if held.is_empty() or not h.result().ok: return
	await inventory(h,held)
	if not h.result().ok: return
	h.host.set_physics_process(false)
	var saved: RefCounted = c.randomness._active.sources["magic-conditions"]
	var dice := P.Fixed.new()
	dice.maximize = true
	c.randomness._active.sources["magic-conditions"] = dice
	var movement: Node = t.shell.placement
	movement._actor.position = PLAYER+Vector3.UP*(movement._shape.shape.height*0.5+0.01)
	movement._state.position = movement._actor.position
	t.shell.view.place_origin(PLAYER+Vector3.UP*1.55)
	t.shell.enemy_visuals._audio_rng.seed = 17
	var target := ""
	var candidates: Array = c.world.population.state.sources.values().filter(func(r): return r.archetype in ["dungeon-thief","dungeon-archer"] and c.enemies.sensory_actor(scope,r.actor).ok and P.hp(c,r.actor) > 30)
	for row: Dictionary in candidates:
		var original: Transform3D = c.enemies.placement._bodies[row.actor].node.global_transform
		for i in 6:
			Lane.place(t,row.actor,PLAYER,0.94)
			await t.tick(1,1.0/60.0)
		if c.sensing.protects(row.actor,c.player_actor):
			h.observations.get_or_add("pacified",[]).append(row.actor)
			var body: Dictionary = c.enemies.placement._bodies[row.actor]
			body.node.global_transform = original
			body.position = original.origin
			c.enemies.placement._index_body(row.actor)
			c.enemies.placement._invalidate_pose(row.actor)
			continue
		target = row.actor
		break
	h.check("surviving hostile weapon user",true,not target.is_empty())
	if not target.is_empty():
		c.physical.component_settled.connect(observe)
		await assault(h,target)
		if h.result().ok: await counter(h,target,held)
		c.physical.component_settled.disconnect(observe)
	c.randomness._active.sources["magic-conditions"] = saved
	h.host.set_physics_process(true)
	h.observations.duel = {"contacts":hits,"cues":cues.keys(),"images":attacks,"condition_bounds":dice.bounds}
	h.checks.append_array(t.checks)

func status(h, hidden: bool) -> void:
	var before: Dictionary = c.randomness.snapshot()
	if h.stage=="weapon-icons": await check_dock(h,"waiting" if hidden else "symptoms")
	h.check("stock Status opens",true,h.shell.open_status().ok)
	if not h.shell.status_view.active(): return
	var text: String = h.shell.status_view.model.health
	h.observations["status-hidden" if hidden else "status-active"] = text
	h.check("disclosure after actual symptoms",not hidden,text.contains("Poison symptoms"))
	h.check("no poison name or timer",false,text.to_lower().contains("nux") or text.contains("minutes"))
	h.shell.status_view.proceed()
	await h.frames(2)
	if h.rendered: await h.capture(h.host,"before-onset" if hidden else "after-onset")
	h.shell.status_view.close()
	await h.frames(2)
	h.check("read only Status",before,c.randomness.snapshot())

func symptoms(h) -> void:
	var actor: String = c.player_actor
	var row: Dictionary = c.conditions._states[actor].values()[0]
	var first := P.hp(c,actor)
	await status(h,true)
	if not h.result().ok: return
	# Like magic_conditions_cases.CourseClock, isolate this calendar boundary
	# from continuous NPC movement and attacks while waiting four game minutes.
	request = {"session":scope,"owner":"condition-course","operation":"first-tick","reason":"condition-course","duration_ms":int(row.next_ms)-int(c.calendar.query().timestamp)+1}
	c.calendar._activities[request.owner] = weakref(self)
	var outcome: Dictionary = c.calendar.activity(self,request)
	for i in 100:
		if not c.calendar.pending(): break
		outcome = c.calendar.activity(self,request)
	if outcome.ok and not c.calendar.pending(): outcome = c.calendar.release_activity(self,request)
	c.calendar._activities.erase(request.owner)
	request.clear()
	h.observations.clock = str(outcome).left(220)
	h.check("settle condition deadline",true,outcome.ok and not c.calendar.pending())
	row = c.conditions._states[actor][row.id]
	var loss := first-P.hp(c,actor)
	h.check("attributed first tick after caster death",true,row.sequence == 1 and row.state == "active" and loss in range(2,12) and c.corpses.current(scope,row.source.caster))
	h.observations.tick = [row.sequence,row.state,row.knowledge,loss]
	if not h.result().ok: return
	await status(h,false)
	if not h.result().ok: return
	# Post-save fixture grant. No changes to the opening book or to content.
	var book: Dictionary = c.magic._initialize(scope,actor,[{"spell":ANTIDOTE,"source":"controlled-antidote","protected":true}])
	h.check("cure learned in separate unsaved session",true,book.ok)
	if not book.ok: return
	var selection: Dictionary = c.magic.capture(scope,actor,c.magic._actors[actor].order[0])
	var ready: Dictionary = c.casting.ready(c.magic,selection.intent)
	var used: Dictionary = c.casting.attempt(c.provider,{"session":scope,"actor":actor,"ready":c.casting.ready_context(scope,actor),"origin":"coordinator","sequence":1}) if ready.ok else ready
	h.observations.remedy = str(used).left(250)
	h.check("stock remedy admitted",true,used.ok)
	if not used.ok: return
	for i in 90:
		await t.tick(1,1.0/60.0)
		if not c.casting._casts.has(actor): break
	h.check("cured without refunding damage",true,not c.conditions._states.has(actor) and P.hp(c,actor) == first-loss and c.conditions.capture_ready())
	if h.stage=="weapon-icons": await check_dock(h,"cured")

func recover(h) -> Dictionary:
	var actor := ""
	for row: Dictionary in c.world.population.state.sources.values():
		if row.archetype == "dungeon-orc": actor = row.actor
	var items: Array = c.items._possessions.values().filter(func(i): return i.custody.context == actor and i.state.has("coating"))
	h.check("unused Orc weapon",1,items.size())
	if items.size() != 1: return {}
	var dose: Dictionary = items[0].state.coating.duplicate()
	var id: Dictionary = items[0].id.duplicate()
	var corpse: Dictionary = await P.kill(h,actor)
	if corpse.is_empty(): return {}
	var item: Dictionary = c.items.inspect(scope,id).record
	var v: RefCounted = h.shell.view
	var eye: Vector3 = v.committed_eye
	var pose: Dictionary = v.capture_facing(scope)
	var point: Vector3 = h.shell.interaction_targets.instances[corpse.corpse].global_position
	var ui: RefCounted = h.shell.inventory_view
	var opened := Visits.new()._activate(h,corpse.corpse,point,{},"",true)
	h.check("actual Grab and loot pane",true,opened and ui.active())
	if not ui.active():
		v.place_origin(eye)
		v.place_facing(scope,pose)
		return {}
	var access_eye: Vector3 = v.committed_eye
	h.shell.render()
	v.place_origin(access_eye)
	h.observations.pane = [ui.buttons.keys(),ui.context.remote]
	var token: Dictionary = ui._capture(item,ui.context.remote)
	var key: String = "item-remote-"+id.category+"-"+id.number
	h.check("visible equipped-at-death weapon",true,ui.buttons.has(key))
	if ui.buttons.has(key):
		var shown: String = str(ui._name(item))+" "+str(ui.buttons[key].tooltip_text)
		h.observations.weapon_name = shown
		h.check("no dose or countdown in name or tooltip",true,not shown.to_lower().contains("poison") and not shown.to_lower().contains("nux"))
		ui.buttons[key].grab_focus()
		await h.frames(2)
		if h.rendered: await h.capture(h.host,"unused-weapon")
		v.place_origin(access_eye)
		var cues_before: int = h.host.controller.providers.inventory_art.equip_submissions
		ui.buttons["mode-equip"].pressed.emit()
		h.shell.render()
		v.place_origin(access_eye)
		if ui.buttons.has(key): ui.buttons[key].pressed.emit()
		h.shell.render()
		h.check("one equip cue",cues_before+1,h.host.controller.providers.inventory_art.equip_submissions)
		h.check("stale click refused","stale_ui",ui.activate(token).kind)
		if h.rendered: await h.capture(h.host,"equipped-weapon")
	if not ui.feedback.is_empty(): ui.dismiss_feedback()
	ui.close()
	v.place_origin(eye)
	v.place_facing(scope,pose)
	await h.frames(3)
	var current: Dictionary = c.items.inspect(scope,id).record
	h.check("same unused dose equipped",true,current.state.get("coating") == dose and current.state.equipped and current.custody.container == c.interactions._context.inventory)
	return current

func inventory(h, held: Dictionary) -> void:
	var ui: RefCounted = h.shell.inventory_view
	var actor: String = c.player_actor
	var original: Dictionary = c.items.equipment.player_hand_source(scope,actor,"right").source
	h.check("carried inventory opens",true,h.shell.open_inventory().ok)
	if not ui.active(): return
	ui.set_mode("equip")
	h.shell.render()
	ui.buttons["slot-right-hand"].pressed.emit()
	h.shell.render()
	ui.close()
	await h.frames(3)
	var id: Dictionary = held.id
	var item: Dictionary = c.items.inspect(scope,id).record
	h.check("unequip and stale captured hand",true,not item.state.equipped and item.state.coating == held.state.coating and not c.physical.source_valid(actor,original).valid)
	if not h.result().ok: return
	var dropped: Dictionary = c.world.piles.drop(c.provider,{"session":scope,"context":actor,"request":"drop-coating","id":id,"quantity":1},item.revision)
	h.check("ordinary dropped weapon",true,dropped.has("pile"))
	if not dropped.has("pile"): return
	h.shell.interaction_targets.synchronize()
	await h.frames(3)
	item = c.items.inspect(scope,id).record
	h.check("ground custody",true,item.custody.container == dropped.pile.container and item.state.coating == held.state.coating)
	if not await Visits.new()._take(h,dropped.pile.id,item,"remove"): return
	h.check("inventory reopens",true,h.shell.open_inventory().ok)
	if not ui.active(): return
	ui.set_mode("equip")
	h.shell.render()
	item = c.items.inspect(scope,id).record
	ui.select(ui._capture(item,ui.context))
	var equipped: Dictionary = ui.equip_to_slot("left-hand")
	h.check("opposite hand equip",true,equipped.ok)
	if not equipped.ok: h.observations.left = equipped
	if not ui.feedback.is_empty(): ui.dismiss_feedback()
	ui.close()
	await h.frames(3)
	var read: Dictionary = c.items.equipment.player_hand_source(scope,actor,"left")
	h.check("no swap, stale contact or reroll",true,read.source.get("id") == id and not c.physical.source_valid(actor,original).valid and c.items.inspect(scope,id).record.state.coating == held.state.coating)

func observe(event: Dictionary) -> void:
	var hit: Dictionary = event.component
	var payload: Dictionary = hit.outcomes.get("payload",{})
	hits.append({"actor":event.actor,"target":event.target,"kind":hit.kind,"D0":hit.D0,"damage":hit.actual_loss,"item":event.source.get("id",{}),"spent":payload.get("spent",false),"payload":payload.get("kind",""),"weapon_effect":payload.has("spent"),"cue":event.cue_sequence})

func landed(actor: String, target: String) -> Array:
	return hits.filter(func(e): return e.actor == actor and e.target == target and e.D0 > 0)

func assault(h, actor: String) -> void:
	var player: String = c.player_actor
	var offered: Dictionary = c.provider.encounter.movement_attack_source({"session":scope,"actor":actor,"target":player,"sources":c.items.equipment.attack_sources(scope,actor).sources})
	if not offered.ok or not offered.source.has("id"):
		h.check("live offer","armed",str(offered))
		return
	var id: Dictionary = offered.source.id
	var weapon: Dictionary = c.items.inspect(scope,id).record
	h.check("unspent AI weapon",true,weapon.state.has("coating"))
	var health := P.hp(c,player)
	var av: Node = t.shell.enemy_visuals
	av._audio_rng.seed = 8
	for i in 600:
		Lane.place(t,actor,PLAYER,0.94)
		if i < 4: Roster.face(t,actor)
		await t.tick(1,1.0/60.0)
		if not c.gates.simulation(): break
		for key: String in t.shell.local_audio.voices:
			if key.begins_with("creature:"+actor+":"): cues[key] = true
		var active: bool = c.combat.presentation(scope,actor).get("active",false)
		if active and av.instances.has(actor):
			av.render()
			var frame: String = av.instances[actor].image
			if attacks.is_empty() or attacks.back() != frame:
				attacks.append(frame)
				if attacks.size() == 2 and h.rendered: await h.capture(h.host,"enemy-swing")
		if landed(actor,player).size() == 2: break
	Lane.place(t,actor,PLAYER,5.5)
	h.observations.sight = [actor,c.sensing.protects(actor,player),c.sensing.spell_observation(scope,actor,player),str(c.gates._holds).left(200),str(t.shell.windows.top()).left(100),c.snapshot().status]
	var positive := landed(actor,player)
	h.check("landed AI melee twice, one attempt",true,positive.size() == 2 and positive[0].item == id and positive[0].spent and positive[0].payload == "applied" and positive[1].item == id and not positive[1].weapon_effect)
	# Human attack grunts are probabilistic. Observe them separately from the
	# required swing animation and ordered physical impact cues.
	h.check("swing frames and ordered impact cues",true,attacks.size() > 1 and positive.size() == 2 and positive[1].cue > positive[0].cue)
	h.observations.attack_audio = av.instances[actor].profile.value.audio.get("attack_chance",{})
	if positive.size() != 2: return
	h.check("melee damage, waiting effect and spent weapon",true,health-P.hp(c,player) == positive[0].damage+positive[1].damage and c.conditions._states.get(player,{}).size() == 1 and not c.items.inspect(scope,id).record.state.has("coating"))
	if h.rendered: await h.capture(h.host,"enemy-impact")

func counter(h, actor: String, held: Dictionary) -> void:
	var pc: RefCounted = c.player_combat
	var player: String = c.player_actor
	var before := P.hp(c,actor)
	var pre: Dictionary = c.items.inspect(scope,held.id).record
	for i in 40:
		Lane.place(t,actor,PLAYER,5.5)
		await t.tick(1,0.05)
		if c.gates.gameplay_input() and not pc._cooling() and not pc._unfinished() and not pc._restrictions().get("casting",true): break
	h.observations.readiness = [pc.readiness(),str(c.gates._holds),c.snapshot().status,t.shell.ground.reason,str(t.shell.windows.top()).left(220)]
	if not pc._drawn or c.casting.readied(player):
		var ready: Dictionary = pc.request_ready()
		h.check("ready recovered weapon",true,ready.ok)
		if not ready.ok: h.observations.ready_error = ready; return
	if pc._hand == "right": h.check("select left hand",true,pc.request_hand().ok)
	if not h.result().ok: return
	var captured := false
	for n in 16:
		# This unsaved exchange can outlast the player at the original skill.
		# Recover only the player between swings after flushing performed MOVE.
		if P.hp(c,player) < 25:
			var flushed: Dictionary = t.shell.ground.retry_activity()
			h.check("settled player movement "+str(n),true,flushed.ok)
			if not flushed.ok: return
			var lab := preload("res://tests/magic_casting_cases.gd").Laboratory.new()
			lab.core = weakref(c)
			var bound: Dictionary = c._validate_vital_bindings([{"role":"duel-health","owner":"CHAR","lifetime":"session","ready":true,"provider":lab,"vital_intake":"casting-laboratory"}])
			c._vital_bindings.merge(bound.bindings,true)
			var recovered: Dictionary = lab.set_pool(player,"health",c.actors.vital_projection(scope,player).maximum.health)
			for key in bound.bindings: c._vital_bindings.erase(key)
			h.check("controlled living player pool "+str(n),true,recovered.ok)
			if not recovered.ok: return
		for i in 100:
			Lane.place(t,actor,PLAYER,5.5)
			await t.tick(1,0.05)
			if pc.readiness().get("available",false): break
		Lane.place(t,actor,PLAYER,0.83)
		Roster.face(t,actor)
		var swing: Dictionary = pc.admit("left")
		if not swing.ok:
			h.observations.attack_failure = [swing,pc.readiness(),c.gates._holds]
			h.check("recovered weapon attack admitted",true,false)
			return
		for i in 120:
			Lane.place(t,actor,PLAYER,0.83)
			await t.tick(1,1.0/60.0)
			if not captured and i == 6 and h.rendered:
				await h.capture(h.host,"recovered-swing")
				captured = true
			if not pc._unfinished(): break
		Lane.place(t,actor,PLAYER,5.5)
		await t.tick(3,1.0/60.0)
		if landed(player,actor).size() >= 2 or not c.gates.simulation() or P.hp(c,actor) == 0: break
	var positive := landed(player,actor)
	var post: Dictionary = c.items.inspect(scope,held.id).record
	h.observations.recovered_damage = [before,P.hp(c,actor),pre.condition,post.condition]
	h.check("two hits with the same left hand weapon",true,positive.size() == 2 and positive.all(func(e): return e.item == held.id))
	if positive.size() != 2: return
	h.check("only the first hit admits a dose",true,positive[0].spent and positive[0].payload == "applied" and not positive[1].weapon_effect and not post.state.has("coating"))
	h.check("exact health loss and wear",true,before-P.hp(c,actor) == positive[0].damage+positive[1].damage and post.condition < pre.condition)
	var rows: Dictionary = c.conditions._states.get(actor,{})
	h.check("one NPC condition attributed to looter",true,rows.size() == 1 and rows.values()[0].source.caster == player and rows.values()[0].source.item == held.id.number)
	h.check("settlement and deliveries released",true,c.conditions.capture_ready() and c.items.coatings.pending.is_empty() and c.items.condition._combat_active.is_empty())
