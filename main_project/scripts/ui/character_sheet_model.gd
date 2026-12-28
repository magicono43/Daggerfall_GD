extends RefCounted
## Read-only composition: CHAR identity/stats, ITEM custody/capacity, DATA labels.
static func kilograms(ticks: int, quantum_nanokg: int) -> int:
	# DATA requires the quantum to divide one kg exactly. Divide first so large
	# valid mod capacities never overflow by multiplying ticks into nanokg.
	return ticks/(1000000000/quantum_nanokg)
static func read(shell: RefCounted) -> Dictionary:
	var c: RefCounted = shell.core
	var scope: String = c.snapshot().session
	if not c.snapshot().ready or c.busy(): return {"ok":false,"kind":"unavailable"}
	var actor: Dictionary = c.actors.sheet_projection(scope,c.player_actor)
	if not actor.ok: return actor
	var profile: Dictionary = c.actors.definitions.query("ui.character","profiles","default")
	var career: Dictionary = c.actors.definitions.query("char.career","policy","stock")
	var details: Dictionary = c.actors.definitions.query("ui.character","profiles","details")
	if not profile.ok or not career.ok or not details.ok: return {"ok":false,"kind":"missing_profile"}
	var race: String = career.record.value.races.get(actor.identity.race,{}).get("label",actor.identity.race)
	var form: Dictionary = c.actors.forms.current()
	if not form.get("active","").is_empty(): race = form.label
	var values := {"name":actor.identity.name,"race":race,"career":actor.career_name,"level":str(actor.level),"health":"%d/%d" % [actor.current.health,actor.maximum.health],"fatigue":"%d/%d" % [actor.current.fatigue/actor.fatigue_scale,actor.maximum.fatigue/actor.fatigue_scale],"gold":"?","encumbrance":"?"}
	var equipment := {}; var pose := {}; var money := {}; var carried := {}
	var binding: Dictionary = c.interactions.player_inventory_context(scope,c.player_actor)
	if binding.ok:
		var context: Dictionary = binding.context
		var requester: Object = binding.requester.get_ref()
		equipment = c.items.equipment.projection(requester,context)
		if equipment.ok:
			if shell.host.controller.providers.inventory_art != null: pose = shell.host.controller.providers.inventory_art.paperdoll(c,context,equipment)
			money = preload("res://scripts/ui/inventory_currency.gd").snapshot_context(c,requester,context)
			if money.ok: values.gold = str(money.quantity)
			var capacity: Dictionary = c.items.capacity.projection(requester,context,context.inventory)
			if capacity.ok:
				var quantum: int = capacity.accounting.quantum_nanokg
				values.encumbrance = "%d/%d" % [kilograms(capacity.load,quantum),kilograms(capacity.capacity,quantum)]
				if capacity.binding.kind == "carried":
					carried = {"load":kilograms(capacity.load,quantum),"bonus":capacity.snapshot.bonus}
	if c.snapshot().session != scope or not c.snapshot().ready or c.busy() or c.player_actor != actor.actor or c.actors.definitions.content_ticket() != actor.content: return {"ok":false,"kind":"stale_character"}
	return {"ok":true,"session":scope,"actor":actor.actor,"content":actor.content,"revision":actor.revision,"facts":actor,"profile":profile.record.value,"details":details.record.value,"profile_fields":profile.record.fields,"values":values,"skill_labels":career.record.value.skills,"pose":pose,"money":money,"carried":carried}

# Display order from the sheet's GetClassSpecials. The racial row follows
# the class rows, with duplicates already removed by CHAR.
const SPECIAL_ORDER := [
	["paralysis","magic","poison","fire","frost","shock","disease"],
	["short_blade","long_blade","hand_to_hand","axe","blunt","missile"],
	["undead","daedra","humanoid","animals"],
	["darkness_powered_magery","light_powered_magery"],
	["iron","steel","silver","elven","dwarven","mithril","adamantium","ebony","orcish","daedric"],
	["buckler","round","kite","tower"],["leather","chain","plate"],
	["increased_magery","spell_absorption","no_spell_point_regeneration","acute_hearing","athleticism","adrenaline_rush","regenerate_health","rapid_healing"],
	["sunlight","holy_places"]]

static func special_order(option: Dictionary) -> int:
	for i in SPECIAL_ORDER.size():
		var row: Array = SPECIAL_ORDER[i]
		var index := maxi(row.find(option.target),row.find(option.category))
		if index >= 0: return i*16+index
	return SPECIAL_ORDER.size()*16

static func special_label(option: Dictionary) -> String:
	var parts := preload("res://scripts/ui/creation_traits.gd").label_parts(option)
	# Keep edited DATA labels. The creator uses uppercase and shorter variants.
	var category: String = option.category
	var target: String = option.target
	var stock := category.capitalize()+(": "+target.capitalize() if target != "none" else "")
	if category == "increased_magery": stock = "Increased Magery: "+target
	if option.label != stock: return option.label
	var prefix: String = {"expertise":"Expertise in","bonus_to_hit":"Bonus to hit","darkness_powered_magery":"Darkness-Powered Magery","light_powered_magery":"Light-Powered Magery"}.get(category,parts[0])
	var suffix: String = {"hand_to_hand":"Hand-to-Hand","immersed":"While Immersed In Water","1":"INT In Spell Points"}.get(target,parts[1])
	return prefix if suffix.is_empty() else prefix+" "+suffix
