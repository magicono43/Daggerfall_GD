extends "res://tests/magic_selection_cases.gd"
## Controlled receiver records checked delivery only: no actual effect family.
const CastingRules = preload("res://scripts/data/casting_rules.gd")
var receiver := Receiver.new()
var lab := Laboratory.new()
var hold := 0
var _pause_native := false
var _native_origin := ""
var _request_sequence := 0
var _last_request := {}
func attempt_cast(actor: String) -> Dictionary:
	_request_sequence += 1
	var request := {"session":core.snapshot().session,"actor":actor,"ready":core.casting.ready_context(core.snapshot().session,actor),"origin":"coordinator","sequence":_request_sequence}
	_last_request = request.duplicate(true)
	return core.casting.attempt(core.provider,request)
class GeometryWorld:
	extends "res://scripts/combat/magic_contact_world.gd"
	var fixed := {}
	func context() -> Dictionary: return fixed
func hold_native(_before: Dictionary, state: Dictionary, _reason: String) -> void:
	if _pause_native and state.ready and state.session != _native_origin:
		_pause_native = false; hold = core.gates.acquire("casting-test",state.session,["simulation"])
class Laboratory:
	extends RefCounted
	var core: WeakRef
	var request := {}
	var serial := 0
	func vital_operation_current(r: Dictionary) -> bool: return r == request
	func set_pool(actor: String, pool: String, amount: int) -> Dictionary:
		var c: RefCounted = core.get_ref(); var v: Dictionary = c.actors.vital_projection(c.snapshot().session,actor)
		serial += 1
		request = {"schema":"vital-intake-v1","session":c.snapshot().session,"actor":actor,"caller":"casting-laboratory","operation":"lab-"+str(serial),"content":v.content,"revision":v.revision,"pool":pool,"unit":v.units[pool],"action":"spend" if v.current[pool] > amount else "recover","amount":absi(int(v.current[pool])-amount),"attribution":{"source":"controlled-laboratory","cause":"fixture","component":pool}}
		var out: Dictionary = c.actors.vital_intake(self,request)
		if out.ok: c.actors.acknowledge_vital(self,request); c.actors.release_vital(self,request)
		request.clear(); return out
class Receiver:
	extends RefCounted
	var pending := {}
	var deliveries := [] # Verification evidence, never production/SAVE state.
	var fail_prepare := false
	var fail_after_commit := false
	var fail_finish := false
	func delivery_prepare(payload: Dictionary, _delivery: Dictionary) -> Dictionary:
		if fail_prepare: return {"ok":false}
		var ticket := {"session":payload.session,"cast":payload.cast,"receiver":"controlled.cast-fixture"}
		pending[payload.cast] = {"ticket":ticket,"done":false}
		return {"ok":true,"ticket":ticket}
	func delivery_commit(ticket: Dictionary, payload: Dictionary, delivery: Dictionary) -> Dictionary:
		if pending.get(ticket.cast,{}).get("ticket") != ticket: return {"ok":false}
		if not pending[ticket.cast].done:
			deliveries.append({"payload":payload.duplicate(true),"delivery":delivery.duplicate(true)})
			pending[ticket.cast].done = true
			if fail_after_commit: return {"ok":false}
		return {"ok":true}
	func delivery_finish(ticket: Dictionary) -> Dictionary:
		if pending.has(ticket.cast) and pending[ticket.cast].ticket != ticket: return {"ok":false}
		if fail_finish: return {"ok":false}
		pending.erase(ticket.cast); return {"ok":true}
	func delivery_cancel(ticket: Dictionary) -> Dictionary:
		if pending.has(ticket.cast) and pending[ticket.cast].ticket != ticket: return {"ok":false}
		pending.erase(ticket.cast); return {"ok":true}
	func delivery_restore(ticket: Dictionary, _payload: Dictionary, _flight: Dictionary) -> Dictionary:
		pending[ticket.cast] = {"ticket":ticket.duplicate(true),"done":false}
		return {"ok":true}
class LaboratoryEntry:
	extends "res://scripts/session/m2_entry_provider.gd"
	var laboratory: RefCounted
	# Last setup step before service publication. Register only on first success.
	func _prepare_lighting(policy: Dictionary, layout: Dictionary, scope: String) -> Dictionary:
		var existing := is_instance_valid(_lighting)
		var prepared := super._prepare_lighting(policy,layout,scope)
		if prepared.ok and not existing: _install_laboratory()
		return prepared
	func _install_laboratory() -> void:
		pass
class CastingEntry extends LaboratoryEntry:
	var restriction := {}
	func _install_laboratory() -> void:
		_inventory_services.append({"role":"controlled-casting-laboratory","owner":"CHAR","lifetime":"session","ready":true,"required":true,"provider":laboratory,"vital_intake":"casting-laboratory"})
	func initialize(ticket: Dictionary, prepared: Dictionary) -> Dictionary:
		var grants := []
		for i in 5: grants.append({"spell":"review-%02d" % i,"source":"controlled-cast-review","protected":false})
		var known: Dictionary = lifecycle().magic.initialize(self,ticket,prepared.scenario.actor.actor,grants)
		return super.initialize(ticket,prepared) if known.ok else known
	func magic_restrictions(request: Dictionary) -> Dictionary:
		var r := super.magic_restrictions(request)
		return r.merged(restriction,true) if r.ok else r
func result() -> Dictionary:
	var r := super.result(); r.fixture = "magic-casting-v1"; return r
