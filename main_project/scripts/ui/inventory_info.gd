extends RefCounted
## Read-only physical disclosure. No generic macro execution or hidden state.
static func classic_text(classic: RefCounted, id: int, fallback: String) -> String:
	var decoded: Dictionary = preload("res://scripts/data/structured_text.gd").read(classic,id)
	if not decoded.ok: return fallback
	var text := ""
	for token: Dictionary in decoded.variants[0].tokens:
		if token.kind == "text": text += token.text
		elif token.kind in ["line_break","justify_left","justify_center","page_break"]: text += "\n"
	return text

static func equip_refusal(view: RefCounted, record: Dictionary, kind: String, fallback: String) -> String:
	var messages: Dictionary = view._presentation.get("equip_messages",{})
	if kind == "missing_equipment_definition" and record.kind == "ammo": kind = "unmapped_ammo"
	if kind not in ["broken","career_restriction","unmapped_ammo"] or not messages.has(kind): return fallback
	var source: Variant = messages[kind]
	var message := ""
	if source is String:
		message = source
	else:
		var art: RefCounted = view.shell.host.controller.providers.inventory_art
		if art == null or art.classic == null: return fallback
		# Centered records have per-line padding and a final justification token.
		var lines := classic_text(art.classic,int(source),"").strip_edges().split("\n")
		for i in lines.size(): lines[i] = lines[i].strip_edges()
		message = "\n".join(lines)
		if message.is_empty(): return fallback
	# %it uses DFU's short template name. Never rescan inserted text for macros.
	return message.replace("%it",view._name_facts(record).base) if "%it" in message else message

static func _weight(record: Dictionary) -> String:
	var kg: float = record.weight_kg*record.quantity
	return str(int(kg)) if kg == floor(kg) else "%.2f" % kg

static func _worth(record: Dictionary) -> String:
	var amount := preload("res://scripts/item/accounting.gd").multiply(record.value,record.quantity)
	return str(amount.get("value","Overflow"))

static func _condition(record: Dictionary, policy: Dictionary, durability: bool, compact: bool) -> String:
	var current: int = record.condition
	var maximum: int = record.maximum_condition
	if maximum <= 0 or current > maximum: return str(current)
	var percent := 100*current/maximum
	var label := "%d%%" % percent
	for level in policy.get("condition_labels",[]):
		if percent <= level.maximum:
			label = level.label
			break
	# Keep exact wear in the full disclosure. The small inventory panel
	# has room for the stock adjective, damage or protection and weight.
	return "%s (%d / %d)" % [label,current,maximum] if durability and not compact else label

static func _equipment(macros: Dictionary, definitions: RefCounted, record: Dictionary, mapping: Dictionary) -> void:
	# Use the same weapon profile as physical settlement. The displayed
	# range excludes actor bonuses, targets, random rolls and condition.
	if record.kind == "weapon":
		var read: Dictionary = definitions.query(preload("res://scripts/data/physical_combat.gd").DOMAIN,"profiles",record.profile)
		if not read.ok or read.record.value.kind != "weapon": return
		var weapon: Dictionary = read.record.value
		if not weapon.material_damage.has(record.material): return
		var bonus := int(weapon.material_damage[record.material])
		macros["%wdm"] = "%d - %d" % [int(weapon.range[0])+bonus,int(weapon.range[1])+bonus]
	elif record.kind == "armor" and mapping.ok:
		var read: Dictionary = definitions.query("item.equipment","profiles",mapping.record.value.protection)
		if not read.ok: return
		var material: String = record.material if not record.material.is_empty() else "none"
		var values: Dictionary = read.record.value.values.get(record.category,{})
		if not values.has(material): return
		# The paper doll uses the same signed accuracy units and DATA
		# divisor. Show the contribution of this piece alone.
		var policy: Dictionary = definitions.query("item.equipment","profiles","protection-policy")
		if not policy.ok: return
		var rating := int(-float(values[material])/float(policy.record.value.display_divisor))
		macros["%mod"] = "%+d" % rating if rating else "0"

