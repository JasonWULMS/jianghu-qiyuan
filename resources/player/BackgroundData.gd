extends Resource
class_name BackgroundData

## 角色出身数据模型
## 定义角色的背景故事和初始加成

@export var background_id: String = ""
@export var background_name: String = ""
@export var description: String = ""

@export var base_stat_modifiers: Dictionary = {}

@export var starting_gold: int = 100
@export var starting_reputation: int = 0
@export var starting_virtue: int = 50

@export var starting_martial_arts: Array[String] = []

@export var special_bonuses: Array[String] = []

func apply_to_player(player: PlayerData) -> void:
	for stat_name in base_stat_modifiers:
		var modifier: float = base_stat_modifiers[stat_name]
		if player.get(stat_name) != null:
			var current_value: float = player.get(stat_name)
			player.set(stat_name, current_value + modifier)
	
	player.gold = starting_gold
	player.reputation = starting_reputation
	player.virtue = starting_virtue
	player.martial_arts = starting_martial_arts.duplicate()
	
	player._recalculate_combat_stats()
	player.health = player.max_health
	player.inner_power = player.max_inner_power
