extends RefCounted
## Cosmetic scheduling only. One current timer and target/attack cursors per
## visual instance; no gameplay RNG, past-attempt set or native state.
const Data = preload("res://scripts/data/enemy_visuals.gd")
static func chance(value: Dictionary, rng: RandomNumberGenerator) -> bool:
	if value.numerator == 0: return false
	if value.numerator == value.denominator: return true
	return rng.randi_range(0,int(value.denominator)-1) < int(value.numerator)
static func delay(policy: Dictionary, rng: RandomNumberGenerator) -> int:
	if not policy.has("attract"): return int(policy.move_ns)
	return rng.randi_range(int(policy.attract.delay_seconds[0]),int(policy.attract.delay_seconds[1]))*1000000000
static func initial(policy: Dictionary, rng: RandomNumberGenerator, target: String, attack: String) -> Dictionary:
	return {"target":target,"attack":attack,"remaining_ns":delay(policy,rng)}
## Only validated profiles reach binding. Even silent attract choices consume
## their normal draws and delay, so they still need the radius at expiry.
static func needs(policy: Dictionary) -> Dictionary:
	var radius := float(policy.attract.radius_metres) if policy.has("attract") else 0.0
	return {"radius_squared":radius*radius,"target":radius == 0.0 and not Data.silent_clip(policy.bark),
		"attack":not Data.silent_clip(policy.attack) and (not policy.has("attack_chance") or policy.attack_chance.numerator > 0)}

static func advance(policy: Dictionary, state: Dictionary, ns: int, near: bool, moving: bool, target: String, attack: String, rng: RandomNumberGenerator) -> Array:
	var cues := []
	var attack_edge: bool = not attack.is_empty() and attack != state.attack
	var target_edge: bool = not target.is_empty() and target != state.target
	state.target = target; state.attack = attack
	state.remaining_ns = maxi(0,int(state.remaining_ns)-ns)
	if policy.has("attract"):
		if near and state.remaining_ns == 0:
			var kind := "move" if chance(policy.attract.move_chance,rng) else "bark"
			if not Data.silent_clip(policy[kind]): cues.append(kind)
			state.remaining_ns = delay(policy,rng)
	else:
		# Existing authored profiles keep their explicit legacy schedule until
		# they opt into attract timing. No source-ID/species inference lives here.
		if target_edge and not Data.silent_clip(policy.bark): cues.append("bark")
		if moving and state.remaining_ns == 0:
			if not Data.silent_clip(policy.move): cues.append("move")
			state.remaining_ns = int(policy.move_ns)
	if attack_edge and not Data.silent_clip(policy.attack) and chance(policy.get("attack_chance",{"numerator":1,"denominator":1}),rng): cues.append("attack")
	return cues
