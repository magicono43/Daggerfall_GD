extends RefCounted
## Resolve the active biography and the published starting row into the ordinary
## ITEM constructor inputs. The authorization pool expires at inventory delivery.
const Grants = preload("res://scripts/data/creation_grants.gd")
const SCHEMA := "ph-starting-inventory-v1"

static func fail(reason: String) -> Dictionary:
	return {"ok":false,"kind":"starting_inventory","reason":reason}

static func attire(inputs: RefCounted, gender: String) -> Dictionary:
	var data: RefCounted = inputs.definitions
	var table: Dictionary = data.query("session.scenarios","catalog",Grants.KEY)
	var policy: Dictionary = data.query("item.construction","profiles","policy")
	if not table.ok or not policy.ok: return fail("Starting clothing definitions unavailable. Check the active content.")
	var pants: Dictionary = data.query("item.construction","profiles",table.record.value[gender].pants)
	if not pants.ok: return fail("Starting pants unavailable.")
	var dyes: Array = policy.record.value.clothing_dyes
	var styles: Array = pants.record.value.styles.neutral.keys()
	styles.sort()
	if dyes.is_empty() or styles.is_empty(): return fail("Starting clothes need a dye and variant.")
	var rng: Dictionary = inputs.random_source("starting-clothes")
	if not rng.ok: return rng
	var dye: Dictionary = rng.source.bounded(dyes.size())
	var variant: Dictionary = rng.source.bounded(styles.size())
	if not dye.ok or not variant.ok: return fail("Could not assign starting clothes.")
	return {"ok":true,"selection":{"shirt_dye":dyes[dye.value],"pants_style":styles[variant.value],"random":rng.receipt}}

static func _add(items: RefCounted, entries: Array, body: String, profile: String, quantity := 1, material := "", variant: Variant = null, slot := "", dye := "") -> Dictionary:
	var read: Dictionary = items.definition(profile)
	if not read.ok: return fail("Missing starting item "+profile+".")
	var p: Dictionary = read.record.value
	if p.get("kind") != "template" or body not in p.bodies: return fail("Incompatible starting item "+profile+" for "+body+".")
	var category := "plate" if p.type == "armor" else "weapon" if p.type == "weapon" else "neutral"
	var styles: Dictionary = p.styles.get(category,{})
	var style: String = str(variant) if variant != null else (styles.keys()[0] if styles.size() == 1 else "0")
	if not styles.has(style) or (not material.is_empty() and material not in p.materials) or (not dye.is_empty() and dye not in p.dyes):
		return fail("Unsupported starting appearance for "+profile+" ("+category+", "+style+", "+material+").")
	var entry := {"id":"grant-"+str(entries.size()),"profile":profile,"body":body,"category":category,"style":style,"quantity":quantity}
	if not material.is_empty(): entry.material = material
	if not slot.is_empty(): entry.slot = slot
	if not dye.is_empty(): entry.dye = dye
	entries.append(entry)
	return {"ok":true}

static func _reward(items: RefCounted, entries: Array, body: String, reward: Dictionary, table: Dictionary) -> Dictionary:
	var profile: String = reward.definition.record
	var material := ""
	if reward.group == 7:
		profile = "book-"+str(reward.book_id)
		var book: Dictionary = items.definition(profile)
		if not book.ok or book.record.value.get("special",{}).get("price") != reward.book_price: return fail("The assigned biography book or its price is unavailable.")
	elif reward.group == 2:
		var index: int = int(reward.material)-512
		if index < 0 or index >= table.materials.size(): return fail("Unsupported biography armor material.")
		material = table.materials[index]
	elif reward.group == 3 and reward.index != 18:
		var index := int(reward.material)
		if index < 0 or index >= table.materials.size(): return fail("Unsupported biography weapon material.")
		material = table.materials[index]
	return _add(items,entries,body,profile,reward.quantity,material,int(reward.variant) if reward.group in [2,7] else null)

static func prepare(items: RefCounted, submission: Dictionary, actor: Dictionary, table: Dictionary) -> Dictionary:
	var doll: Dictionary = items.definitions.query("item.equipment","profiles","paperdoll-stock")
	if not doll.ok: return fail("Starting body mappings unavailable.")
	var gender: String = actor.identity.gender
	var body: String = gender+"-"+str(doll.record.value.morphologies.get(actor.identity.race,""))
	var gold := 0
	var entries := []
	var checked: Dictionary
	for obligation: Dictionary in submission.draft.selections.biography.intent.obligations:
		var effect: Dictionary = obligation.effect
		if obligation.represented_in_candidate:
			if effect.type != "skill_adjustment": return fail("Unsupported represented biography effect.")
			continue
		match effect.type:
			"item_grant":
				checked = _reward(items,entries,body,obligation.reward,table)
				if not checked.ok: return checked
			"gold_adjustment": gold = maxi(0,gold+int(effect.parameters.amount))
			"social_reputation","faction_reputation": pass # CHAR keeps the addressed standing.
			_:
				if effect.type not in preload("res://scripts/char/created_player.gd").MODIFIERS: return fail("Unsupported biography effect "+effect.type)
	gold += int(table.gold)
	if gold > 2147483647: return fail("Starting money exceeds the supported coin stack.")
	checked = _add(items,entries,body,table[gender].shirt,1,"",0,"shirt",submission.start.shirt_dye)
	if not checked.ok: return checked
	checked = _add(items,entries,body,table[gender].pants,1,"",submission.start.pants_style,"pants")
	if not checked.ok: return checked
	for item in table[actor.career].equipment:
		checked = _add(items,entries,body,item.profile,int(item.quantity),item.material)
		if not checked.ok: return checked
	if submission.start.item_lights:
		var lights: Array = table.lights.keys()
		lights.sort()
		for profile: String in lights:
			for unit in int(table.lights[profile]):
				checked = _add(items,entries,body,profile)
				if not checked.ok: return checked
	var kit := {"id":"created","schema":SCHEMA,"entries":entries,"supplies":[{"id":"book","profile":table.spellbook}],
		"coins":[{"id":"starting-gold","profile":table.coin,"quantity":gold}]}
	return {"ok":true,"kit":kit}
