class_name Ranks
extends RefCounted
## Original esports-style rank tiers by final score.

const TIERS := [
	[0, "BRONZE", Color("d08a52")],
	[5000, "SILVER", Color("c8d4ec")],
	[15000, "GOLD", Color("ffd24a")],
	[30000, "PLATINUM", Color("8ff4ff")],
	[60000, "SKY LEGEND", Color("ff6ad0")],
]


## { "index", "name", "color", "min", "next" (score for the next tier, -1 at the top) }
static func for_score(score: int) -> Dictionary:
	var idx := 0
	for i in TIERS.size():
		if score >= TIERS[i][0]:
			idx = i
	return {
		"index": idx, "name": TIERS[idx][1], "color": TIERS[idx][2], "min": TIERS[idx][0],
		"next": TIERS[idx + 1][0] if idx + 1 < TIERS.size() else -1,
	}
