# Outdoor player drops

The [collection defaults](collections.json) define
`item.collections:policies#outdoor-drop`. The stock rule uses **24 game
hours** (86,400,000 game milliseconds) after the last successful deposit.
The clearing across the Explore Privateer's Hold arch is the delivered scope.
The [dungeon retention switch](../scenarios/DUNGEON_CROSSINGS.md#change-the-landing-and-abandoned-drops)
is independent.

## Try a short lifetime in a disposable profile

Use a fresh game and separate storage. Place these files under the active
mod root. Enable **Outdoor trial** before starting the session.

`Mods/ExpiryTrial/mod.json`

```json
{
  "manifest_version": 1,
  "id": "expiry.trial",
  "name": "Outdoor trial",
  "version": "1.0.0",
  "capabilities": ["data.item-collections-v1"],
  "content": ["drop.json"]
}
```

`Mods/ExpiryTrial/drop.json`

```json
{
  "domain": "item.collections",
  "path": "policies",
  "operation": "patch",
  "entries": [
    {"id": "outdoor-drop", "value": {"lifetime_ms": 3600000, "protection": "stacked"}}
  ]
}
```

For a 30-game-minute trial, add `Overrides/later.json` before starting
a **new** session. The loose patch wins for the duration and keeps the
package's protection rule. Remove the disposable inputs after testing.

```json
{
  "domain": "item.collections",
  "path": "policies",
  "operation": "patch",
  "entries": [
    {"id": "outdoor-drop", "value": {"lifetime_ms": 1800000}}
  ]
}
```

## Contract

- `lifetime_ms` accepts whole game milliseconds from 1 through
  9,007,199,254,740,991. ITEM also rejects a deposit if adding this value
  would reach or exceed TIME's reserved no-deadline value (2⁶³−1).
- `protection` accepts `none` (stock, no extra protection) or `stacked`.
  The latter protects each entry with more than one unit. Take six coins
  from an overdue seven-coin stack and the remaining coin expires at
  once. A single oil bottle in that same pile expires at the normal
  deadline. A valid addition to a surviving pile renews every entry.
- The policy has fixed kind `outdoor-drop`, owner `item` and schema
  `item-collections-v1`. A whole resource replacement must retain the policy,
  its provenance and the other required collection records. Prefer a patch.
  Neither option overrides quest, binding, use, custody, delivery or
  intrinsic object rules. No script hook can turn observation into a deposit.
- The resolved values and contributors participate in ITEM save compatibility.
  Keep the same package, order and loose inputs for a saved game. Missing or
  changed required policy, omitted original timestamps and incompatible
  ownership require recovery. No migration or active transaction capture.
- A pile's age advances indoors too. Only committed game time counts.
  Closing Inventory, picking up part of a stack, changing visits, pausing
  and loading do not extend storage. Use **B → Remove** for a new pile and
  add to its open remote pane to renew it. Grab the existing pile to
  retrieve its actual contents.

The duration and renewal rules come from the [December 21 decision](../../../design_docs/design/systems/WORLD/WORLD-007.md).
The optional stack protection is a project data extension. The default uses
the existing replaceable dropped-loot art, Inventory and coin sound.
