extends Node

## 轮回系统管理器
## 管理角色死亡后的轮回转世机制

signal reincarnation_available()
signal reincarnation_started(inheritance: Dictionary)
signal reincarnation_completed(new_player: PlayerData)

var _inheritance: ReincarnationInheritance = null
var _is_reincarnating: bool = false

const STAT_BONUS_PER_REINCARNATION: float = 0.5
const EXP_BONUS_PER_REINCARNATION: float = 0.1
const MAX_MARTIAL_MEMORY: int = 3


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_inheritance = ReincarnationInheritance.new()


func can_reincarnate() -> bool:
	var player: PlayerData = GameManager.get_player_data()
	if player == null:
		return false
	return true


func prepare_reincarnation() -> Dictionary:
	var player: PlayerData = GameManager.get_player_data()
	if player == null:
		return {}

	var result = {
		"exp_bonus": _calculate_exp_bonus(),
		"stat_bonuses": _calculate_stat_inheritance(player),
		"remembered_skills": _select_remembered_martial_arts(player),
		"gold_inheritance": int(player.gold * _inheritance.gold_inheritance_rate),
		"reincarnation_count": _inheritance.reincarnation_count + 1,
	}

	return result


func perform_reincarnation(new_name: String, new_gender: int, new_background: String) -> PlayerData:
	var player: PlayerData = GameManager.get_player_data()
	var inheritance_data: Dictionary = prepare_reincarnation()

	reincarnation_started.emit(inheritance_data)

	_inheritance.reincarnation_count += 1
	_inheritance.exp_bonus = inheritance_data.exp_bonus
	_inheritance.stat_bonuses = inheritance_data.stat_bonuses
	_inheritance.remembered_martial_arts = inheritance_data.remembered_skills

	var new_player: PlayerData = PlayerData.new()
	new_player.player_name = new_name
	new_player.gender = new_gender
	new_player.age = 18

	_apply_base_stats(new_player)
	_apply_reincarnation_bonuses(new_player, inheritance_data)
	_apply_background(new_player, new_background)

	for martial_id in _inheritance.remembered_martial_arts:
		new_player.martial_arts.append(martial_id)
		new_player.martial_levels[martial_id] = 1

	new_player.gold = inheritance_data.gold_inheritance
	new_player.level = 1
	new_player.experience = 0
	new_player.exp_to_next_level = 100
	new_player.health = new_player.max_health
	new_player.inner_power = new_player.max_inner_power

	GameManager.set_player_data(new_player)
	WorldManager.set_current_location("starter_village")
	_preserve_npc_memories()

	reincarnation_completed.emit(new_player)

	return new_player


func _calculate_exp_bonus() -> float:
	return _inheritance.reincarnation_count * EXP_BONUS_PER_REINCARNATION


func _calculate_stat_inheritance(player: PlayerData) -> Dictionary:
	var bonuses: Dictionary = {}
	var stats: Array[String] = ["strength", "agility", "endurance", "intelligence", "spirit", "charm"]

	for stat in stats:
		var base_value: float = _get_player_stat(player, stat)
		var bonus: float = max(0, (base_value - 10.0) * randf_range(0.2, 0.3))
		bonuses[stat] = snapped(bonus, 0.5)

	return bonuses


func _select_remembered_martial_arts(player: PlayerData) -> Array[String]:
	var remembered: Array[String] = []

	if player.martial_arts.is_empty():
		return remembered

	var martial_with_levels: Array[Dictionary] = []
	for m_id in player.martial_arts:
		var level: int = player.martial_levels.get(m_id, 1)
		martial_with_levels.append({"id": m_id, "level": level})

	martial_with_levels.sort_custom(func(a, b): return a.level > b.level)

	var count: int = min(MAX_MARTIAL_MEMORY, martial_with_levels.size())
	for i in range(count):
		remembered.append(martial_with_levels[i].id)

	return remembered


func _apply_base_stats(player: PlayerData) -> void:
	player.strength = 10.0
	player.agility = 10.0
	player.endurance = 10.0
	player.intelligence = 10.0
	player.spirit = 10.0
	player.charm = 10.0


func _apply_reincarnation_bonuses(player: PlayerData, inheritance: Dictionary) -> void:
	var stat_bonuses: Dictionary = inheritance.get("stat_bonuses", {})
	for stat in stat_bonuses:
		var bonus: float = stat_bonuses[stat]
		var current: float = _get_player_stat(player, stat)
		_set_player_stat(player, stat, current + bonus)

	var reincarnation_bonus: float = _inheritance.reincarnation_count * STAT_BONUS_PER_REINCARNATION
	player.strength += reincarnation_bonus
	player.agility += reincarnation_bonus
	player.endurance += reincarnation_bonus
	player.intelligence += reincarnation_bonus
	player.spirit += reincarnation_bonus
	player.charm += reincarnation_bonus

	player._recalculate_combat_stats()


func _get_player_stat(player: PlayerData, stat_name: String) -> float:
	match stat_name:
		"strength": return player.strength
		"agility": return player.agility
		"endurance": return player.endurance
		"intelligence": return player.intelligence
		"spirit": return player.spirit
		"charm": return player.charm
		_: return 10.0


func _set_player_stat(player: PlayerData, stat_name: String, value: float) -> void:
	match stat_name:
		"strength": player.strength = value
		"agility": player.agility = value
		"endurance": player.endurance = value
		"intelligence": player.intelligence = value
		"spirit": player.spirit = value
		"charm": player.charm = value


func _apply_background(player: PlayerData, background_id: String) -> void:
	match background_id:
		"commoner":
			player.gold = 50
		"noble":
			player.intelligence += 2.0
			player.spirit += 1.0
			player.gold = 200
		"orphan":
			player.agility += 2.0
			player.charm -= 1.0
			player.gold = 20
		"reincarnated":
			player.intelligence += 3.0
			player.spirit += 2.0
			player.gold = 100


func _preserve_npc_memories() -> void:
	pass


func get_reincarnation_count() -> int:
	return _inheritance.reincarnation_count


func get_exp_bonus() -> float:
	return _inheritance.exp_bonus


func add_achievement(achievement_id: String) -> void:
	if achievement_id not in _inheritance.past_achievements:
		_inheritance.past_achievements.append(achievement_id)


func get_past_achievements() -> Array[String]:
	return _inheritance.past_achievements


func to_dict() -> Dictionary:
	return {
		"reincarnation_count": _inheritance.reincarnation_count,
		"exp_bonus": _inheritance.exp_bonus,
		"stat_bonuses": _inheritance.stat_bonuses,
		"remembered_martial_arts": _inheritance.remembered_martial_arts,
		"gold_inheritance_rate": _inheritance.gold_inheritance_rate,
		"past_achievements": _inheritance.past_achievements,
	}


func from_dict(data: Dictionary) -> void:
	_inheritance = ReincarnationInheritance.new()
	_inheritance.reincarnation_count = data.get("reincarnation_count", 0)
	_inheritance.exp_bonus = data.get("exp_bonus", 0.0)
	_inheritance.stat_bonuses = data.get("stat_bonuses", {})
	_inheritance.remembered_martial_arts = data.get("remembered_martial_arts", [])
	_inheritance.gold_inheritance_rate = data.get("gold_inheritance_rate", 0.1)
	_inheritance.past_achievements = data.get("past_achievements", [])