static func describe(view: RefCounted, record: Dictionary, compact := false) -> String:
	var utility: Dictionary = view.shell.core.items.utility.disclosure(record,view.shell.host.controller.providers.presentation.locale if view.shell.host.controller.providers.presentation != null else "en")
	if record.kind == "potion" and utility.ok and utility.get("applicable",false):
		var source: RefCounted = view.shell.host.controller.providers.inventory_art.classic
		var macros := {"%po":utility.name,"%kg":_weight(record)}
		# Exact worth distinguishes otherwise unknown bottles.
		if record.state.knowledge.get("identity",false): macros["%wth"] = _worth(record)
		var details := PackedStringArray()
		for line in classic_text(source,int(utility.info_record),"%po").split("\n",false):
			var expanded := expand_line(line,macros,compact)
			if expanded.ok: details.append(expanded.text.strip_edges())
		return "\n".join(details) if not details.is_empty() else utility.name
	var enchanted: bool = record.get("state",{}).get("enchanted",false)
	var portable: bool = record.kind == "oil" or record.state.resources.has("fuel")
	var book: bool = record.kind == "book" and utility.ok and utility.has("author")
	if not portable and not enchanted and not book and utility.ok and utility.get("applicable",false): return utility.info
	if record.get("money",{}).get("form")=="letter":
		var trade: RefCounted = view.shell.core.world.trade
		return "%s\n%s %s\n%s %d %s"%[view._name(record),trade.phrase("issuer","Issued by"),trade.phrase("issuer-"+record.money.issuer,record.money.issuer),trade.phrase("remaining","Remaining"),record.money.remaining,trade.phrase("unit-"+record.money.unit,record.money.unit)]
	if record.get("money",{}).get("form") == "coin":
		var display: Dictionary = view.shell.core.items.definitions.query("item.capacity-tender","profiles","display-"+record.profile)
		var unit: Dictionary = view.shell.host.controller.providers.presentation.phrase(display.record.value.unit_label) if display.ok else {"ok":false}
		var amount: Dictionary = preload("res://scripts/item/accounting.gd").multiply(record.quantity,record.money.value)
		var Currency = preload("res://scripts/ui/inventory_currency.gd")
		if view.currency_policy().get("mode") == "balance":
			var mass: Dictionary = preload("res://scripts/item/accounting.gd").multiply(record.weight_nanokg,record.quantity)
			return "\n".join([view._name(record),Currency.phrase(view,"condition"),Currency.phrase(view,"worth",{"amount":str(amount.get("value","Overflow")),"unit":unit.get("text",record.money.unit)}),Currency.phrase(view,"info_weight",{"weight":Currency.mass(mass.value) if mass.ok else "Overflow"})])
		return "%s\nQuantity: %d\nUnit value: %d %s\nValue: %s %s\nWeight: %s%s" % [view._name(record),record.quantity,record.money.value,unit.get("text",record.money.unit),str(amount.get("value","Overflow")),unit.get("text",record.money.unit),coin_weight(record.weight_nanokg,record.quantity),"" if compact else " (%s each)" % coin_weight(record.weight_nanokg,1)]
	var configured: Dictionary = view.shell.core.items.definitions.query("item.equipment","profiles","item-info")
	if not configured.ok: return view._name(record)
	var policy: Dictionary = configured.record.value
	var definitions: RefCounted = view.shell.core.items.definitions
	var names: Dictionary = {"name":utility.name,"base":utility.name,"material":""} if book else view._name_facts(record)
	var family: String = record.kind if record.kind in ["weapon","armor","ammo"] else "misc"
	if record.kind == "armor" and names.material.is_empty(): family = "armor-no-material"
	var mapping: Dictionary = {"ok":false} if book else definitions.query("item.equipment","profiles",view.context.layout+"-"+record.profile)
	var classic: RefCounted = view.shell.host.controller.providers.inventory_art.classic
	var text_id := int(policy.records.get("book",1009)) if book else int(policy.records[family])
	var authored := classic_text(classic,text_id,policy.fallback)
	var durable: bool = enchanted or (mapping.ok and mapping.record.value.durability == "durable")
	var condition := _condition(record,policy,durable,compact)
	var macros := {"%mat %wep":names.name,"%mat %arm":names.name,"%mat":names.material,
		"%arm":names.base,"%wep":names.base,"%mit":names.base,"%it":names.name,
		"%qua":condition,"%kg":_weight(record)}
	if book:
		macros["%bt"] = utility.name
		macros["%ba"] = utility.author
	if not enchanted or record.state.knowledge.get("identity",false):
		macros["%wth"] = _worth(record)
		_equipment(macros,definitions,record,mapping)
	var lines: PackedStringArray = []
	for line in authored.split("\n"):
		if line.strip_edges().is_empty(): continue
		var expanded := expand_line(line,macros,compact)
		# Unknown authored gameplay macros omit the line. Inserted item names
		# remain literal, including percent signs, braces and unit-like words.
		if expanded.ok: lines.append(expanded.text.strip_edges())
	if enchanted:
		if lines.is_empty(): lines.append(view._name(record))
		if not "\n".join(lines).contains(condition): lines.append("Condition: "+condition)

		if utility.ok:
			for detail: String in utility.get("details",[]): lines.append(detail)
	if portable and utility.ok:
		var bottle: bool = record.kind == "oil"
		var policy_read: Dictionary = view.shell.core.items.definition(record.profile)
		if not policy_read.ok: return names.name
		var spec: Dictionary = policy_read.record.value.special
		var remaining: int = record.state.contents.volume if bottle else record.state.resources.fuel
		var locale: String = view.shell.host.controller.providers.presentation.locale
		var value := preload("res://scripts/ui/portable_light_text.gd").describe(view.shell.core.items.definitions,locale,bottle,remaining,int(spec.volume if bottle else spec.fuel),not bottle and remaining > 0 and remaining < spec.warning)
		if compact: return names.name+"\n"+value
		if lines.is_empty(): lines.append(names.name)
		if record.quantity > 1:
			var quantity := preload("res://scripts/data/text_catalog.gd").lookup(view.shell.core.items.definitions,"quick-use","quantity",locale)
			if quantity.ok: lines.append(preload("res://scripts/save/presentation.gd").literal(quantity.tokens,{"count":str(record.quantity)}))
		lines.append(value)
	if record.state.summoned:
		var remaining: int = view.shell.core.items.utility.remaining(record)
		if remaining > 0:
			if lines.is_empty(): lines.append(names.name)
			var duration: String = view.shell.summoned_duration(remaining)
			var locale: String = view.shell.host.controller.providers.presentation.locale
			lines.append(preload("res://scripts/ui/spellbook_text.gd").text(definitions,locale,"create.remaining","Summoned. Vanishes in {time:string:plain}.",{"time":duration}))
	return "\n".join(lines) if not lines.is_empty() else view._name(record)

