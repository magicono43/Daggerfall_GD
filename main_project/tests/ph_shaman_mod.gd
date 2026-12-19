extends RefCounted
## Exercise the same pure owners with a shorter package book and loose winners.
static func record(file: String, id: String) -> Dictionary:
	for entry: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://content/"+file+".json")).entries:
		if entry.id == id: return entry.value
	return {}

## The former demonstration book remains a controlled tactics benchmark.
const CONTROL_BOOK := ["enemy-fire-dart","enemy-shock-touch","enemy-lesser-heal","enemy-fortify-strength","enemy-shield","enemy-resist-fire","enemy-spell-absorption","enemy-spell-reflection","enemy-cure-paralysis","starter-invisibility-normal","starter-chameleon-normal","enemy-paralysis","enemy-silence","enemy-regeneration","enemy-lingering-flame"]
static func control_book() -> Dictionary:
	return {"mode":"explicit","entries":CONTROL_BOOK.duplicate(),"tiers":[]}

static func control(t: RefCounted, mods: RefCounted) -> void:
	var actors := [{"id":"dungeon-orc-shaman","value":{"spells":control_book()}},
		{"id":"dungeon-imp","value":{"spells":{"mode":"explicit","entries":["enemy-magic-dart","enemy-shock-touch"],"tiers":[]}}}]
	t.write(mods.root.path_join("Overrides/control-books.json"),JSON.stringify({"domain":"npc.archetypes","path":"catalog","operation":"patch","entries":actors}))

## Double the assigned book in the same room. The added projectiles are
## valid, but none is in range. Current eligible choices must stay identical.
static func expand(t: RefCounted, mods: RefCounted) -> void:
	var root: String = mods.root.path_join("Overrides")
	var book: Dictionary = control_book()
	var dart := record("magic/enemy_spells","enemy-fire-dart")
	var harm := record("npc/spellcasting","enemy-fire-dart")
	var spells := []
	var purposes := []
	for i in 15:
		var id := "review-dart-"+str(i)
		book.entries.append(id)
		spells.append({"id":id,"value":dart.merged({"name":"Review dart "+str(i)},true)})
		purposes.append({"id":id,"value":harm})
	t.write(root.path_join("more-spells.json"),JSON.stringify({"domain":"magic.definitions","path":"catalog","operation":"add","entries":spells}))
	t.write(root.path_join("more-purposes.json"),JSON.stringify({"domain":"npc.spellcasting","path":"profiles","operation":"add","entries":purposes}))
	t.write(root.path_join("more-assigned.json"),JSON.stringify({"domain":"npc.archetypes","path":"catalog","operation":"patch","entries":[{"id":"dungeon-orc-shaman","value":{"spells":book}}]}))

static func verify_index(t: RefCounted, assigned: Array) -> void:
	var book: RefCounted = t.core.magic
	var actor: String = t.actor_id
	var current: Dictionary = book.npc_groups(t.scope,actor,assigned)
	t.check("current book groups available",true,current.ok)
	if not current.ok: return
	t.check("resolved book length",30 if t.stage == "shaman-expanded" else 15,assigned.size())
	var expected: Dictionary = current.groups.duplicate(true)
	current.groups.clear()
	var again: Dictionary = book.npc_groups(t.scope,actor,assigned)
	t.check("detached stable groups",true,again.ok and not again.rebuilt and again.groups == expected)
	var invalid: Array = assigned.duplicate()
	invalid.append("missing-review-spell")
	t.check("unknown assignment rejected","missing_entry",book.npc_groups(t.scope,actor,invalid).get("kind"))
	t.check("failed assignment leaves previous index",false,book.npc_groups(t.scope,actor,assigned).get("rebuilt",true))
	# Move a known entry through the ordinary owner after the timed sample.
	var selected: Dictionary = book.npc_selection(t.scope,actor,assigned[0])
	if not selected.ok:
		t.check("learned spell available",true,false)
		return
	var moved: Dictionary = book.move(selected.intent,1)
	t.check("owner accepts spellbook reorder",true,moved.ok and moved.changed)
	if not moved.ok or not moved.changed: return
	var changed: Dictionary = book.npc_groups(t.scope,actor,assigned)
	t.check("new revision rebuilds in stable ID order",true,changed.ok and changed.rebuilt and changed.groups == expected)
	t.check("rebuilding the index uses no draws",t.observations.rng,t.core.randomness.snapshot().sources)

