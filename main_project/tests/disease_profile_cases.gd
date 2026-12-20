extends RefCounted
## Stock expectations from DFU 1.1.1 DiseaseEffect.GetClassicDiseaseData
## and MagicAndEffectsEnums.Diseases. RSC ID = 100 + enum ordinal.
## Each entry gives the profile suffix, label, inclusive daily range and
## the nonzero columns of STR INT WIL AGI END PER SPD LUC HEA FAT SPL.
const DISEASES := {
	100:["witches-pox","Witches' Pox",[2,10],["strength","endurance","health"]],
	101:["plague","Plague",[3,30],["strength","willpower","agility","endurance","personality","speed","luck","health","fatigue","magicka"]],
	102:["yellow-fever","Yellow Fever",[5,10],["willpower","endurance","health"]],
	103:["stomach-rot","Stomach Rot",[1,5],["health"]],
	104:["consumption","Consumption",[2,10],["strength","willpower","agility"]],
	105:["brain-fever","Brain Fever",[1,5],["willpower","personality","health"]],
	106:["swamp-rot","Swamp Rot",[2,10],["strength","willpower","agility"]],
	107:["caliron-s-curse","Caliron's Curse",[5,10],["strength","agility","speed"]],
	108:["cholera","Cholera",[5,30],["strength","intelligence","willpower","agility","endurance","personality","speed","luck","health","fatigue","magicka"]],
	109:["leprosy","Leprosy",[5,30],["strength","intelligence","willpower","agility","endurance","personality","speed","luck","health","fatigue"]],
	110:["wound-rot","Wound Rot",[2,4],["strength","endurance","health"]],
	111:["red-death","Red Death",[2,10],["endurance","personality","fatigue"]],
	112:["blood-rot","Blood Rot",[5,10],["willpower","personality","health"]],
	113:["typhoid-fever","Typhoid Fever",[2,10],["intelligence","endurance","health"]],
	114:["dementia","Dementia",[2,10],["intelligence","willpower","personality"]],
	115:["chrondiasis","Chrondiasis",[5,10],["intelligence","magicka"]],
	116:["wizard-fever","Wizard Fever",[2,4],["intelligence","magicka"]],
}

# Independent English oracle from DFU 1.1.1 Internal_RSC.csv. First-line
# suffix, centered line count and SHA-256 of trimmed UTF-8 lines joined by LF.
const STATUS := {
	100:["Witches' Pox.",4,"755a9a3e1dacc0be6ff0c943b7b72ae9bea577b9773e1b63348bfe59cba77373"],
	101:["the Plague,",6,"6737092e43872dc6e8fab7bdf1c1e3ee5aae37694751dcdfbf2ce732fc4a3138"],
	102:["Yellow Fever.",4,"243dbdbf2accae4c579d2dbad237e550607a8e5789606e7748c397b8407ece9e"],
	103:["Stomach Rot.",4,"c33f9f2ae3ee2539e81a912a5832e9815facf9ab4a49df7d644f8b75d6b20705"],
	104:["Consumption.",4,"0914e775c8615d2ce5371a9dfcdc6d2497df16bf84a1b4f420f6f43d31ee9634"],
	105:["Brain Fever.",5,"3c9838f11eaff93927f0029d3e9a90e49e9937f1425e1549c38170a0ddbbfe81"],
	106:["Swamp Rot.",4,"06b3d4880b360d5d75cbd271577b546c623bf2df1067b2152fdc78ea8d5cd964"],
	107:["Caliron's Curse.",5,"753977a12fd011413a641e5fd7ae35d36b73ceb4a77eab0cc0a243dfbe751702"],
	108:["Cholera,",4,"56f3ebd8d9da97c32bfc5ffbc8d2f96bc1e1604f9f625ef1d74abda03f73a9ec"],
	109:["Leprosy",3,"d24574d5c027105610fe17eb75bb9dc97f9cd029f708e070392f2d02a296034c"],
	110:["Wound Rot,",4,"9180f9a430539a3818ea88d0aae14efc9b1daa76c9d1513e9c314fc3f9cd451d"],
	111:["Red Death,",6,"4ac0af529386d38657a535dd5a40103392ab4970a78a0ea65e577998c86ce5ab"],
	112:["Blood Rot,",7,"5463f56f45109e9c6184cecb78f8b4cd5d6e870720a182bca1ac304d3abd22c3"],
	113:["Typhoid Fever,",5,"c1b20e9805bff15c27e8465212c6dfa70cb8ab7a1e0cb2a06a902ce01e09ed87"],
	114:["Dementia,",6,"5ec62022a805ca6e200d4b39b7167ae557363de7c725f7b5ee40ce62272b6567"],
	115:["Chrondiasis,",5,"23f41d16d25c4da1c844582fd155807ca4d10c35890d4492688db9b6f6159c91"],
	116:["Wizard Fever,",9,"bf2d076fe6ce65c5e8948e78698e7fe877c9f246ad4251b31634d438f83e5019"],
}

static func verify(t: RefCounted) -> void:
	var before: int = t.core.randomness.snapshot().sources["magic-conditions"].logical_count
	for record in range(100,117):
		var row: Array = DISEASES[record]
		var id: String = "disease-"+row[0]
		var read: Dictionary = t.core.conditions.profile(id)
		t.check(id+" profile available",true,read.ok)
		if not read.ok: continue
		var p: Dictionary = read.value
		t.check(id+" first symptomatic day identifies disease",["disease",row[1],"hidden",true,record],
			[p.family,p.label,p.knowledge.initial,p.knowledge.identify_on_tick,p.knowledge.get("status_record")])
		t.check(id+" next day then daily",["calendar","next-boundary",86400000,[0,0],1,"advance"],
			[p.clock,p.alignment,p.unit_ms,p.onset,p.cadence,p.simulated])
		var finite := record in [107,112,116]
		t.check(id+" duration and recovery",[not finite,[3,18] if finite else [1,1],"clear","redundant"],
			[p.until_cured,p.ticks,p.completion,p.reexposure])
		t.check(id+" one shared daily damage range",row[2],p.tick_roll)
		# A constant [1,1] per target consumes no RNG. Compare in order so
		# a repeated target, omitted pool or fatigue multiplier cannot pass.
		var expected := []
		for target: String in row[3]:
			var pool := target in ["health","fatigue","magicka"]
			expected.append([target,"pool" if pool else "attribute","damage" if pool else "penalty",
				"internal-sixty-fourths" if target == "fatigue" else "points",[1,1],1])
		var actual := []
		for payload: Dictionary in p.payloads:
			actual.append([payload.target,payload.kind,payload.action,payload.unit,payload.roll,payload.scale])
		t.check(id+" ordered unit damage coefficients",expected,actual)

		var status: Dictionary = t.core.actors.definitions.point_query("magic.conditions",{"status_record":record})
		t.check(id+" TEXT.RSC "+str(record)+" available",true,status.ok)
		if not status.ok: continue
		var text: String = status.text
		var oracle: Array = STATUS[record]
		t.check(id+" classic caption, lines and complete paragraph",["You have contracted "+oracle[0],oracle[1],oracle[2]],
			[text.get_slice("\n",0),text.count("\n")+1,text.sha256_text()])
	t.check("Disease profile and Status reads never roll damage",before,t.core.randomness.snapshot().sources["magic-conditions"].logical_count)