func install_review() -> void:
	super.install_review()
	var root: String = host.controller.mods.root
	var native: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(root.path_join("Mods/Magic/magic.json")))
	for row: Dictionary in native.entries:
		if row.id.begins_with("review-") and row.value.kind == "spell": row.value.name = "Controlled "+str(row.value.element).capitalize()+" — "+str(row.value.target)
	write(root.path_join("Mods/Magic/magic.json"),JSON.stringify(native))
	var profile: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(root.path_join("Mods/Magic/profile.json")))
	profile.entries[0].value.messages.review = "Controlled casting review: records delivery; no healing or damage."
	write(root.path_join("Mods/Magic/profile.json"),JSON.stringify(profile))
	var file: String = root.path_join("Mods/Magic/mod.json")
	var package: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(file))
	if stage not in ["invalid","zero"]:
		const Inputs = preload("res://scripts/data/faction_quest_inputs.gd")
		var program := "QuestFormat: 1\nQuest: Signal\nStart: giverless deferred repeat\nQRC:\nQBN:\nvariable signaled\n"
		var filters := ["player-learned spell review-00","player-learned effects review-effect","player-item effects review-effect","player-learned effects review-effect,review-fixed"]
		for i in range(1,17): filters.append("player-learned spell review-%02d"%i)
		for i in filters.size():
			program += "task watch%d event\ncondition @quest:cast@1 %s\noperation @quest:set@1 signaled\n"%[i,filters[i]]
		var observer := {"domain":Inputs.DOMAIN,"path":"packs/magic.fixture","operation":"add","entries":[{"id":"signal","value":Inputs.from_text("quest",program).value}]}
		var parent := "QuestFormat: 1\nQuest: Parent\nStart: giverless deferred once\nQRC:\nQBN:\ntask $entry entry\noperation @quest:schedule@1 packs/magic.fixture#signal"
		observer.entries.append({"id":"parent","value":Inputs.from_text("quest",parent).value})
		package.content.append("observer.json")
		package.capabilities.append("data."+Inputs.VERSION)
		write(root.path_join("Mods/Magic/observer.json"),JSON.stringify(observer))
	package.content.append("casting.json"); package.capabilities.append("data.magic-casting-v1")
	write(file,JSON.stringify(package))
	var costs := []
	for effect in ["review-effect","review-fixed"]:
		costs.append({"id":effect,"value":{"schema":CastingRules.VERSION,"kind":"effect","value":{"school":"restoration","components":{} if effect == "review-fixed" else {"duration":{"offset":0,"a":1,"b":1},"chance":{"offset":0,"a":1,"b":1},"magnitude":{"offset":0,"a":1,"b":1}},"fixed":320},"provenance":{"fixture":"controlled cost model, not a real effect"}}})
	write(root.path_join("Mods/Magic/casting.json"),JSON.stringify({"domain":CastingRules.DOMAIN,"path":"profiles","operation":"add","entries":costs}))
	var policy: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/casting.json")).entries[0].value.value
	policy.spells = {"review-00":{"automatic":true,"npc_mode":"free"}}
	# Exercise legacy shared interruption flags through a real replacement.
	policy.interrupt = {"paralyzed":true,"climbing":true,"damage":false}
	if stage == "zero": policy.timing.player.windup_ms = 0
	if stage == "mod":
		var Media = preload("res://tests/replacement_fixture.gd")
		var image := Image.create(640,400,false,Image.FORMAT_RGBA8); image.fill(Color("773fb0")); image.save_png(root.path_join("Mods/Magic/hand.png"))
		var exports: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(root.path_join("Mods/Magic/exports.json")))
		exports.entries.append(Media.export_entry("casting-hand","hand.png")); write(root.path_join("Mods/Magic/exports.json"),JSON.stringify(exports))
		policy.hands.fire.images = []
		for i in 6: policy.hands.fire.images.append({"provider":"magic.fixture","key":"casting-hand"})
	var policy_path: String = root.path_join("Overrides/casting-policy.json")
	if stage == "invalid":
		# Loose intake is intentionally captured for the application lifetime.
		# Editable pre-menu candidates belong to the normal package boundary.
		policy_path = root.path_join("Mods/Magic/casting-policy.json")
		package.content.append("casting-policy.json"); write(file,JSON.stringify(package))
		write(root.path_join("Overrides/credit.json"),JSON.stringify({"domain":CastingRules.DOMAIN,"path":"profiles","operation":"patch","entries":[{"id":"default","value":{"provenance":{"fixture":"unrelated late writer"}}}]}))
	write(policy_path,JSON.stringify({"domain":CastingRules.DOMAIN,"path":"profiles","operation":"patch","entries":[{"id":"default","value":{"value":policy}}]}))
	host.controller.mods.rescan()
func selected_entry(index: int) -> Dictionary:
	return core.magic.capture(core.snapshot().session,core.player_actor,"learned-"+str(index)).intent
func tick(ms: int) -> Dictionary:
	core.gates.release(hold,"casting-test"); hold = 0
	var settle: Dictionary = shell.ground.retry_activity()
	if not settle.ok: return settle
	var clock: Dictionary = core.advance_calendar_frame(shell,float(ms)/1000.0)
	var result: Dictionary = core.casting.advance(core._calendar_current.duplicate(true)) if clock.ok else clock
	hold = core.gates.acquire("casting-test",core.snapshot().session,["simulation"])
	return result
func refill() -> void:
	var v: Dictionary = core.actors.vital_projection(core.snapshot().session,core.player_actor)
	# The focused course starts with a full pool. CHAR rejects zero intake.
	if v.current.magicka == v.maximum.magicka:
		check("pool already full on entry",v.maximum.magicka,v.current.magicka)
		return
	var refill_result: Dictionary = lab.set_pool(core.player_actor,"magicka",int(v.maximum.magicka))
	if not refill_result.ok: observations.refill_failure = refill_result
	check("controlled pool setup uses CHAR intake",true,refill_result.ok)
func start_self() -> void:
	refill()
	check("self preparation",true,core.casting.ready(core.magic,selected_entry(1)).ok)
	check("fresh self request",true,attempt_cast(core.player_actor).ok)
class MissingRelease extends "res://scripts/quest/execution_ports.gd":
	func supports(command: String) -> bool:
		return false if command=="@quest:cast" else super.supports(command)

func _release_window() -> void:
	core.gates.release(hold,"casting-test")
	await frames(18)
	check("settled activity",true,shell.ground.retry_activity().ok)
	hold = core.gates.acquire("casting-test",core.gates.session,["simulation"])

func _restore_watches(image: Dictionary) -> bool:
	core.gates.release(hold,"casting-test")
	var accepted: bool = core.quests.restore(core.provider,core.gates.session,image)
	hold = core.gates.acquire("casting-test",core.gates.session,["simulation"])
	return accepted

