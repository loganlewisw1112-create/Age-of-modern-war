# SAFE-01: why `units_hash` sits beside `content_hash`

What `sim/replay12.gd` shows (lines 27, 62-107), and nothing more.

- `content_hash()` is the sha256 of `Content.rules()` as JSON. It does not read the unit table.
- `units_hash()` (new in G13) is the sha256 of the G12 unit table plus the G13 part (`units_hash_part`), each definition's
  `name` left out. It is written to the replay header next to `content_hash`.
- `check()` compares `content_hash` always. It compares `units_hash` only `if rec.header.has("units_hash")`.

Reason for a separate key: `content_hash` is a function of `Content.rules()` alone. Putting the units into it would change
the value `content_hash()` returns for every match, so every replay recorded before G13 would carry a `content_hash` that no
longer equals it and `check()` would refuse them as "different game data". A separate key leaves `content_hash` as it was;
a replay without `units_hash` still checks (`test_save13::test_a_new_replay_carries_units_hash_and_reruns` removes the key
and asserts `check` returns ""), and a replay with a wrong one is refused with "different unit data".

Not shown by the code: whether any G12-era replay file exists outside the tests. This note makes no claim about that.
