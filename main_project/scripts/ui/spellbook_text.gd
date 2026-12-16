extends RefCounted
## Read-only presentation of captured settings. No effect execution or cost math.
const Catalog = preload("res://scripts/data/text_catalog.gd")
const Literal = preload("res://scripts/save/presentation.gd")

static func text(definitions: RefCounted, locale: String, key: String, fallback: String, values := {}) -> String:
	var read := Catalog.lookup(definitions,"spellbook",key,locale)
	if read.ok:
		var rendered := Literal.literal(read.tokens,values)
		if not rendered.is_empty(): return rendered
	if values.is_empty(): return fallback # Names/labels are literal owner data.
	var signatures := []
	for name: String in values: signatures.append(name+":string:plain")
	var parsed := preload("res://scripts/data/text_tokens.gd").parse(fallback,signatures)
	return Literal.literal(parsed.get("tokens",[]),values)

static func describe(definitions: RefCounted, locale: String, component: Dictionary, target := "") -> Dictionary:
	var read: Dictionary = definitions.point_query("magic.definitions",{"op":"effect","id":component.effect})
	var label: String = read.record.value.label if read.ok else component.effect
	var prefix: String = "effects."+component.effect
	var caption := text(definitions,locale,prefix+".caption",label)
	var na := text(definitions,locale,"details.na","N/A")
	var values := {}; var rows := []
	for kind: String in ["duration","chance","magnitude"]:
		var value := na
		if component.settings.has(kind):
			var setting: Dictionary = component.settings[kind]
			if kind == "magnitude":
				value = text(definitions,locale,"details.magnitude_value","{base_min:string:plain} - {base_max:string:plain} + {plus_min:string:plain} - {plus_max:string:plain}\nper {levels:string:plain} level(s)",{"base_min":str(setting.base_min),"base_max":str(setting.base_max),"plus_min":str(setting.plus_min),"plus_max":str(setting.plus_max),"levels":str(setting.per_level)})
			else:
				value = text(definitions,locale,"details.scaled_value","{base:string:plain} + {plus:string:plain} per {levels:string:plain} level(s)",{"base":str(setting.base),"plus":str(setting.plus),"levels":str(setting.per_level)})
		values[kind] = value
		rows.append(text(definitions,locale,"details."+kind,kind.capitalize())+": "+value)
	if component.settings.has("magnitude"):
		var s: Dictionary = component.settings.magnitude
		values.magnitude_prose = text(definitions,locale,"details.magnitude_prose","{low:string:plain} to {high:string:plain} points, plus {plus_low:string:plain} to {plus_high:string:plain} points for every {levels:string:plain} level(s) of the caster",{"low":str(s.base_min),"high":str(s.base_max),"plus_low":str(s.plus_min),"plus_high":str(s.plus_max),"levels":str(s.per_level)})
	var prose := ""
	# Description tokens may use any of these disclosed setting strings. Inserted
	# content is literal, with no recursive expansion or executable macro service.
	var suffix := ".prepared" if target == "self" and read.ok and read.record.value.provider in ["magic.open","magic.lock"] else ".description"
	var authored := Catalog.lookup(definitions,"spellbook",prefix+suffix,locale)
	if not authored.ok and read.ok and read.record.value.provider in ["magic.open","magic.lock","magic.identify","magic.create-item","magic.soul-trap"]:
		authored = Catalog.lookup(definitions,"spellbook","effects."+read.record.value.provider.trim_prefix("magic.")+suffix,locale)
	if authored.ok:
		var rendered := Literal.literal(authored.tokens,values)
		if not rendered.is_empty(): prose = rendered
	var description := label+"\n"+"\n".join(rows)
	if not prose.is_empty(): description += "\n\n"+prose
	return {"label":label,"caption":caption,"description":description}