func failure_checks() -> void:
	var magic: RefCounted = core.casting; var actor: String = core.player_actor
	refill()
	var old_ready: Dictionary = magic.ready(core.magic,selected_entry(1)); var new_ready: Dictionary = magic.ready(core.magic,selected_entry(1))
	check("stale same-spell UI handoff cannot cast","stale_handoff",magic.automatic_handoff(old_ready.handoff).kind)
	check("current exact UI handoff casts once",true,magic.automatic_handoff(new_ready.handoff).ok)
	check("duplicate consumed UI handoff cannot start again","none",magic.automatic_handoff(new_ready.handoff).kind)
	var bytes := OS.get_static_memory_usage()
	var at := Time.get_ticks_usec()
	var release := tick(280)
	observations.unwatched_us = Time.get_ticks_usec()-at
	observations.unwatched_bytes = OS.get_static_memory_usage()-bytes
	check("handoff cast finishes normally",true,release.ok)
	var q: RefCounted = core.quests
	var session: String = core.gates.session
	core.gates.release(hold,"casting-test")
	var request := preload("res://tests/quest_execution_cases.gd").request(core,1,"packs/magic.fixture#signal","",0)
	var parent := request.merged({"definition":"packs/magic.fixture#parent","mode":"scheduled"},true)
	var draws: Dictionary = core.randomness.snapshot()
	var real_ports: RefCounted = q.ports
	q.ports = MissingRelease.new(core)
	var refused: Dictionary = q.start(core.provider,parent)
	observations.child = refused
	check("child handler required before any effect",true,refused.get("kind")=="unavailable_handler" and refused.get("definition")==request.definition and refused.get("command")=="@quest:cast" and refused.has("span") and not q.taken(parent.definition) and draws==core.randomness.snapshot())
	q.ports = real_ports
	check("queue with owner",true,q.start(core.provider,parent).ok)
	q.ports = MissingRelease.new(core)
	await frames(16)
	check("activation checks child again",true,q.start(core.provider,parent).get("kind")=="unavailable_handler" and not q.taken(parent.definition) and q.acknowledge(core.provider,session,1))
	q.ports = real_ports
	check("settle movement after queued activation",true,shell.ground.retry_activity().ok)
	request.sequence = 2
	var started: Dictionary = q.start(core.provider,request)
	observations.watch_start = started
	hold = core.gates.acquire("casting-test",session,["simulation"])
	check("real observer activation",true,started.ok and q.acknowledge(core.provider,session,2) and q.casts.waiting.size()==19)
	if q.view(1).is_empty(): return
	q.measure(core.provider,session,true)
	check("no prior release replay",{},q.view(1).tasks.watch0.claim)
	check("spoofed player trap refused",false,q.casts.receive(magic,{"actor":actor,"source":"trap"}))
	start_self(); var before := facts(); core.provider.restriction = {"paralyzed":true}
	var interrupted_request := _last_request.duplicate(true)
	check("paralysis interrupts unpaid windup",true,tick(200).ok)
	check("interruption changes no pool/practice",before.vitals,core.actors.vital_projection(core.snapshot().session,actor).current)
	check("interruption leaves no active cast",false,magic.casting(actor))
	check("valid selection survives interruption",true,magic.readied(actor))
	core.provider.restriction.clear(); check("unblocking does not auto-retry",true,tick(300).ok)
	check("duplicate old request cannot restart an interrupted cast","stale_cast_request",magic.attempt(core.provider,interrupted_request).kind)
	check("unblocking remains uncast",false,magic.casting(actor))
	start_self(); check("pause packet cannot advance",false,magic.advance(core._calendar_current.duplicate(true)).ok)
	check("pause does not consume windup",0,magic._casts[actor].elapsed_ns)
	core.provider.restriction = {"silenced":true}; var count: int = receiver.deliveries.size()
	check("silenced release fails normally",true,tick(200).ok)
	check("silenced release has no delivery",count,receiver.deliveries.size())
	check("silenced valid selection retained",true,magic.readied(actor)); core.provider.restriction.clear()
	start_self(); check("drain during windup through CHAR",true,lab.set_pool(actor,"magicka",0).ok)
	check("release recalculates current affordability",true,tick(200).ok)
	check("insufficient release retains preparation",true,magic.readied(actor))
	check("insufficient release delivers nothing",count,receiver.deliveries.size())
	refill(); var old: Dictionary = magic._ready[actor].duplicate(true)
	core.provider.restriction = {"silenced":true}
	check("failed replacement preserves prior readiness",false,magic.ready(core.magic,selected_entry(3)).ok)
	check("previous preparation is exact",old,magic._ready[actor]); core.provider.restriction.clear()
	check("ready weapon cancels uncast selection",true,core.player_combat.request_ready().ok)
	check("canceled spell cannot fire",false,magic.readied(actor))
	start_self(); receiver.fail_prepare = true; before = facts()
	check("failed preparation is a no-payment result",true,tick(200).ok)
	check("failed preparation leaves pools unchanged",before.vitals,core.actors.vital_projection(core.snapshot().session,actor).current)
	receiver.fail_prepare = false
	start_self(); receiver.fail_after_commit = true; count = receiver.deliveries.size()
	check("technical failure after delivery requires recovery",false,tick(200).ok)
	check("technical delivery happened exactly once",count+1,receiver.deliveries.size())
	check("no preparation, cancellation or debit event",{},q.view(1).tasks.watch0.claim)
	var paid: Dictionary = facts()
	check("unfinished release gates SAVE",true,core.gates.blocked("save"))
	receiver.fail_after_commit = false
	shell.render()
	check("stock recovery panel is visible",true,host.panel.get_parent().get_parent().visible)
	await shot("casting-recovery")
	check("stock magic recovery owns input",["gameplay-recovery","magic",false],[shell.windows.top().get("window"),shell.windows.top().get("data",{}).get("reason"),core.gates.gameplay_input()])
	receiver.fail_finish = true
	if not select_control("Retry"): return
	await frames(3)
	check("failed retry preserves paid release and UI",[true,count+1,true],[core.gates.blocked("save"),receiver.deliveries.size(),button("Retry") != null])
	var fact: Dictionary = magic._work.observation.duplicate(true)
	check("stable observation before acknowledgement",true,fact.spell=="review-00" and q.view(1).tasks.watch1.claim.is_empty() and q.snapshot().is_empty())
	receiver.fail_finish = false
	check("same-ticket technical recovery through stock control",true,select_control("Retry"))
	await frames(3)
	check("only independent fixture pause remains",[true,false,true],[shell.windows.top().is_empty(),core.gates.simulation(),core.gates.gameplay_input()])
	check("recovery did not pay twice",paid.vitals,core.actors.vital_projection(core.snapshot().session,actor).current)
	check("recovery did not repeat delivery",count+1,receiver.deliveries.size())
	check("recovery releases phase tree",{},magic._step)
	check("recovery releases CHAR receipt",0,core.actors.projection(core.snapshot().session,actor).record.vitals.receipt_count)
	check("recovery finishes normally",true,tick(80).ok)
	check("same release claimed twice by independent listeners",true,q.view(1).tasks.watch0.claim=={"cast":fact.cast} and q.view(1).tasks.watch0.claim==q.view(1).tasks.watch1.claim and q.casts.waiting.size()==18)
	check("duplicate delivery has no authority",false,q.casts.receive(magic,fact))
	var matched: Dictionary = q.snapshot()
	check("matched restore without early rearm",true,not matched.is_empty() and _restore_watches(matched) and q.casts.waiting.size()==18)
	await _release_window()
	check("consume and rearm",true,q.view(1).tasks.watch0.run==1 and q.casts.waiting.size()==19)
	start_self()
	bytes = OS.get_static_memory_usage()
	at = Time.get_ticks_usec()
	release = tick(280)
	observations.watched_us = Time.get_ticks_usec()-at
	observations.watched_bytes = OS.get_static_memory_usage()-bytes
	check("second release",true,release.ok)
	check("fresh claim",true,q.view(1).tasks.watch0.claim.get("cast",fact.cast)!=fact.cast)
	await _release_window()
	var tasks: Dictionary = q.view(1).tasks
	check("only matching source and every required effect",[2,2,0,0],[tasks.watch0.run,tasks.watch1.run,tasks.watch2.run,tasks.watch3.run])
	observations.watchers = q.measure(core.provider,session,false)
	check("no unrelated lookup",6,observations.watchers.cast_candidates)
	check("waiting restore without replay",true,_restore_watches(q.snapshot()) and q.view(1).tasks.watch1.claim.is_empty())
	check("dropping watcher releases only its slot",true,q.drop(core.provider,session,1,"watch2") and q.casts.waiting.size()==18 and not q.casts.waiting.has("player-item/effects/review-effect"))
	start_self(); receiver.fail_finish = true; count = receiver.deliveries.size()
	check("receiver cleanup failure requires exact recovery",false,tick(200).ok)
	check("fulfilled payment data is released during outstanding receiver cleanup",false,magic._work.has("paid") or magic._work.has("request"))
	var practiced: Dictionary = facts()
	receiver.fail_finish = false
	check("receiver cleanup can recover after CHAR receipt release",true,magic.retry_timing().ok)
	check("cleanup retry does not pay again",practiced.vitals,core.actors.vital_projection(core.snapshot().session,actor).current)
	check("cleanup retry does not grant practice again",practiced.practice,core.actors.activity_projection(core.snapshot().session,actor).practice)
	check("cleanup retry does not repeat payload",count+1,receiver.deliveries.size())
	check("cleanup-recovered cast ends",true,tick(80).ok)
	start_self(); var selection := selected_entry(1)
	check("actual source forgetting admitted",true,core.magic.forget(selection,true).ok)
	check("source removal stops unpaid windup",false,magic.casting(actor))
	check("source removal clears recast reference",false,magic._last.has(actor))
