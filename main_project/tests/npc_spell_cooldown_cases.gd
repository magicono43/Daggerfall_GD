extends SceneTree
## Small owner check. The room and native courses exercise real providers.
const Tactics = preload("res://scripts/data/npc_spellcasting.gd")
const Combat = preload("res://scripts/combat/enemy_attacks.gd")
const NPC = preload("res://scripts/npc/spellcasting.gd")
const Magic = preload("res://scripts/magic/casting.gd")
const Definitions = preload("res://scripts/magic/definitions.gd")
const Choice = preload("res://scripts/rule/npc_spell_choice.gd")

var checks := 0
var failures := []

func check(label: String, expected: Variant, actual: Variant) -> void:
	checks += 1
	if expected != actual: failures.append({"case":label,"expected":expected,"actual":actual})

func _init() -> void:
	var adapter := Tactics.new()
	var policy: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/spellcasting.json")).entries[0].value
	check("stock tactics","",adapter.validate_record("stock-caster",policy))
	check("shared routes",["close","self"],policy.melee_cooldown)
	check("ranged odds unaffected",40,int(policy.ranged.odds.denominator))
	check("area self uses close","close",NPC._category("area-self"))
	check("area at range uses ranged","ranged",NPC._category("area-range"))
	for value: Variant in [["self"],["close"],[],["self","close"]]:
		policy.melee_cooldown = value
		check("supported membership "+str(value),"",adapter.validate_record("other",policy))
	for value: Variant in [null,1,true,"self",["self","self"],["area-self"],["ranged"],["bow"],["melee"],[1]]:
		policy.melee_cooldown = value
		check("reject "+str(value),false,adapter.validate_record("other",policy).is_empty())
	policy.erase("melee_cooldown")
	check("legacy full policy keeps independent odds","",adapter.validate_record("other",policy))
	var attack: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/combat/enemy_attacks.json")).entries[0].value
	var context := {"level":1,"adjustment":0}
	for adjustment in [-900,-450,0,450,900]:
		context.adjustment = adjustment
		var expected := roundi((2250.0+450+adjustment)*1e9/980.0)-12500000
		check("level one reflex "+str(adjustment),expected,Combat._remaining_after_start(attack,context,750,12500000))
	context.level = 100
	check("zero interval clamps",0,Combat._remaining_after_start(attack,context,0,1))
	attack.interval_min = 400
	attack.level_factor = 0
	attack.interval_divisor = 1000
	context.adjustment = 0
	check("override and fractional remainder",387500000,Combat._remaining_after_start(attack,context,0,12500000))
	check_lanes()
	check_providers()
	check_cost_publication()
	check_effect_publication()
	check_prepared_rules()
	check_spell_fingerprints()
	check_choice()
	print(JSON.stringify({"suite":"npc-spell-cooldown","checks":checks,"failures":failures}))
	quit(0 if failures.is_empty() else 1)

func check_lanes() -> void:
	var pose := {"position":Vector3(0,0,5),"shape":{"height":1.8,"radius":0.3}}
	var direct := Vector3(0,0,10)
	var predicted := Vector3(4,0,10)
	check("blocker on current lane during lead",true,NPC._crosses_lane(pose,Vector3.ZERO,predicted,direct,true,0.45))
	pose.position = Vector3(2,0,5)
	check("blocker on predicted lane",true,NPC._crosses_lane(pose,Vector3.ZERO,predicted,direct,true,0.45))
	check("off-lane body",false,NPC._crosses_lane(pose,Vector3.ZERO,direct,direct,false,0.45))
	check("larger authored projectile reaches same body",true,NPC._crosses_lane(pose,Vector3.ZERO,direct,direct,false,1.8))
	pose.position = Vector3.ZERO
	check("initial overlap",true,NPC._crosses_lane(pose,Vector3.ZERO,direct,direct,false,0.45))

class CustomContact extends "res://scripts/combat/magic_contact_world.gd":
	func _read_context(requested: Variant) -> Dictionary:
		return {"ok":true,"requested":requested}

func check_providers() -> void:
	# Isolated adapter. Never unregister a live package from the real game.
	var adapter := Definitions.new()
	var provider: RefCounted = RefCounted.new()
	var contact := CustomContact.new(provider)
	check("original contact reader override receives both actors",["one","two"],contact.target_context("one","two").requested)
	adapter._ticket = 7
	adapter._providers = {"review.one":{"owner":weakref(provider),"version":"1.0.0"}}
	adapter._index = {"summaries":{"review-spell":{"ok":true,"fingerprint":"a","requirements":{"review.one":"1.0.0"}}}}
	var request := {"op":"check-book","fingerprints":{"review-spell":"a"}}
	check("live book",true,adapter.point_query(7,request).ok)
	check("stale publication rejected","unpublished_magic",adapter.point_query(6,request).get("kind"))
	request.fingerprints["review-spell"] = "b"
	check("replacement fingerprint rejected","incompatible_spell",adapter.point_query(7,request).get("kind"))
	request.fingerprints["review-spell"] = "a"
	provider = null
	check("expired provider rejected on same ticket","unavailable_provider",adapter.point_query(7,request).get("kind"))