static func install(t: RefCounted, mods: RefCounted) -> void:
	var root: String = mods.root.path_join("Mods/ShamanReview")
	var package: Dictionary = t.manifest("shaman.review")
	package.capabilities = ["data.npc-archetypes-v1","data.npc-spellcasting-v1","data.magic-definitions-v1"]
	package.content = ["actor.json","tactics.json","spell.json"]
	t.write(root.path_join("mod.json"),JSON.stringify(package))
	var book := {"mode":"explicit","entries":["enemy-fire-dart","review-strength","enemy-lesser-heal"],"tiers":[]}
	t.write(root.path_join("actor.json"),JSON.stringify({"domain":"npc.archetypes","path":"catalog","operation":"patch","entries":[
		{"id":"dungeon-orc-shaman","value":{"spellcasting":"review-caster","spells":book}}]}))
	var policy := record("npc/spellcasting","stock-caster")
	policy.selection.mode = "weighted"
	policy.selection.defense_multiplier = 4
	var purpose := record("npc/spellcasting","enemy-fortify-strength")
	purpose.weight = 5
	purpose.preference = "approach"
	policy.ranged.minimum = 0
	policy.ranged.odds = {"numerator":1,"denominator":1}
	policy["self"].odds = policy.ranged.odds
	t.write(root.path_join("tactics.json"),JSON.stringify({"domain":"npc.spellcasting","path":"profiles","operation":"add","entries":[
		{"id":"review-caster","value":policy},{"id":"review-strength","value":purpose}]}))
	var spell := record("magic/timed_spells","enemy-fortify-strength")
	spell.name = "Review strength"
	spell.effects[0].settings.magnitude.base_min = 11
	spell.effects[0].settings.magnitude.base_max = 11
	t.write(root.path_join("spell.json"),JSON.stringify({"domain":"magic.definitions","path":"catalog","operation":"add","entries":[{"id":"review-strength","value":spell}]}))
	# Both ranged and self can start. Two payments exhaust affordability.
	var loose: String = mods.root.path_join("Overrides")
	t.write(loose.path_join("priority.json"),JSON.stringify({"domain":"npc.spellcasting","path":"profiles","operation":"patch","entries":[
		{"id":"review-caster","value":{"order":["self","ranged","melee"],"melee_cooldown":["close"],"selection":{"defense_multiplier":3}}},
		{"id":"review-strength","value":{"preference":"none"}}]}))
	var cost: Dictionary = record("magic/casting","default").value
	cost.minimum = 110
	t.write(loose.path_join("cost.json"),JSON.stringify({"domain":"magic.casting","path":"profiles","operation":"patch","entries":[{"id":"default","value":{"value":cost}}]}))
	var model: Dictionary = record("magic/timed","fortify-strength").value
	model.timing = "short-review"; model.warning_units = 2
	# Leave room for a second use even when Strength reaches its original cap.
	model.cap_bonus = 11
	var short := record("magic/timed","rounds")
	short.value = {"clock":"gameplay","alignment":"relative","unit_ms":350,"simulated":"advance"}
	t.write(loose.path_join("short.json"),JSON.stringify({"domain":"magic.timed","path":"profiles","operation":"add","entries":[{"id":"short-review","value":short}]}))
	t.write(loose.path_join("effect.json"),JSON.stringify({"domain":"magic.timed","path":"profiles","operation":"patch","entries":[{"id":"fortify-strength","value":{"value":model}}]}))

static func check_rejection(t: RefCounted, mods: RefCounted, source: String) -> bool:
	# Only package rescans can adopt corrected files before publication.
	# Loose overrides are read once at launch and remain locked.
	var path: String = mods.root.path_join("Mods/ShamanReview/tactics.json")
	var good := FileAccess.get_file_as_string(path)
	var invalid: Dictionary = JSON.parse_string(good)
	var bad_policy: Dictionary = invalid.entries[0].value.duplicate(true)
	bad_policy.melee_cooldown = ["ranged"]
	invalid.entries.append({"id":"review-invalid","value":bad_policy})
	t.write(path,JSON.stringify(invalid))
	mods.rescan()
	t.host.controller.select_folder(source)
	var result: Dictionary = t.host.controller.prepared_content
	var issues: Array = result.get("issues",[])
	var rejected: bool = not result.ok and issues.any(func(issue): return issue.get("record") == "review-invalid" and "Melee cooldown" in issue.reason and issue.provider.provider == "shaman.review") and t.host.controller.providers.magic_data._index.is_empty()
	t.check("ranged membership rejects the complete candidate",true,rejected)
	t.write(path,good)
	if not rejected:
		t.observations.rejection = result.get("issues",[])
		return false
	invalid = JSON.parse_string(good)
	invalid.entries[1].value.weight = 0
	t.write(path,JSON.stringify(invalid))
	mods.rescan()
	t.host.controller.check_content()
	result = t.host.controller.prepared_content
	issues = result.get("issues",[])
	rejected = not result.ok and issues.any(func(issue): return issue.get("record") == "review-strength" and "Spell weight" in issue.reason and issue.provider.provider == "shaman.review") and t.host.controller.providers.magic_data._index.is_empty()
	t.check("bad weight rejects package before later unrelated preference patch",true,rejected)
	t.write(path,good)
	if not rejected:
		t.observations.rejection = issues.slice(0,6)
		return false
	mods.rescan()
	t.host.controller.check_content()
	return true