func input_checks_casting() -> void:
	refill(); var magic: RefCounted = core.casting; var actor: String = core.player_actor
	await press(KEY_N); shell.character_view.activate("spellbook"); await frames(2)
	shell.spellbook_view.highlight("learned-3")
	await double_click_selected(shell.spellbook_view)
	check("successful sheet-origin Ready returns to gameplay",true,shell.windows.top().is_empty())
	check("ranged Ready menu click did not leak into casting",false,magic.casting(actor))
	var before: int = core.interactions._serial; var sequence: int = magic._serial
	await pointer(host.get_viewport_rect().get_center())
	check("fresh logical activation starts exactly one cast",sequence+1,magic._serial)
	check("same input did not interact",before,core.interactions._serial)
	check("input-started cast releases",true,tick(280).ok)
	check("independent released input cast finishes",true,tick(8000).ok)
	check("Recast re-enters non-self readiness",true,magic.recast().ok)
	check("non-self recast waits for activation",false,magic.casting(actor))
	magic.cancel(core.snapshot().session,actor,magic.ready_context(core.snapshot().session,actor))
func cost_vectors() -> void:
	var Costs = preload("res://scripts/rule/spell_cost.gd")
	var policy: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/casting.json")).entries[0].value.value
	var spell := {"effects":[{"effect":"test","settings":{"magnitude":{"base_min":9,"base_max":12,"plus_min":1,"plus_max":4,"per_level":2}}}],"target":"projectile"}
	var models := {"test":{"school":"restoration","components":{"magnitude":{"offset":0,"a":10,"b":0}},"fixed":0}}
	check("staged midpoint/skill/target truncation",22,Costs.quote(spell,models,{"restoration":50},policy).cost)
	check("extended skill cannot generate refund",5,Costs.quote(spell,models,{"restoration":150},policy).cost)
	check("negative live skill uses explicit reduction domain",45,Costs.quote(spell,models,{"restoration":-10},policy).cost)
	check("missing explicit NPC school rejects",false,Costs.quote(spell,models,{},policy).ok)
	check("empty draft remains uncastable",false,Costs.quote({"effects":[],"target":"self"},{},{},policy).castable)
	check("non-scaling effect uses explicit fixed cost",48,Costs.quote({"effects":[{"effect":"fixed","settings":{}}],"target":"self"},{"fixed":{"school":"restoration","components":{},"fixed":320}},{"restoration":50},policy).cost)
	check("NPC ordinary exact equality",{"allowed":true,"debit":5},CastingRules.payment("full",5,5))
	check("NPC ordinary insufficient rejects",false,CastingRules.payment("full",4,5).allowed)
	check("NPC positive mode spends only available",{"allowed":true,"debit":3},CastingRules.payment("positive",3,5))
	check("NPC positive mode requires positive even for zero cost",false,CastingRules.payment("positive",0,0).allowed)
	check("NPC free mode is not overdraft",{"allowed":true,"debit":0},CastingRules.payment("free",0,5))
	var p := {"enemies":{"enemy":{"mode":"positive","spells":{"spell":"free"}}},"spells":{"spell":{"npc_mode":"full"}}}
	check("particular enemy-spell has first precedence","enemy-spell",CastingRules.npc_policy(p,"enemy","spell").source)
	check("enemy-wide precedes spell-wide","enemy",CastingRules.npc_policy(p,"enemy","other").source)
	check("spell-wide follows enemy selectors","spell",CastingRules.npc_policy(p,"other","spell").source)
	check("NPC default full cost","full",CastingRules.npc_policy(p,"other","other").mode)