class QuoteCore extends RefCounted:
	signal state_changed(previous: Dictionary, current: Dictionary, reason: String)
	var magic := {}
	var timed_effects: RefCounted
	var casting: RefCounted

class QuoteRegistry extends RefCounted:
	var ticket := 7
	var provider := "magic.open"
	var reads := 0
	func content_ticket() -> int: return ticket
	func query(_domain: String, path: String, id: String) -> Dictionary:
		var value: Dictionary
		if path == "catalog":
			reads += 1
			value = {"provider":provider}
		elif id == "default":
			value = {"value":{"targets":{"touch":1},"minimum":0,"skill_origin":100,"skill_divisor":100}}
		else:
			value = {"kind":"effect","value":{"school":"review","fixed":20,"components":{}}}
		return {"ok":true,"record":{"value":value}}

func check_cost_publication() -> void:
	var core := QuoteCore.new()
	var first := QuoteRegistry.new()
	core.magic.definitions = first
	var casting := Magic.new(core)
	var spell := {"target":"touch","effects":[{"effect":"review-effect"}]}
	var one := casting._quote_power(spell,{"review":0},true)
	var two := casting._quote_power(spell,{"review":50},true)
	check("cache only immutable provider, keep skill live",["open",20,10,1],[one.get("door"),one.cost,two.cost,first.reads])
	first.ticket += 1
	first.provider = "magic.lock"
	check("replacement winning publication","lock",casting._quote_power(spell,{"review":0},true).get("door"))
	var second := QuoteRegistry.new()
	second.ticket = first.ticket
	core.magic.definitions = second
	check("same ticket from another registry","open",casting._quote_power(spell,{"review":0},true).get("door"))
	casting.quote_power(spell,{"review":0})
	check("non-grouped quote dispatches independently",2,second.reads)
	var terms := {"targets":{"touch":1},"models":{"review-effect":casting.model("review-effect").value},"minimum":0,"origin":100,"divisor":100}
	check("cost fingerprint matches prior format",preload("res://scripts/data/variant_resolution.gd").digest(terms),casting.effect_cost_signature(spell).fingerprint)

func check_spell_fingerprints() -> void:
	const Hash = preload("res://scripts/data/variant_resolution.gd")
	var core := QuoteCore.new()
	var health := preload("res://scripts/magic/health_effects.gd").new(core)
	var effects: Array[Dictionary] = [{"variant":"review.a","settings":{"z":0.125,"a":2.0}},{"variant":"review.b","settings":{"power":-4}}]
	var payload := {"selection":{"name":"Éclair","effects":effects},"payment":{"debit":5,"cost":8},"controlled":false}
	var expected := Hash.digest(payload)
	check("nested typed spell payload keeps serialized bytes",JSON.stringify(Hash.canonical(payload)),JSON.stringify(payload,"",true))
	check("receiver accepts the original fingerprint",expected,health._hash(payload))
	var reordered := payload.duplicate(true)
	reordered.payment = {"cost":8,"debit":5}
	reordered.selection.effects[0].settings = {"a":2.0,"z":0.125}
	check("definition key order is immaterial",expected,health._hash(reordered))
	reordered.selection.effects.reverse()
	check("component order remains significant",false,expected == health._hash(reordered))
	reordered = payload.duplicate(true)
	reordered.payment.debit = 4
	check("debit remains significant",false,expected == health._hash(reordered))
	for value: Variant in [["cast-2",0,1],["review","entry","fingerprint",1,"effect","variant",2,100],{"timing_profile":{"clock":"calendar","unit_ms":60000},"family":"timed"}]:
		check("timed source and operation compatibility",Hash.digest(value),Hash.digest_plain(value))

class EffectRegistry extends RefCounted:
	var ticket := 1
	var warning := 2
	func content_ticket() -> int: return ticket
	func query(_domain: String, path: String, id: String) -> Dictionary:
		var value: Dictionary
		if path == "catalog": value = {"provider":"magic.timed-shield"}
		elif id == "default": value = {"value":{"revision":warning}}
		elif id == "review-time": value = {"kind":"timing","value":{"unit_ms":1000}}
		else: value = {"kind":"effect","value":{"timing":"review-time","warning_units":warning}}
		return {"ok":true,"record":{"value":value}}