static func coin_weight(nanokg: int, quantity: int) -> String:
	var mass: Dictionary = preload("res://scripts/item/accounting.gd").multiply(nanokg,quantity)
	if not mass.ok: return "Overflow"
	var whole: int = mass.value/1000000000
	var fraction: String = str(mass.value%1000000000).pad_zeros(9)
	# Keep the stock four places, expanding for finer authored denominations.
	while fraction.length() > 4 and fraction.ends_with("0"): fraction = fraction.substr(0,fraction.length()-1)
	return str(whole)+"."+fraction+" kg"

static func expand_line(line: String, macros: Dictionary, compact: bool) -> Dictionary:
	var result := ""
	var position := 0
	while position < line.length():
		if line[position] != "%":
			var end := line.find("%",position)
			if end < 0: end = line.length()
			var literal := line.substr(position,end-position)
			if compact:
				literal = literal.replace("kilograms","kg").replace("points of damage","damage").replace("armor rating","armor")
			result += literal
			position = end
			continue
		var matched := false
		# Composite name precedes its shorter prefix; do not recognize %it as
		# a prefix of an unsupported macro such as %item_secret.
		for key: String in macros:
			var end := position+key.length()
			if line.substr(position,key.length()) != key or (end < line.length() and line[end] in "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_"): continue
			result += macros[key]
			position = end; matched = true; break
		if not matched: return {"ok":false}
	return {"ok":true,"text":result}
