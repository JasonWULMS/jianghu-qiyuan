extends Resource
class_name TraitData

## 角色特性数据模型
## 定义角色的特殊天赋或缺陷

@export var trait_id: String = ""
@export var trait_name: String = ""
@export var description: String = ""
@export var icon: Texture2D

@export var is_positive: bool = true

@export var stat_modifiers: Dictionary = {}

@export var special_effects: Array[String] = []

@export var rarity: int = 0

func get_stat_modifier(stat_name: String) -> float:
	return stat_modifiers.get(stat_name, 0.0)

func apply_to_player(player: PlayerData) -> void:
	for stat_name in stat_modifiers:
		var modifier: float = stat_modifiers[stat_name]
		if player.get(stat_name) != null:
			var current_value: float = player.get(stat_name)
			player.set(stat_name, current_value + modifier)
	player._recalculate_combat_stats()