static func verify(t: RefCounted) -> void:
	var releases := []
	for event: Dictionary in t.events:
		if event.actor == t.actor_id and event.kind == "release": releases.append(event)
	t.check("two releases then insufficient mana",2,releases.size())
	if releases.size() != 2: return
	var ticks: Array = t.timing.physics
	t.check("loose self exemption then physical fallback after exhausting mana",true,
		ticks.slice(0,releases.back().tick).all(func(p): return p.cooldown_ns == 0)
		and ticks.slice(releases.back().tick).any(func(p): return p.cooldown_ns > 0))
	for e: Dictionary in releases:
		t.check("loose priority and cost, package spell and power",["review-strength",110,11],[e.spell,e.spent,e.get("buff",["",0])[1]])
	if not releases.all(func(e): return e.has("buff")): return
	t.check("single extended source and ordinary expiry",true,releases[1].magicka == 10 and releases[1].buff[2] > releases[0].buff[2]
		and t.timing.physics.all(func(p): return p.buffs <= 1) and t.observations.effects.is_empty())
	t.check("modded publication runs grouped decisions",true,t.core.enemy_spells._can_group(t.core))
	var ai: RefCounted = t.core.enemy_spells
	var settings: Dictionary = ai._policies["review-caster"].selection
	t.check("loose tuning keeps package mode",["weighted",3],[settings.mode,int(settings.defense_multiplier)])
	t.check("clear preference while preserving package weight",["none",5],[ai._purposes["review-strength"].preference,int(ai._purposes["review-strength"].weight)])
	if t.details:
		var first: Dictionary = ticks[3].ai[t.actor_id].queries.choice
		t.check("real draw uses single weighted custom spell",[1,5],[first.count,first.bound])
	var assigned: Array = t.core.enemy_spells._bindings[t.actor_id].spells
	var index: Dictionary = t.core.magic.npc_groups(t.scope,t.actor_id,assigned)
	t.check("custom spell ID reaches resolved delivery group",true,index.ok and not index.rebuilt and index.groups["self"] == ["enemy-lesser-heal","review-strength"] and index.groups.ranged == ["enemy-fire-dart"])

## After timing only. Use live CHAR, MAGIC prices and the same assigned book.
static func verify_reserve(t: RefCounted, bound: Dictionary) -> void:
	var ai: RefCounted = t.core.enemy_spells
	var policy: Dictionary = bound.policy.duplicate(true)
	if not t.set_pool("magicka",7).ok:
		t.check("set current magicka for reserve",true,false)
		return
	var conserved: Dictionary = ai._candidates(t.actor_id,bound.binding,policy)
	t.check("healthy caster conserves a real healing reserve",[],conserved.get("candidates",["failed"]))
	policy.selection.reserve_magicka = 0
	var spend: Dictionary = ai._candidates(t.actor_id,bound.binding,policy)
	t.check("same magicka permits close offense with zero reserve",true,spend.ok and spend.candidates.any(func(c): return c.category == "close"))
	policy.selection.reserve_magicka = 7
	if not t.set_pool("health",1).ok:
		t.check("wound caster for reserve",true,false)
		return
	var heal: Dictionary = ai._candidates(t.actor_id,bound.binding,policy)
	t.check("only health recovery can use the reserve",true,heal.ok and not heal.candidates.is_empty() and heal.candidates.all(func(c): return ai._purposes[c.selection.spell].purpose == "heal-self"))
	var blocked: Dictionary = ai._candidates(t.actor_id,bound.binding,policy,true)
	t.check("emergency cannot bypass cooldown",[],blocked.get("candidates",["failed"]))
	t.check("reserve projections never draw",t.observations.rng,t.core.randomness.snapshot().sources)
