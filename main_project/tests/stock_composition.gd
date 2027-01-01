extends RefCounted
## Reviewed stock DATA composition. Include registered domains with no resources.
## Edit only after checking the source changes and the reported per-path deltas.
const EXPECTED := {
	"actor.baseline":{"activity":1,"death":2,"policy":1,"recovery":1,"vitals":1},
	"actor.breath":{"policy":1},
	"actor.inputs":{"catalog":500},
	"actor.resource-consequences":{"profiles":1},
	"av.combat-feedback":{"profiles":1},
	"av.dungeon-lighting":{"profiles":1},
	"av.dungeon-music":{"playlists":1,"settings":17},
	"av.enemy-visuals":{"catalog":4083},
	"av.first-person":{"profiles":1},
	"av.local-audio":{"dungeon-ambience":15,"dungeon-scenery":8,"profiles":10},
	"av.spells":{"profiles":6},
	"av.view":{"catalog":12},
	"av.world-presentation":{"catalog":147},
	"char.biography":{"books":90,"policy":1,"texts":250},
	"char.career":{"policy":1,"sources":1},
	"char.creation":{"flows":1},
	"char.identity":{"policy":1},
	"char.starting":{"policy":1},
	"combat.archery":{"profiles":1},
	"combat.corpses":{"profiles":64},
	"combat.enemy-attacks":{"profiles":43},
	"combat.physical":{"profiles":87},
	"combat.player-attacks":{"profiles":1},
	"faction-quest.inputs":{"packs/dfu":653},
	"geography.inputs":{"packs/classic":15325},
	"item-spell.inputs":{"catalog":436},
	"item.capacity-tender":{"profiles":11},
	"item.collections":{"policies":19},
	"item.construction":{"profiles":364},
	"item.equipment":{"profiles":238},
	"item.loot":{"catalog":180},
	"layout.inputs":{"packs/classic":16546,"packs/m2":1,"packs/ph":2},
	"loc.automap":{"profiles":1},
	"loc.mechanisms":{"layouts":1,"profiles":1},
	"loc.solidity":{"policy":1},
	"magic.attribute":{"profiles":24},
	"magic.casting":{"profiles":133},
	"magic.conditions":{"profiles":70},
	"magic.counter":{"profiles":5},
	"magic.definitions":{"catalog":294},
	"magic.health":{"profiles":18},
	"magic.objects":{"profiles":53},
	"magic.timed":{"profiles":47},
	"media.assets":{},
	"mod.preferences":{},
	"move.air":{"policy":1},
	"move.climb":{"policy":1},
	"move.feedback":{"policy":1},
	"move.ground":{"policy":1},
	"move.interactions":{"profiles":2},
	"move.mechanism":{"policy":3},
	"move.traversal":{"policy":1},
	"npc.archetypes":{"catalog":227},
	"npc.movement":{"profiles":9},
	"npc.relevance":{"profiles":1},
	"npc.sensing":{"policies":1},
	"npc.spellcasting":{"profiles":41},
	"readables.works":{"catalog":92},
	"rule.holidays":{"annual":53},
	"save.policy":{"policies":1},
	"session.scenarios":{"catalog":4},
	"text.catalogs":{"character":144,"creation":20,"currency":9,"hud":73,"portable-lights":29,"quick-use":22,"recovery":138,"rest":24,
		"save-publication":14,"save-slots":130,"spellbook":363,"status":32,"weapon-materials":15},
	"text.fonts":{"installed":2},
	"time.calendar":{"policy":1},
	"time.rest":{"policies":1},
	"ui.character":{"profiles":2},
	"ui.hud":{"profiles":1},
	"ui.quick-use":{"profiles":1},
	"ui.spell-icons":{},
	"ui.spellbook":{"profiles":1},
	"ui.status":{"profiles":1},
	"world.arrivals":{"packs/classic":1,"packs/ph":1},
	"world.origin":{"policy":1},
	"world.terrain":{"packs/stock":11},
	"world.variants":{"packs/project":1},
}

static func compare(registry: RefCounted, resources: Dictionary) -> Dictionary:
	var changes := []
	var paths := 0
	var records := 0
	var counts: Dictionary = registry.catalog_counts()
	for domain: String in registry._adapters:
		if not EXPECTED.has(domain): changes.append("added domain "+domain)
	for domain: String in EXPECTED:
		if not registry._adapters.has(domain): changes.append("removed domain "+domain)
		for path: String in EXPECTED[domain]:
			var key := domain+":"+path
			var expected: int = EXPECTED[domain][path]
			paths += 1
			records += expected
			if not resources.has(key):
				changes.append("removed %s (%+d records)" % [key,-expected])
			else:
				var actual: int = resources[key].records.size()
				if actual != expected:
					changes.append("%s %d -> %d (%+d records)" % [key,expected,actual,actual-expected])
	for key: String in resources:
		if not EXPECTED.get(key.get_slice(":",0),{}).has(key.get_slice(":",1)):
			changes.append("added %s (%+d records)" % [key,resources[key].records.size()])
	changes.sort()
	return {"expected":[EXPECTED.size(),paths,records],"actual":[registry._adapters.size(),counts.resources,counts.records],"changes":changes}

## Only inspect declarations, registered cases and the observations already
## produced by the first candidate. Full validator runs belong to projections.
static func guards(registry: RefCounted, cases: Dictionary, preparation: Dictionary, qualified: bool, pin: String) -> Dictionary:
	var declared := []
	var problems := []
	for domain: String in registry._adapters:
		if registry._adapters[domain].declaration.has("reference_projection"):
			declared.append(domain)
			if not cases.has(domain): problems.append("uncovered projection "+domain)
	for domain: String in cases:
		if domain not in declared: problems.append("stale projection case "+domain)
	if qualified:
		var actual: String = preparation.get("cache_generator","")
		if actual.is_empty():
			problems.append("missing cache generator observation")
		elif actual != pin:
			problems.append("cache generator pin mismatch: expected "+pin+", measured "+actual)
		var cache: Variant = preparation.get("cache")
		for domain in ["geography.inputs","layout.inputs"]:
			var entry: Variant = cache.get(domain) if cache is Dictionary else null
			if not entry is Dictionary or not entry.get("hit") is bool:
				problems.append("missing cache observation "+domain)
	problems.sort()
	declared.sort()
	return {"problems":problems,"projections":declared,"cache_qualified":qualified}