func geometry_checks() -> void:
	var viewport := SubViewport.new(); viewport.size = Vector2i(64,64); viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED; host.add_child(viewport)
	var root := Node3D.new(); viewport.add_child(root)
	var poses := {}; var excluded: Array[RID] = []
	for id in ["caster","target","near"]:
		var body := StaticBody3D.new(); root.add_child(body)
		body.position = Vector3.ZERO if id == "caster" else Vector3(0,0,-2) if id == "target" else Vector3(1,0,-0.5)
		var shape := CapsuleShape3D.new(); shape.radius = 0.3; shape.height = 1.8
		for i in (2 if id == "target" else 1):
			var collider := CollisionShape3D.new(); collider.shape = shape; body.add_child(collider)
		poses[id] = {"position":body.position,"eye":body.position+Vector3(0,0.5,0),"shape":{"radius":0.3,"height":1.8},"rid":body.get_rid(),"body":body}
		excluded.append(body.get_rid())
	await host.get_tree().physics_frame; await host.get_tree().physics_frame
	var world := GeometryWorld.new(shell)
	world.fixed = {"ok":true,"scope":core.snapshot().session,"space":root.get_world_3d().direct_space_state,"poses":poses,"exclude":excluded}
	var p: Dictionary = core.casting._policy.flight
	var aim := {"origin":Vector3(0,0.5,0),"direction":Vector3.FORWARD}
	var started := Time.get_ticks_usec()
	for i in 100: world.prepare("caster",{"target":"touch"},aim,p)
	observations.touch_100_us = Time.get_ticks_usec()-started
	var touch: Dictionary = world.prepare("caster",{"target":"touch"},aim,p)
	check("native touch acquires forward exposed capsule",["target"],touch.get("targets",[]))
	var area: Dictionary = world.prepare("caster",{"target":"area-self"},aim,p)
	check("native caster area excludes caster and deduplicates colliders",["near","target"],area.targets)
	var missile: Dictionary = world.prepare("caster",{"target":"projectile"},aim,p)
	started = Time.get_ticks_usec()
	for i in 100: world.flight("caster",missile,0.01)
	observations.flight_100_us = Time.get_ticks_usec()-started
	started = Time.get_ticks_usec()
	for i in 100: world.flight("caster",missile,1.0)
	observations.impact_100_us = Time.get_ticks_usec()-started
	var impact: Dictionary = world.flight("caster",missile,1.0)
	check("full projectile segment hits nearest capsule",["target"],impact.delivery.targets)
	var p2 := p.merged({"pierce":2,"range":30.0,"speed":500.0},true)
	var dart := missile.merged({"speed":500.0,"profile":p2,"distance":30.0,"hits":[]},true)
	poses.near.position = Vector3(0,0,-1)
	poses.near["person"] = {"lease":1}
	check("ineligible body cannot expose further touch","touch_blocked",world.prepare("caster",{"target":"touch"},aim,p).get("kind"))
	check("exclusion still intercepts",[],world.flight("caster",dart,0.1).delivery.targets)
	p2["pass"] = ["civilian"]
	check("pass does not erase impact candidates",["target"],world.flight("caster",dart,0.1).delivery.targets)
	poses.near.erase("person")
	p2.erase("pass")
	var first := world.flight("caster",dart,0.1)
	var second := world.flight("caster",first.flight,0.1-first.elapsed)
	check("ordered passes",[["near"],["target"],["near","target"]],[first.delivery.targets,second.delivery.targets,second.flight.hits])
	check("remaining travel bounded",true,first.flight.distance>second.flight.distance and not world.flight("caster",second.flight,0.1).impact)
	var guided := world.prepare("caster",{"target":"projectile"},aim,p.merged({"turn_degrees":30}))
	check("lock on first current body","near",guided.get("lock"))
	guided["profile"] = {"turn_degrees":30}
	poses.near.position = Vector3(2,0,-1)
	var steered := world.flight("caster",guided,0.01)
	check("limited turn",true,is_equal_approx(Vector3.FORWARD.angle_to(world.point(steered.flight.direction)),deg_to_rad(0.3)))
	guided.lock = "retired"
	check("lost lock not replaced","",world.flight("caster",guided,0.01).flight.lock)
	poses.near.position = Vector3(1,0,-0.5)
	observations.area_growth = []
	for n in [2,24,42]:
		for i in n-2:
			poses["probe-"+str(i)] = {"position":Vector3(0.25*(i%6),0,0.25*(i/6)),"shape":{"radius":0.25,"height":1.5},"rid":RID()}
		var peak := 0
		var total := 0
		var memory := OS.get_static_memory_usage()
		var contacts := 0
		for repeat in 20:
			var now := Time.get_ticks_usec()
			var measured := world.blast(world.context(),Vector3.ZERO,"caster","area-self",p)
			var cost := Time.get_ticks_usec()-now
			total += cost
			peak = maxi(peak,cost)
			contacts = measured.targets.size()
		check("complete area at "+str(n),n,contacts)
		observations.area_growth.append({"actors":n,"samples":20,"total_us":total,"peak_us":peak,"net_bytes":OS.get_static_memory_usage()-memory})
		for i in n-2: poses.erase("probe-"+str(i))
	var wall := StaticBody3D.new(); root.add_child(wall); wall.position = Vector3(0,0,-1)
	var box := BoxShape3D.new(); box.size = Vector3(6,3,0.2)
	var barrier := CollisionShape3D.new(); barrier.shape = box; wall.add_child(barrier)
	await host.get_tree().physics_frame; await host.get_tree().physics_frame
	check("native wall blocks touch",false,world.prepare("caster",{"target":"touch"},aim,p).ok)
	check("native wall shields far-side area recipient",["near"],world.prepare("caster",{"target":"area-self"},aim,p).targets)
	impact = world.flight("caster",missile,1.0)
	check("native world blocks before farther actor",[],impact.delivery.targets)
	var fast := world.flight("caster",dart,0.1)
	check("fast piercing cannot cross thin wall",true,not fast.through and fast.delivery.targets.is_empty() and fast.delivery.origin[2]>-0.9)
	var blast: Dictionary = world.prepare("caster",{"target":"area-range"},aim,p)
	impact = world.flight("caster",blast,1.0)
	check("ranged blast cannot leak across wall",false,"target" in impact.delivery.targets)
	poses.target.position = Vector3(0,0,-0.1); poses.target.body.position = poses.target.position
	check("close forward overlap remains touchable",["target"],world.prepare("caster",{"target":"touch"},aim,p).get("targets",[]))
	poses.target.position = Vector3(0,0,0.1); poses.target.body.position = poses.target.position
	check("rear overlap is not a forward touch target",false,world.prepare("caster",{"target":"touch"},aim,p).ok)
	viewport.free()
