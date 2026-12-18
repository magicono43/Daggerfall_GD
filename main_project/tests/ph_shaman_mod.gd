extends RefCounted
## Exercise the same pure owners with a shorter package book and loose winners.
static func record(file: String, id: String) -> Dictionary:
	for entry: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://content/"+file+".json")).entries:
		if entry.id == id: return entry.value
	return {}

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
	policy.ranged.minimum = 0
	policy.ranged.odds = {"numerator":1,"denominator":1}
	policy["self"].odds = policy.ranged.odds
	t.write(root.path_join("tactics.json"),JSON.stringify({"domain":"npc.spellcasting","path":"profiles","operation":"add","entries":[
		{"id":"review-caster","value":policy},{"id":"review-strength","value":record("npc/spellcasting","enemy-fortify-strength")}]}))
	var spell := record("magic/timed_spells","enemy-fortify-strength")
	spell.name = "Review strength"
	spell.effects[0].settings.magnitude.base_min = 11
	spell.effects[0].settings.magnitude.base_max = 11
	t.write(root.path_join("spell.json"),JSON.stringify({"domain":"magic.definitions","path":"catalog","operation":"add","entries":[{"id":"review-strength","value":spell}]}))
	# Both ranged and self can start. Two payments exhaust affordability.
	var loose: String = mods.root.path_join("Overrides")
	t.write(loose.path_join("priority.json"),JSON.stringify({"domain":"npc.spellcasting","path":"profiles","operation":"patch","entries":[
		{"id":"review-caster","value":{"order":["self","ranged","melee"]}}]}))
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

static func verify(t: RefCounted) -> void:
	var releases := []
	for event: Dictionary in t.events:
		if event.actor == t.actor_id and event.kind == "release": releases.append(event)
	t.check("two releases then insufficient mana",2,releases.size())
	if releases.size() != 2: return
	for e: Dictionary in releases:
		t.check("loose priority and cost, package spell and power",["review-strength",110,11],[e.spell,e.spent,e.get("buff",["",0])[1]])
	if not releases.all(func(e): return e.has("buff")): return
	t.check("single extended source and ordinary expiry",true,releases[1].magicka == 10 and releases[1].buff[2] > releases[0].buff[2]
		and t.timing.physics.all(func(p): return p.buffs <= 1) and t.observations.effects.is_empty())
	t.check("modded publication runs grouped decisions",true,t.core.enemy_spells._can_group(t.core))
