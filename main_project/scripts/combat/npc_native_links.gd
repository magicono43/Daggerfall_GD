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
	var layout: String = payloads.get("base/world",{}).get("layout","")
	var layout_ref := {V.LAYOUT:layout}
	for actor in rules.enemy.states:
		if not npc.get("actors",{}).has(actor) or not chars.has(actor): return fail("Enemy cadence has no registered CHAR/NPC actor.")
		var op: Dictionary = npc.operations[npc.actors[actor]]
		var read: Dictionary = definitions.query("combat.enemy-attacks","profiles",op.archetype.get("attack","stock"))
		if not read.ok or not rules.enemy.profiles.has(op.archetype.get("attack","stock")) or rules.enemy.states[actor].phase_ns >= read.record.value.opportunity_ns: return fail("Enemy opportunity phase/profile association differs.")
	for id in rules.enemy.outcomes:
		var r: Dictionary = rules.enemy.outcomes[id]
		if not npc.get("actors",{}).has(r.intent.actor) or not chars.has(r.intent.target): return fail("Enemy attack actor/target association absent.")
		if r.intent.source.get("kind") == "natural" and r.intent.source.get("actor") != r.intent.actor: return fail("Enemy natural source belongs to another actor.")
		if r.outcome.has("settlement"):
			var settled: Dictionary = physical.get("targets",{}).get(id,{})
			if not settled.get("complete",false) or settled.request.origin != "enemy" or settled.request.actor != r.intent.actor or settled.request.target != r.intent.target or not N.equal_input(settled.request.source,r.intent.source) or not N.equal_input(settled.get("receipt"),r.outcome.settlement): return fail("Enemy commitment/physical settlement association differs.")
	for observer in sensing.tracks:
		if not npc.get("actors",{}).has(observer): return fail("Sensing observer has no registered NPC.")
		for target in sensing.tracks[observer]:
			if not chars.has(target): return fail("Sensing target has no CHAR identity.")
			for field in ["observation","visual","previous_visual","destination"]:
				var o: Dictionary = sensing.tracks[observer][target][field]
				if not o.is_empty() and o.layout_ticket != layout_ref: return fail("Retained observation references another layout.")
		if sensing.has("profiles"):
			var op: Dictionary = npc.operations[npc.actors[observer]]
			var policy: Dictionary = definitions.query("npc.sensing","policies",op.archetype.get("sensing","stock"))
			if not policy.ok or not N.equal_input(sensing.profiles.get(observer),policy.record.value): return fail("Sensing policy differs from actual NPC archetype.")
	for minute in sensing.practice:
		var state: Dictionary = sensing.practice[minute]
		var retained: Dictionary = chars.get(state.request.actor,{}).get("record",{}).get("perception_practice",{}).get(minute,{})
		if not N.equal_input(retained.get("request"),state.request) or not N.equal_input(retained.get("result"),state.ack): return fail("Sensing/CHAR practice acknowledgement differs.")
	for id in sensing.outcomes:
		var r: Dictionary = sensing.outcomes[id]
		var settled: Dictionary = physical.get("targets",{}).get(id,{})
		if not settled.get("complete",false) or settled.request.actor != r.attacker or settled.request.target != r.victim: return fail("Retaliation has no matching actual physical outcome.")
	for actor in motion.states:
		var state: Dictionary = motion.states[actor]
		if not npc.get("actors",{}).has(actor) or (not state.target.is_empty() and not chars.has(state.target)) or state.ticket != layout_ref: return fail("NPC motion actor, target or layout association differs.")
		var pose: Dictionary = payloads.get("base/movement",{}).get("npcs",{}).get(actor,{})
		if pose.is_empty() or state.sequence != pose.get("motion",{}).get("sequence",0): return fail("NPC tactical and physical operation sequence differs.")
	for id in physical.get("impulses",{}):
		var r: Dictionary = physical.impulses[id]
		if not N.equal_input(motion.impulse_receipts.get(id,{}).get("request"),r): return fail("Physical impulse lacks its NPC acknowledgement.")
	return {"ok":true}