func npc_checks() -> void:
	var magic: RefCounted = core.casting; var scope: String = core.snapshot().session
	var roster: Array = core.enemies.sensory_roster(scope)
	check("actual resident NPC available for shared API check",true,not roster.is_empty())
	if roster.is_empty(): return
	var actor: String = roster[0]
	check("explicit controlled NPC grants use MAGIC owner",true,core.magic.initialize_npc(core.provider,scope,actor,[{"spell":"review-00","source":"controlled-npc-cast","protected":true},{"spell":"review-01","source":"controlled-npc-cast","protected":true}]).ok)
	var entries: Array = core.magic.browse(scope,actor).entries
	var selection: Dictionary = core.magic.capture(scope,actor,entries[0].id).intent
	var context: Dictionary = core.actors.magic_context(scope,actor,["restoration"])
	var pose: Dictionary = magic.world.context().poses[actor]
	var aim := {"origin":pose.eye,"direction":pose.forward}
	check("forged NPC template policy cannot apply","invalid_npc_template",magic.ready(core.provider,selection,"foreign-template",aim).kind)
	check("NPC uses its own live school",context.skills,magic.selection_quote(selection).context.skills)
	check("explicit coordinator can prepare NPC",true,magic.ready(core.provider,selection,context.template,aim).ok)
	check("NPC self selection does not automatically cast",false,magic.casting(actor))
	check("NPC requires a fresh AI-owned request",true,attempt_cast(actor).ok)
	var cast: String = magic.presentation(actor).cast.id
	check("NPC can provide current release aim",true,magic.update_npc_aim(core.provider,scope,actor,cast,aim).ok)
	check("old NPC cast callback cannot redirect aim",false,magic.update_npc_aim(core.provider,scope,actor,"cast-foreign",aim).ok)
	var before: Dictionary = core.actors.vital_projection(scope,actor).current
	var count: int = receiver.deliveries.size()
	check("NPC release goes through common paid boundary",true,tick(200).ok)
	check("NPC controlled free mode preserves its own pools",before,core.actors.vital_projection(scope,actor).current)
	check("NPC released exactly once",count+1,receiver.deliveries.size())
	check("NPC recipient is itself",[actor],receiver.deliveries.back().delivery.targets)
	check("NPC captured power uses own level",context.level,receiver.deliveries.back().payload.power.level)
	check("NPC has no player recast history",false,magic._last.has(actor))
	check("NPC recovery completes",true,tick(80).ok)
	check("NPC coordinator can release its protected grants",true,core.magic.release_npc(core.provider,scope,actor).ok)
	check("retired NPC grant state is released",false,core.magic._actors.has(actor))
func native_checks() -> void:
	if not core.saves.terminal.is_connected(_record_save_terminal): core.saves.terminal.connect(_record_save_terminal)
	var magic: RefCounted = core.casting; var actor: String = core.player_actor
	refill()
	check("ranged source preparation",true,magic.ready(core.magic,selected_entry(3)).ok)
	check("ranged starts without an acquired actor",true,attempt_cast(actor).ok)
	check("ranged release",true,tick(200).ok)
	check("independently released flight exists",1,magic._flights.size())
	check("released flight vetoes accelerated rest","restricted",core.rest.query("loiter").get("reason"))
	check("learned source may be forgotten after release",true,core.magic.forget(selected_entry(3),true).ok)
	check("source forgetting cannot recall paid flight",1,magic._flights.size())
	var id: String = magic._flights.keys()[0]
	var expected := {"serial":magic._serial,"flight":magic._flights[id].duplicate(true),"cast":magic._casts[actor].duplicate(true),"facts":facts()}
	var payload := {"schema":"magic-knowledge-native-v3","serial":core.magic._serial,"actors":core.magic._actors.duplicate(true),"casting":magic.native_state()}
	check("current complete casting native payload validates",true,core.magic.persistence.save_validate(payload).ok)
	var invalid := payload.duplicate(true); invalid.casting.flights[id].flight.direction = [0,0,0]
	check("native invalid flight direction rejects",false,core.magic.persistence.save_validate(invalid).ok)
	invalid = payload.duplicate(true); invalid.casting.receiver = ""
	check("native required receiver cannot silently disappear",false,core.magic.persistence.save_validate(invalid).ok)
	var slot := await save_named("Controlled magic flight and recovery")
	check("native flight/recovery snapshot committed",true,not slot.is_empty())
	if slot.is_empty(): return
	if shell.save_picker.active(): shell.save_picker.back()
	if shell.windows.top().get("window") == "pause": shell.windows.close(shell.windows.top().id)
	var count: int = receiver.deliveries.size()
	var receiver_ref: WeakRef = magic._receiver; magic._receiver = null
	var prior_scope: String = core.snapshot().session
	await load_slot(slot)
	check("missing delivery contract rejects before replacing live scope",prior_scope,core.snapshot().session)
	check("missing delivery contract preserves released state",[id],magic._flights.keys())
	magic._receiver = receiver_ref
	_native_origin = core.snapshot().session; _pause_native = true; await load_slot(slot)
	check("same-process flight/recovery load ready",true,core.snapshot().ready)
	if not core.snapshot().ready: observations.native_failure = core._receipts.get(core.last_intent.id,{}); return
	check("loading did not pay or practice again",expected.facts.vitals,core.actors.vital_projection(core.snapshot().session,actor).current)
	check("loading did not release or impact again",count,receiver.deliveries.size())
	check("flight identity retained",[id],magic._flights.keys())
	check("old-scope ticket cannot erase reconstructed flight work",false,receiver.delivery_cancel(expected.flight.prepared.ticket).ok)
	check("flight remaining lifetime is exact",expected.flight.remaining_ns,magic._flights[id].remaining_ns)
	check("post-release recovery elapsed is exact",expected.cast.elapsed_ns,magic._casts[actor].elapsed_ns)
	check("held timing packet does not advance restored flight",false,magic.advance(core._calendar_current.duplicate(true)).ok)
	check("released flight can complete/expire independently",true,tick(8000).ok)
	check("finished flight is removed",{},magic._flights)
	check("finished receiver ticket is released",{},receiver.pending)
	var after: Dictionary = facts()
	check("flight/impact cannot spend again",expected.facts.vitals,after.vitals)
	check("windup preparation for cancellation-on-load",true,magic.ready(core.magic,selected_entry(5)).ok)
	check("windup attempt for cancellation-on-load",true,attempt_cast(actor).ok)
	check("partial unpaid windup",true,tick(80).ok)
	var old_request: Dictionary = _last_request.duplicate(true)
	var windup := await save_named("Controlled unpaid magic windup")
	if shell.save_picker.active(): shell.save_picker.back()
	if shell.windows.top().get("window") == "pause": shell.windows.close(shell.windows.top().id)
	_native_origin = core.snapshot().session; _pause_native = true; await load_slot(windup)
	check("native load cancels unpaid windup",false,magic.casting(actor))
	check("native load keeps valid selected spell readied",true,magic.readied(actor))
	check("restored selection has no automatic attempt","none",magic.automatic_handoff().kind)
	check("old-session request cannot cast the restored selection","stale_cast_request",magic.attempt(core.provider,old_request).kind)
	check("old-session cancellation cannot erase restored selection","stale_cancel",magic.cancel(old_request.session,actor,old_request.ready).kind)
	check("windup restore did not pay",after.vitals,core.actors.vital_projection(core.snapshot().session,actor).current)
	expected.identity = slot
	expected = preload("res://scripts/save/bounded_json.gd").normalize(expected)
	write(sandbox.path_join("casting-native-expected.json"),JSON.stringify(expected,"",true,true))
