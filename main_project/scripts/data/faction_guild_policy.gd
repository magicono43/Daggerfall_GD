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

# DFU Internal_Strings.csv, ordered from rank zero.
const TITLES := {
	"fighters":"Apprentice|Journeyman|Swordsman|Protector|Defender|Warder|Guardian|Champion|Warrior|Master",
	"mages":"Apprentice|Journeyman|Evoker|Conjurer|Magician|Enchanter|Warlock|Wizard|Master Wizard|Archmage",
	"thieves":"Apprentice|Journeyman|Filcher|Crook|Robber|Bandit|Thief|Ringleader|Mastermind|Master Thief",
	"dark-brotherhood":"Apprentice|Journeyman|Operator|Slayer|Executioner|Punisher|Terminator|Assassin|Dark Brother|Master Assassin",
	"temple":"Novice|Initiate|Acolyte|Adept|Curate|Disciple|Brother|Diviner|Master|Patriarch",
	"knightly-order":"Aspirant|Squire|Gallant|Chevalier|Keeper|Knight Brother|Commander|Marshall|Seneschal|Paladin"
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
	var ranks := []
	for title in TITLES[guild.group].split("|"): ranks.append(["rank-"+str(ranks.size()),title])
	guild.rules = {"base":"membership-v1","ranks":ranks,"benefits":{"base":"order" if ORDERS.has(legacy) else guild.variant}}
	if legacy in [42,108]:
		guild.rules.retain = 0
		guild.rules.recruit = {"threshold":10 if legacy==42 else 15,"minutes":4320,"context":"outside","retry":-1,
			"weights":{"exterior-lock":1,"pickpocket":1,"theft":1} if legacy==42 else {"civilian-murder":5,"watch-kill":1},
			"quest":Catalog.Rules.PINNED[path+"#faction-"+str(legacy)]}
	record.fact_v1 = {"guild":guild}

static func denial(id: String, reason: String) -> int:
	if id=="packs/dfu#faction-40": return 612 if reason=="standing" else 611
	return 0

static func label(service: String) -> Array:
	var number := service.trim_prefix("guild-")
	match int(number) if number.is_valid_int() and service=="guild-"+str(int(number)) else -1:
		63,851,804,807,240,846: return ["quests","Get Quest",KEY_G]
		61,849,803,839,247,241,250,249,254,245,252,243: return ["training","Training",KEY_R]
		60: return ["mage-spells","Buy Spells",KEY_B]
		496: return ["spells","Buy Spells",KEY_B]
		64,497: return ["make","Make Spells",KEY_M]
		62: return ["teleport","Teleportation",KEY_L]
		65,480: return ["items","Buy Magic Items",KEY_B]
		802,481: return ["enchant","Make Magic Items",KEY_M]
		66,475,456,488,482,498,470,492,464: return ["summon","Daedra Summoning",KEY_D]
		801: return ["identify","Identify",KEY_I]
		850: return ["repairs","Repairs",KEY_R]
		810: return ["donate","Make Donation",KEY_D]
		813: return ["cure","Cure Disease",KEY_C]
		805: return ["sell","Sell Magic Items",KEY_S]
		806,842: return ["spy","Spymaster",KEY_S]
		843,455: return ["souls","Buy Soulgems",KEY_B]
		841,473,453,485,468,490,462: return ["potions","Buy Potions",KEY_B]
		840,474,454,487,469,491,463: return ["mix","Make Potions",KEY_M]
		845: return ["armor","Receive Armor",KEY_R]
		848: return ["house","Receive House",KEY_R]
	return ["other","Service",KEY_S]