func check_effect_publication() -> void:
	var core := QuoteCore.new()
	core.timed_effects = preload("res://scripts/magic/timed_effects.gd").new(core)
	var health := preload("res://scripts/magic/health_effects.gd").new(core)
	var registry := EffectRegistry.new()
	core.magic.definitions = registry
	check("first timed policy",2,health.model("review").value.warning_units)
	registry.ticket += 1
	registry.warning = 3
	check("timed model follows new content",3,health.model("review").value.warning_units)
	var other := EffectRegistry.new()
	other.ticket = registry.ticket
	other.warning = 5
	core.magic.definitions = other
	check("same ticket from different issuer refreshes health and timed models",[5,5,5],
		[health.model("review").value.warning_units,core.timed_effects.model("review").value.warning_units,health._policy.revision])

class ChangingCounter extends "res://scripts/magic/countermagic.gd":
	var reads := 0
	func policy() -> Dictionary:
		reads += 1
		var p := super.policy()
		p.value.reflection_limit = reads
		return p

class ChangingTimed extends "res://scripts/magic/timed_effects.gd":
	var reads := 0
	func model(id: String) -> Dictionary:
		reads += 1
		var read := super.model(id)
		read.value.warning_units = reads
		return read

class ChangingCosts extends "res://scripts/magic/casting.gd":
	var reads := 0
	func model(effect: String) -> Dictionary:
		reads += 1
		var read := super.model(effect)
		read.value.fixed = reads
		return read

## Controlled current records for invalidation cases. The room and counter
## fixtures separately publish actual packaged and loose contributions.
func rules_registry(ticket: int, limit: int, cost: int) -> RefCounted:
	var registry := preload("res://scripts/data/definition_registry.gd").new()
	var casting := {"targets":{"self":1},"minimum":0,"skill_origin":100,"skill_divisor":100}
	var policy := {"reflection_limit":limit,"order":["reflection","absorption"],"permissions":{}}
	var resources := {}
	for row: Array in [
		["magic.health:profiles","default",{"value":{"revision":1}}],
		["magic.counter:profiles","default",{"value":policy}],
		["magic.casting:profiles","default",{"value":casting}],
		["magic.casting:profiles","test-ward",{"kind":"effect","value":{"fixed":cost,"components":{}}}],
		["magic.definitions:catalog","test-ward",{"provider":"magic.timed-shield"}],
		["magic.timed:profiles","test-ward",{"kind":"effect","value":{"action":"shield","timing":"test-time","warning_units":5}}],
		["magic.timed:profiles","test-time",{"kind":"timing","value":{"unit_ms":1000}}]]:
		if not resources.has(row[0]): resources[row[0]] = {"records":{}}
		resources[row[0]].records[row[1]] = {"value":row[2]}
	registry._active = {"ticket":ticket,"resources":resources}
	return registry

func check_prepared_rules() -> void:
	var core := QuoteCore.new()
	var health := preload("res://scripts/magic/health_effects.gd").new(core)
	core.casting = Magic.new(core)
	core.timed_effects = preload("res://scripts/magic/timed_effects.gd").new(core)
	var first := rules_registry(2,2,5)
	core.magic.definitions = first
	var spell := {"target":"self","effects":[{"effect":"test-ward"}]}
	var initial := health.compatibility(spell)
	check("published ward resolves",true,initial.ok)
	if not initial.ok: return
	var signature: String = initial.fingerprint
	initial.fingerprint = "edited"
	var external: Dictionary = core.casting.model("test-ward")
	external.value.fixed = 500
	external.value.components["edited"] = true
	health.counter.policy().value.order.clear()
	check("borrowed cost terms cannot escape",{"fixed":5,"components":{}},core.casting.model("test-ward").value)
	check("detached results preserve prepared fingerprint",signature,health.compatibility(spell).fingerprint)
	check("normalized defense order stays private",["reflection","absorption","resistance"],health._counter_rules.value.order)
	var multi := spell.duplicate(true)
	multi.effects.append(multi.effects[0].duplicate(true))
	health.rules_probe = {"calls":0,"hits":0,"reads":0,"defenses":0,"compatibility_usec":0,"defense_usec":0}
	health.compatibility(multi)
	check("a bundle bypasses the single-effect table",[0,1],[health.rules_probe.hits,health._fingerprints.size()])
	first._active = rules_registry(3,2,10)._active
	var repriced: String = health.compatibility(spell).fingerprint
	check("new cost publication changes fingerprint",true,repriced != signature)
	core.magic.definitions = rules_registry(3,1,10)
	var replaced: String = health.compatibility(spell).fingerprint
	check("same ticket from different issuer changes policy",true,replaced != repriced and health._counter_rules.value.reflection_limit == 1)
	var counter: RefCounted = health.counter
	health.counter = ChangingCounter.new(health)
	check("replacement counter stays dynamic",true,health.compatibility(spell).fingerprint != health.compatibility(spell).fingerprint)
	health.counter = counter
	check("restored stock counter reloads",replaced,health.compatibility(spell).fingerprint)
	var timed := core.timed_effects
	core.timed_effects = ChangingTimed.new(core)
	check("replacement timed models stay dynamic",true,health.compatibility(spell).fingerprint != health.compatibility(spell).fingerprint)
	core.timed_effects = timed
	check("restored timed owner reloads",replaced,health.compatibility(spell).fingerprint)
	var casting := core.casting
	core.casting = ChangingCosts.new(core)
	check("overridden cost model stays dynamic",true,health.compatibility(spell).fingerprint != health.compatibility(spell).fingerprint)
	core.casting = casting
	check("restored casting owner reloads",replaced,health.compatibility(spell).fingerprint)
	var missing := rules_registry(3,1,10)
	missing._active.resources.erase("magic.counter:profiles")
	core.magic.definitions = missing
	check("missing policy rejects and retains no fingerprint",true,not health.compatibility(spell).ok and health._fingerprints.is_empty() and health._counter_rules.is_empty())
	missing._active = rules_registry(3,1,10)._active
	check("failure was not stored",replaced,health.compatibility(spell).fingerprint)
	health.retire("fixture")
	check("retirement releases prepared rules",true,health._fingerprints.is_empty() and health._counter_rules.is_empty())