func cold_casting_reader() -> void:
	var decoded: Dictionary = preload("res://scripts/save/bounded_json.gd").new().decode(FileAccess.get_file_as_bytes(sandbox.path_join("casting-native-expected.json")))
	check("fresh-process fixture input decodes canonically",true,decoded.ok)
	if not decoded.ok: observations.decode_failure = decoded; return
	var expected: Dictionary = decoded.value
	_native_origin = core.snapshot().session; _pause_native = true; await load_slot(expected.identity)
	check("fresh-process native flight/recovery load ready",true,core.snapshot().ready)
	if not core.snapshot().ready: observations.native_failure = core._receipts.get(core.last_intent.id,{}); return
	var magic: RefCounted = core.casting; var actor: String = core.player_actor; var id: String = expected.cast.id
	check("fresh-process current magicka is exact",expected.facts.vitals,core.actors.vital_projection(core.snapshot().session,actor).current)
	check("fresh-process practice is exact",expected.facts.practice,core.actors.activity_projection(core.snapshot().session,actor).practice)
	check("fresh-process high-water is exact",expected.serial,magic._serial)
	check("fresh-process flight lifetime is exact",expected.flight.remaining_ns,magic._flights[id].remaining_ns)
	check("fresh-process recovery is exact",expected.cast.elapsed_ns,magic._casts[actor].elapsed_ns)
	check("fresh-process restore has no delivery replay",0,receiver.deliveries.size())
	await frames(2); await shot("casting-hands-cold-recovery")
	check("restored delivery finishes normally",true,tick(8000).ok)
	check("restored flight work releases",{},magic._flights)
func invalid_casting_candidates() -> void:
	var path: String = host.controller.mods.root.path_join("Mods/Magic/casting-policy.json")
	var baseline: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	var cases := []
	var timing := baseline.duplicate(true); timing.entries[0].value.value.timing.player.windup_ms = -1; cases.append(timing)
	var mode := baseline.duplicate(true); mode.entries[0].value.value.spells["review-00"].npc_mode = "overdraft"; cases.append(mode)
	var spell := baseline.duplicate(true); spell.entries[0].value.value.spells["missing-spell"] = {"automatic":false,"npc_mode":"full"}; cases.append(spell)
	var image := baseline.duplicate(true); image.entries[0].value.value.hands.fire.images = []
	for i in 6: image.entries[0].value.value.hands.fire.images.append({"provider":"missing-provider","key":"missing-image"})
	cases.append(image)
	for delivery: Dictionary in [{"speed":-1},{"turn_degrees":360,"pierce":1},{"field":{"duration_ms":700,"entry":false,"pulse_ms":150,"cooldown_ms":0,"anchor":"fixed","loss":"freeze","stack":"stack"}},{"effects":{"absent-effect":["ally"]}}]:
		var candidate := baseline.duplicate(true)
		candidate.entries[0].value.value.spells["starter-fire-dart"] = {"automatic":false,"npc_mode":"full","delivery":delivery}
		cases.append(candidate)
	for i in cases.size():
		write(path,JSON.stringify(cases[i])); host.controller.mods.rescan(); host.controller.check_content()
		if i==cases.size()-1:
			var issues: Array = host.controller.prepared_content.get("issues",[])
			var diagnostic: Dictionary = issues[0] if not issues.is_empty() else {}
			observations.attribution = diagnostic
			check("fault tied to policy contribution",true,diagnostic.get("reason","").contains("absent-effect") and diagnostic.get("provider",{}).get("file")=="casting-policy.json" and diagnostic.provider.provider=="magic.fixture")
		check("malformed/missing required casting candidate rejects "+str(i),false,host.controller.prepared_content.ok)
		check("invalid casting candidate publishes no MAGIC "+str(i),"before_readiness",host.controller.providers.definitions.point_query(Magic.DOMAIN,{"op":"effect","id":"review-effect"}).kind)
	write(path,JSON.stringify(baseline))
	var catalog := FileAccess.get_file_as_string(_magic_path)
	for ref in ["missing-spell","review-00"]:
		var candidate: Dictionary = JSON.parse_string(catalog)
		candidate.entries.append({"id":"invalid-offer","value":{"schema":Magic.VERSION,"kind":"offer","usage":"purchase","service":"spells","source":"review","version":"1.0.0","spell":ref,"provenance":{"fixture":"registration is insufficient"}}})
		write(_magic_path,JSON.stringify(candidate)); host.controller.mods.rescan(); host.controller.check_content()
		check("absent or controlled offer rejects "+ref,false,host.controller.prepared_content.ok)
		check("no partial offer index "+ref,"before_readiness",host.controller.providers.definitions.point_query(Magic.DOMAIN,{"op":"offers","service":"spells"}).kind)
	write(_magic_path,catalog); host.controller.mods.rescan(); host.controller.check_content()
	check("explicit casting policy repair publishes atomically",true,host.controller.prepared_content.ok)
