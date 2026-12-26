extends RefCounted
## Import translations only. Applied to pinned input before any overlays.
## DFU 1.1.1 Game/Guilds/* guildSkills (not training skills), MIT.
const Catalog = preload("res://scripts/fact/catalog.gd")
const HALLS := {82:21,84:22,88:24,92:26,94:27,98:29,106:33,36:35}
const ORDERS := {411:"horn",368:"dragon",410:"flame",417:"hawk",413:"owl",409:"rose",415:"wheel",408:"candle",414:"raven",416:"scarab"}
const GROUPS := {
	40:["mages","alteration destruction illusion mysticism restoration thaumaturgy"],
	42:["thieves","backstabbing climbing lockpicking pickpocket short-blade stealth streetwise"],
	108:["dark-brotherhood","archery backstabbing climbing critical-strike daedric destruction short-blade stealth streetwise"],
	21:["arkay","axe backstabbing daedric destruction medical restoration short-blade"],
	22:["zenithar","blunt-weapon centaurian daedric etiquette giantish harpy mercantile orcish pickpocket spriggan streetwise thaumaturgy"],
	24:["mara","archery critical-strike daedric etiquette harpy illusion medical nymph restoration streetwise"],
	26:["akatosh","alteration daedric destruction dragonish long-blade running stealth"],
	27:["julianos","alteration daedric impish lockpicking mysticism short-blade thaumaturgy"],
	29:["dibella","daedric etiquette illusion lockpicking long-blade nymph orcish restoration"],
	33:["stendarr","axe blunt-weapon critical-strike daedric dodging medical restoration"],
	35:["kynareth","archery climbing daedric destruction dodging dragonish harpy illusion jumping running stealth"]
}

static func apply(record: Dictionary, legacy: int, path: String) -> void:
	if HALLS.has(legacy):
		record.fact_v1 = {"provider":path+"#faction-"+str(HALLS[legacy])}
		return
	# Membership group tags alone do not confer provider status (shop 510).
	if legacy!=41 and not ORDERS.has(legacy) and not GROUPS.has(legacy): return
	var guild := Catalog.Guild.duplicate(true)
	if ORDERS.has(legacy):
		guild.group = "knightly-order"
		guild.variant = ORDERS[legacy]
		guild.skills = ["archery","critical-strike","dragonish","etiquette","giantish","long-blade","medical"]
	elif GROUPS.has(legacy):
		guild.variant = GROUPS[legacy][0]
		guild.group = "temple" if legacy<40 else guild.variant
		guild.skills = Array(GROUPS[legacy][1].split(" "))
	record.fact_v1 = {"guild":guild}
