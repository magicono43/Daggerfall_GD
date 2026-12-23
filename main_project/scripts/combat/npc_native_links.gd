extends RefCounted
## Cross-owner associations for populated native AI. Owners validate individual
## records first; this verifies the same generation without querying live actors.
const N = preload("res://scripts/data/actor_input_formats.gd")
const V = preload("res://scripts/save/native_vectors.gd")
static func fail(reason: String) -> Dictionary: return {"ok":false,"kind":"invalid_native_ai_links","reason":reason}
static func validate(payloads: Dictionary, definitions: RefCounted) -> Dictionary:
	var rules: Dictionary = payloads["base/rules"].owners
	var chars: Dictionary = payloads.get("base/character",{}).get("records",{})
	var npc: Dictionary = payloads.get("base/npc",{})
	var physical: Dictionary = rules.physical
	var sensing: Dictionary = rules.sensing
	var motion: Dictionary = rules.motion
	var observed_clock: Dictionary = preload("res://scripts/npc/movement.gd").native_observation_clock(motion,int(sensing.elapsed))
	if not observed_clock.ok: return fail("Cached observed preparation exceeds its authoritative sensing clock.")
	var layout: String = payloads.get("base/world",{}).get("layout","")
	var layout_ref := {V.LAYOUT:layout}
	var relevance: Dictionary = sensing.get("relevance",{})
	for actor: String in sensing.get("language",{}):
		if not npc.get("actors",{}).has(actor) or npc.get("defeated",{}).has(actor): return fail("First encounter requires its living NPC identity.")
	for actor: String in sensing.get("peace",{}):
		if not npc.get("actors",{}).has(actor) or npc.get("defeated",{}).has(actor): return fail("Lasting peace requires its living NPC recipient; original caster absence is permitted.")
	if not relevance.is_empty():
		for actor: String in npc.actors:
			if npc.get("defeated",{}).has(actor): continue
			var op: Dictionary = npc.records[npc.actors[actor]]
			var selected: Dictionary = definitions.point_query("npc.relevance",{"archetype":op.request.archetype})
			if not selected.ok or (selected.get("bound",false) and relevance.get("actors",{}).get(actor) != selected.profile): return fail("Relevance state omits or changes an applicable resident binding.")
			if selected.get("bound",false) and rules.enemy.states.has(actor) == relevance.get("phase_origins",{}).has(actor): return fail("A resident needs exactly one current COMBAT phase or unassigned phase reference.")
	for actor: String in relevance.get("actors",{}):
		if not npc.actors.has(actor) or npc.get("defeated",{}).has(actor): return fail("Relevance membership has no living NPC resident.")
		var op: Dictionary = npc.records[npc.actors[actor]]
		var selected: Dictionary = definitions.point_query("npc.relevance",{"archetype":op.request.archetype})
		if not selected.ok or not selected.get("bound",false) or selected.profile != relevance.actors[actor]: return fail("Relevance binding differs from actual NPC archetype.")
	for actor in rules.enemy.states:
		if npc.get("defeated",{}).has(actor): return fail("Defeated actor cannot retain attack cadence.")
		if not npc.get("actors",{}).has(actor) or not chars.has(actor): return fail("Enemy cadence has no registered CHAR/NPC actor.")
		var op: Dictionary = npc.records[npc.actors[actor]]
		var read: Dictionary = definitions.query("combat.enemy-attacks","profiles",op.archetype.get("attack","stock"))
		if not read.ok or not rules.enemy.profiles.has(op.archetype.get("attack","stock")) or rules.enemy.states[actor].phase_ns >= read.record.value.opportunity_ns: return fail("Enemy opportunity phase/profile association differs.")
	for observer in sensing.tracks:
		if npc.get("defeated",{}).has(observer): return fail("Defeated observer cannot retain sensing work.")
		if not npc.get("actors",{}).has(observer): return fail("Sensing observer has no registered NPC.")
		for target in sensing.tracks[observer]:
			if not chars.has(target): return fail("Sensing target has no CHAR identity.")
			for field in ["observation","visual","previous_visual","destination"]:
				var o: Dictionary = sensing.tracks[observer][target][field]
				if not o.is_empty() and o.layout_ticket != layout_ref: return fail("Retained observation references another layout.")
		if sensing.has("profiles"):
			var op: Dictionary = npc.records[npc.actors[observer]]
			var policy: Dictionary = definitions.query("npc.sensing","policies",op.archetype.get("sensing","stock"))
			if not policy.ok or not N.equal_input(sensing.profiles.get(observer),policy.record.value): return fail("Sensing policy differs from actual NPC archetype.")
	for actor in motion.states:
		if npc.get("defeated",{}).has(actor): return fail("Defeated actor cannot retain tactical motion.")
		var state: Dictionary = motion.states[actor]
		if not npc.get("actors",{}).has(actor) or (not state.target.is_empty() and not chars.has(state.target)) or state.ticket != layout_ref: return fail("NPC motion actor, target or layout association differs.")
		var pose: Dictionary = payloads.get("base/movement",{}).get("npcs",{}).get(actor,{})
		if pose.is_empty() or state.sequence != pose.get("motion",{}).get("sequence",0): return fail("NPC tactical and physical operation sequence differs.")
		var op: Dictionary = npc.records[npc.actors[actor]]
		var policy: Dictionary = definitions.query("npc.movement","profiles",op.archetype.get("movement","stock"))
		var expected: String = "air" if op.body.locomotion == "flying" else "aquatic" if op.body.locomotion == "swimming" else "ground"
		if not policy.ok or policy.record.value.mode != expected or not N.equal_input(motion.profiles.get(op.archetype.get("movement","stock")),policy.record.value): return fail("NPC flight/body/movement profile association differs.")
		var effective: Dictionary = policy.record.value
		if state.has("wings") != effective.has("wings"): return fail("NPC transformation capability differs.")
		if state.has("wings"):
			if state.wings.profile != op.archetype.movement: return fail("NPC transformation profile differs.")
			if int(state.wings.elapsed) == int(effective.wings.target_ns)+int(effective.wings.transition_ns):
				effective = preload("res://scripts/npc/movement.gd").flight_profile(effective)
				expected = "air"
		if state.mode not in ["",expected]: return fail("NPC active locomotion differs.")
		if motion.get("impulses",{}).has(actor) and not matching_force(motion.impulses[actor],op.body,effective):
			return fail("Saved force differs from NPC body or selected movement profile.")
	return {"ok":true}

## Motion validates the impulse itself. Only the joint snapshot binds that
## policy and vector to this actor's actual locomotion and movement profile.
static func matching_force(impulse: Dictionary, body: Dictionary, profile: Dictionary) -> bool:
	var direction: Variant = V.decode(impulse.direction,{})
	return body.get("base_weight_classic",0) > 0 and N.equal_input(impulse.policy,profile.get("knockback",{})) and direction is Vector3 and (profile.mode == "air" or direction.y == 0)

## Settled SAVE links current scalar state, never completed minute receipts.
static func practice_links(payloads: Dictionary) -> Dictionary:
	var sensing: Dictionary = payloads.get("base/rules",{}).get("owners",{}).get("sensing",{})
	var player: String = payloads.get("base/character",{}).get("player","")
	var record: Dictionary = payloads.get("base/character",{}).get("records",{}).get(player,{}).get("record",{})
	if player.is_empty() or record.is_empty() or sensing.get("practice_cursor",-1) != record.get("stealth_practice_cursor",0): return fail("Sensing/CHAR current Stealth practice cursor differs.")
	return {"ok":true}