func run(h: Control, fixture: Dictionary) -> Dictionary:
	host = h; shell = h.session_shell; core = shell.core; sandbox = fixture.sandbox; stage = fixture.stage
	install_review()
	var prepared_started := Time.get_ticks_usec()
	host.controller.select_folder(fixture.classic_source)
	observations.preparation = {"source_selection_usec":Time.get_ticks_usec()-prepared_started,"definition_prepare_usec":host.controller.providers.definitions.timings.get("prepare_usec",0),"casting_validator":host.controller.providers.definitions.timings.get("validators",{}).get(CastingRules.DOMAIN,{}),"magic":host.controller.providers.magic_data.measurements.duplicate(true)}
	check("complete ordinary composition plus controlled package validates",true,host.controller.prepared_content.ok)
	if not host.controller.prepared_content.ok: observations.failure = host.controller.prepared_content; return result()
	if stage == "invalid": invalid_casting_candidates(); return result()
	host.controller.continue_to_menu("run"); host.render(); shell.synchronize_startup()
	core.provider = CastingEntry.new(shell); core.provider.laboratory = lab; lab.core = weakref(core)
	if stage == "logic":
		var rejected: Dictionary = core.provider._prepare_lighting({"profile":"missing-fixture"},{},"inactive")
		check("failed lighting blocks laboratory services",true,not rejected.ok and core.provider._inventory_services.is_empty() and not is_instance_valid(core.provider._lighting))
		if rejected.ok: return result()
	check("explicit recording receiver installed",true,core.casting.install_receiver(core.provider,"controlled.cast-fixture",receiver,true).ok)
	core.state_changed.connect(hold_native)
	if stage == "native-reader":
		await cold_casting_reader(); core.gates.release(hold,"casting-test"); await return_title(); return result()
	start_scenario(); await wait_entry(); await frames(5)
	check("ordinary PH entry ready",true,core.snapshot().ready)
	if not core.snapshot().ready: return result()
	check("one published laboratory service",{"id":"casting-laboratory","domain":"CHAR"},core.vital_consumer(core.gates.session,lab,"casting-laboratory"))
	check("service staging released",[],core.provider._inventory_services)
	hold = core.gates.acquire("casting-test",core.snapshot().session,["simulation"])
	var magic: RefCounted = core.casting; var actor: String = core.player_actor
	if stage == "recovery":
		await failure_checks()
		core.gates.release(hold,"casting-test"); await return_title()
		check("retired watches",{},core.quests.casts.waiting)
		return result()
	check("casting guard uses actual Rest participant composition",true,core.rest.participants.entries.has("magic-casting"))
	check("settled casting does not veto rest",true,magic.rest_quiet())
	var before := facts(); var random_before: Dictionary = core.randomness.snapshot()
	if stage == "zero":
		check("zero-time readiness is free",true,magic.ready(core.magic,selected_entry(1)).ok)
		var immediate := attempt_cast(actor); observations.immediate = immediate
		check("zero-time request releases immediately",true,immediate.ok)
		check("zero-time delivery occurs once",1,receiver.deliveries.size())
		check("zero-time route still has recovery",true,magic.casting(actor))
		check("zero-time recovery finishes",true,tick(80).ok)
		check("zero-time no repeated release",1,receiver.deliveries.size())
		core.gates.release(hold,"casting-test"); await return_title(); return result()
	check("current explicit-caster quote available",true,core.magic.current_quote(selected_entry(1)).ok)
	var query_started := Time.get_ticks_usec(); var builds: int = host.controller.providers.magic_data.builds
	for i in 1000: core.magic.current_quote(selected_entry(1))
	observations.point_quotes = {"count":1000,"elapsed_usec":Time.get_ticks_usec()-query_started,"index_builds":host.controller.providers.magic_data.builds,"composition":"ordinary complete adapters/normal classic sources plus controlled package"}
	check("current quotes do not rebuild the content catalog",builds,host.controller.providers.magic_data.builds)
	var opened := Time.get_ticks_usec()
	await press(KEY_F)
	observations.book_open_us = Time.get_ticks_usec()-opened
	if stage=="logic":
		var view: Control = shell.spellbook_view
		var extra := []
		for i in range(5,24):
			var grant: Dictionary = core.magic.learn(core.provider,core.gates.session,{"spell":"review-%02d"%i,"source":"book-growth","protected":false})
			if grant.ok: extra.append(grant.entries[0])
		view.reload()
		check("expanded learned rows",24,view.model.entries.size())
		var original: Array = view.model.entries
		observations.row_growth = []
		for n in [1,8,original.size()]:
			view.model.entries = original.slice(0,n)
			var now := Time.get_ticks_usec()
			var usage := OS.get_static_memory_usage()
			view.rebuild_rows()
			observations.row_growth.append({"entries":n,"quotes":view._quotes.size(),"us":Time.get_ticks_usec()-now,"net_bytes":OS.get_static_memory_usage()-usage})
			check("one quote per visible entry "+str(n),n,view._quotes.size())
		for id: String in extra:
			var chosen: Dictionary = core.magic.capture(core.gates.session,actor,id)
			if chosen.ok: core.magic.forget(chosen.intent,true)
		view.reload()
		check("temporary entries released",5,view.model.entries.size())
	shell.spellbook_view.highlight("learned-1")
	shell.spellbook_view.activate("sort"); shell.spellbook_view.activate("sort")
	check("selector can sort actual current quotes","cost",shell.spellbook_view.sort_mode)
	shell.spellbook_view.activate("ready"); await frames(2)
	check("Ready closes selector after authoritative readiness",false,shell.spellbook_view.active())
	check("self selection starts one automatic windup",true,magic.casting(actor))
	check("actual Rest owner rejects unfinished casting","restricted",core.rest.query("loiter").get("reason"))
	check("windup is unpaid",before.vitals,core.actors.vital_projection(core.snapshot().session,actor).current)
	check("duplicate automatic handoff does not start another cast","none",magic.automatic_handoff().kind)
	check("ready weapon refuses actual casting",false,core.player_combat.request_ready().ok)
	check("busy ready requests are not queued","casting_busy",magic.ready(core.magic,selected_entry(2)).kind)
	check("pre-release interval succeeds",true,tick(120).ok)
	await frames(2); await shot("casting-hands-windup")
	check("authoritative windup maps to hand frame",3,preload("res://scripts/av/casting_hands.gd").sample(magic.presentation(actor).cast))
	if DisplayServer.get_name() != "headless":
		check("rendered hands follow authoritative windup frame",3,shell.first_person_visuals.casting_hands.sampled_frame)
		check("optional classic hand art decoded through real consumer",true,shell.first_person_visuals.casting_hands.diagnostic.get("ok",false))
	if stage == "mod": check("higher-resolution hand replacement reaches real consumer",640,shell.first_person_visuals.casting_hands._texture.get_width())
	check("unpaid windup delivered nothing",0,receiver.deliveries.size())
	check("release interval succeeds",true,tick(80).ok)
	check("one controlled self delivery",1,receiver.deliveries.size())
	check("release uses caster as self recipient",[actor],receiver.deliveries[0].delivery.targets)
	check("release enters recovery",true,magic.casting(actor))
	check("release clears uncast readiness",false,magic.readied(actor))
	await frames(2); await shot("casting-hands-release")
	check("recovery finishes",true,tick(80).ok)
	check("finished casting releases its rest veto",true,magic.rest_quiet())
	check("completed release work is released",{},magic._work)
	check("receiver work is released",{},receiver.pending)
	check("completed cast is released",{},magic._casts)
	check("one useful recast fact remains",true,magic._last.has(actor))
	check("quotes and controlled delivery draw no gameplay randomness",random_before,core.randomness.snapshot())
	observations.after_self = facts(); observations.deliveries = receiver.deliveries.duplicate(true)
	cost_vectors()
	await geometry_checks()
	npc_checks()
	await failure_checks()
	await input_checks_casting()
	if stage == "native":
		# The controlled caster cannot restore QUEST. Preserve that guard
		# and start a normal fresh scope after the watch/recovery exercise.
		check("controlled receiver cannot save active quests","unsupported_reconstruction",core.saves._admission(core,core.gates.session).get("kind"))
		core.gates.release(hold,"casting-test")
		await return_title()
		start_scenario()
		await wait_entry()
		await frames(5)
		check("independent native scope",true,core.snapshot().ready and not core.quests.has_native_state())
		if not core.snapshot().ready: return result()
		hold = core.gates.acquire("casting-test",core.gates.session,["simulation"])
		await native_checks()
	if fixture.get("interactive",false):
		core.gates.release(hold,"casting-test"); await return_title()
		start_scenario(); await wait_entry(); await frames(3); await press(KEY_F)
		while is_instance_valid(host): await host.get_tree().process_frame
	core.gates.release(hold,"casting-test"); await return_title()
	return result()
