extends RefCounted
## Read-only presentation of captured settings. No effect execution or cost math.
const Catalog = preload("res://scripts/data/text_catalog.gd")
const Literal = preload("res://scripts/save/presentation.gd")

static func casting_line(definitions: RefCounted, locale: String, kind: String, reason: String) -> String:
	return text(definitions,locale,"casting."+kind,reason)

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

# The English shortcuts apply only to the shipped formatter. A package or
# translation receives its original numeric tokens, including zeroes.
static func stock_english(read: Dictionary) -> bool:
	return read.get("resolved_locale") == "en" and str(read.get("winner",{}).get("provider","")).begins_with("@shipped/")

static func _range(low: int, high: int) -> String:
	return str(low) if low == high else "%d to %d" % [low,high]

static func _points(low: int, high: int) -> String:
	return _range(low,high)+(" point" if low == 1 and high == 1 else " points")

static func magnitude(definitions: RefCounted, locale: String, s: Dictionary) -> String:
	var template := Catalog.lookup(definitions,"spellbook","details.magnitude_prose",locale)
	if template.ok and not stock_english(template):
		return Literal.literal(template.tokens,{"low":str(s.base_min),"high":str(s.base_max),"plus_low":str(s.plus_min),"plus_high":str(s.plus_max),"levels":str(s.per_level)})
	var base := _points(s.base_min,s.base_max)
	if s.plus_min == 0 and s.plus_max == 0: return base
	var growth := _range(s.plus_min,s.plus_max)
	if s.base_min == 0 and s.base_max == 0: base = _points(s.plus_min,s.plus_max)
	else: base += ", plus "+growth
	return base+("\nper level of the caster" if s.per_level == 1 else "\nfor every %d levels of the caster" % s.per_level)

static func formula(definitions: RefCounted, locale: String, kind: String, s: Dictionary, door: bool) -> String:
	var template := Catalog.lookup(definitions,"spellbook","details."+("magnitude_value" if kind == "magnitude" else "scaled_value"),locale)
	var fields := {"levels":str(s.per_level)}
	for key: String in s:
		if key != "per_level": fields[key] = str(s[key])
	if template.ok:
		var line := Literal.literal(template.tokens,fields)
		if door or not stock_english(template): return line
		return line.replace("per 1 level(s)","per level").replace("level(s)","levels")
	var number := "%d - %d + %d - %d\n" % [s.base_min,s.base_max,s.plus_min,s.plus_max] if kind == "magnitude" else "%d + %d " % [s.base,s.plus]
	return number+("per level" if s.per_level == 1 else "per %d levels" % s.per_level)

# Highlighting needs no formatted settings or body. Resolve the title and
# caption independently so a modded effect label survives a stock caption.
static func heading(definitions: RefCounted, locale: String, component: Dictionary) -> Dictionary:
	var read: Dictionary = definitions.point_query("magic.definitions",{"op":"effect","id":component.effect})
	if not read.ok:
		var missing := text(definitions,locale,"labels.unavailable","Effect unavailable")
		return {"label":missing,"caption":missing,"provider":""}
	var prefix: String = "effects."+component.effect
	var label: String = read.record.value.label
	var shipped := str(read.record.winner.provider).begins_with("@shipped/")
	var parts := {"label":label,"caption":label,"provider":read.record.value.provider}
	for key: String in ["title","caption"]:
		var entry := Catalog.lookup(definitions,"spellbook",prefix+"."+key,locale)
		if not entry.ok or (not shipped and stock_english(entry)): continue
		var rendered := Literal.literal(entry.tokens,{})
		if not rendered.is_empty(): parts["label" if key == "title" else key] = rendered
	return parts

static func describe(definitions: RefCounted, locale: String, component: Dictionary, target := "") -> Dictionary:
	var parts := heading(definitions,locale,component)
	var door: bool = parts.provider in ["magic.open","magic.lock"]
	var na := text(definitions,locale,"details.na","N/A")
	var values := {}; var rows := []
	for kind: String in ["duration","chance","magnitude"]:
		var value := na
		if component.settings.has(kind): value = formula(definitions,locale,kind,component.settings[kind],door)
		values[kind] = value
		rows.append(text(definitions,locale,"details."+kind,kind.capitalize())+": "+value)
	var suffix := ".prepared" if target == "self" and door else ".description"
	var authored := Catalog.lookup(definitions,"spellbook","effects."+component.effect+suffix,locale)
	if not authored.ok and parts.provider in ["magic.open","magic.lock","magic.identify","magic.create-item","magic.soul-trap"]:
		authored = Catalog.lookup(definitions,"spellbook","effects."+parts.provider.trim_prefix("magic.")+suffix,locale)
	var description: String = parts.label+"\n"+"\n".join(rows)
	if authored.ok:
		if stock_english(authored) and component.effect.begins_with("resist-") and component.settings.has("chance"):
			# Keep the original chance placeholder. The row shows the arithmetic,
			# the English body uses percentage units on both terms.
			var s: Dictionary = component.settings.chance
			values.chance = "%d%%" % s.base
			if s.plus != 0: values.chance += " + %d%% " % s.plus+("per level" if s.per_level == 1 else "per %d levels" % s.per_level)
		if component.settings.has("magnitude"):
			values.magnitude_prose = magnitude(definitions,locale,component.settings.magnitude)
		var prose := Literal.literal(authored.tokens,values)
		if not prose.is_empty():
			description += ("\n" if not door and stock_english(authored) else "\n\n")+prose
	return {"label":parts.label,"caption":parts.caption,"description":description}
