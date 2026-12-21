extends RefCounted

const MIN_BUFF_CARDS := 1


const UPGRADE_COST := [1, 2, 3, 4]
const UPGRADE_CARD_CHANCE := 0.5


static var cost_override: Array = []


static func upgrade_cost(level: int) -> int:
	var c: Array = cost_override if not cost_override.is_empty() else UPGRADE_COST
	return int(c[clampi(level, 1, c.size()) - 1])