func check_choice() -> void:
	var adapter := Tactics.new()
	var policy: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/spellcasting.json")).entries[0].value
	var tuning: Dictionary = policy.selection
	var merged: Dictionary = adapter.patch_record(policy,{"selection":{"reserve_magicka":17}}).value
	check("patch one tactical parameter",[17,35,7],[merged.selection.reserve_magicka,int(merged.selection.melee_percent),int(tuning.reserve_magicka)])
	check("uniform replaces weighted policy",{"mode":"uniform"},adapter.patch_record(merged,{"selection":{"mode":"uniform"}}).value.selection)
	check("Classic preserves uniform",{},Choice.tuning(policy,false))
	check("Enhanced uses tuning",tuning,Choice.tuning(policy,true))
	var sample := {"schema":Tactics.VERSION,"kind":"spell","purpose":"buff-self","provenance":{"source":"test"}}
	for value: Variant in [0,-1,1.25,null,true,1001,"2"]:
		sample.weight = value
		check("reject invalid weight "+str(value),false,adapter.validate_record("review",sample).is_empty())
	sample.weight = 1000
	sample.preference = "physical"
	check("valid defensive preference","",adapter.validate_record("review",sample))
	check("clear inherited preference","",adapter.validate_record("review",sample.merged({"preference":"none"},true)))
	sample.purpose = "harm"
	check("reject wrong purpose",false,adapter.validate_record("review",sample).is_empty())
	for value: Variant in [null,{},{"mode":"random"},{"mode":"uniform","typo":1},tuning.merged({"critical_below":51},true),tuning.merged({"reserve_magicka":-1},true),tuning.merged({"melee_percent":101},true),tuning.merged({"near_metres":-1},true),tuning.merged({"defense_multiplier":0},true)]:
		policy.selection = value
		check("reject malformed preferences",false,adapter.validate_record("review",policy).is_empty())
	policy.selection = {"mode":"uniform"}
	check("disable tactics","",adapter.validate_record("review",policy))
	check("disable in Enhanced",{},Choice.tuning(policy,true))
	policy.erase("selection")
	check("prior package stays uniform",{},Choice.tuning(policy,true))
	policy.selection = tuning.merged({"mode":"weighted"},true)
	check("both modes explicitly enabled",policy.selection,Choice.tuning(policy,false))
	var vital := {"current":{"health":25},"maximum":{"health":100}}
	check("exact critical boundary",false,Choice.below(vital,25))
	check("below emergency threshold",true,Choice.below(vital,50))
	check("critical immediate",8,Choice.weight({"preference":"immediate"},tuning,{"critical":true}))
	check("no hidden threat",1,Choice.weight({"preference":"spell"},tuning,{}))
	check("observed fire",6,Choice.weight({"preference":"fire","weight":3},tuning,{"fire":true}))
	check("free exempt",false,Choice.conserve({"debit":0,"remaining":0},7))
	check("exact reserve allowed",false,Choice.conserve({"debit":3,"remaining":7},7))
	check("cross reserve",true,Choice.conserve({"debit":3,"remaining":6},7))
	for percent in [0,35,100]:
		var choices := [{"weight":3},{"weight":2}]
		var d := Choice.distribution(choices,percent)
		var counts := [0,0,0]
		for i in d.bound: counts[Choice.index(choices,d,i)+1] += 1
		check("exhaustive outcome counts "+str(percent),[5*percent,3*d.scale,2*d.scale],counts)
