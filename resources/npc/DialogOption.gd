extends Resource
class_name DialogOption

## 对话选项

@export var option_text: String = ""
@export var next_dialog_id: String = ""
@export var conditions: Dictionary = {}  ## {"gold": 100, "level": 5}
@export var effects: Dictionary = {}     ## {"gold": -100, "relation_npc1": 10}
@export var action: String = ""          ## "shop", "quest", "train", "marry", "battle"
@export var action_data: Dictionary = {}

func meets_conditions(player: PlayerData) -> bool:
	for cond_name in conditions:
		var required_value = conditions[cond_name]
		match cond_name:
			"gold":
				if player.gold < required_value:
					return false
			"level":
				if player.level < required_value:
					return false
			"reputation":
				if player.reputation < required_value:
					return false
			"virtue":
				if player.virtue < required_value:
					return false
			_:
				if _is_player_stat(cond_name):
					if _get_player_stat(player, cond_name) < required_value:
						return false
	return true

func _is_player_stat(stat_name: String) -> bool:
	var stats: Array[String] = ["strength", "agility", "endurance", "intelligence", "spirit", "charm"]
	return stat_name in stats

func _get_player_stat(player: PlayerData, stat_name: String) -> float:
	match stat_name:
		"strength": return player.strength
		"agility": return player.agility
		"endurance": return player.endurance
		"intelligence": return player.intelligence
		"spirit": return player.spirit
		"charm": return player.charm
		_: return 0.0

func apply_effects(player: PlayerData) -> void:
	for effect_name in effects:
		var value = effects[effect_name]
		match effect_name:
			"gold":
				player.gold += value
			"experience":
				player.add_experience(value)
			"reputation":
				player.reputation += value
			"virtue":
				player.virtue += value
			_:
				if effect_name.begins_with("relation_"):
					var npc_id: String = effect_name.replace("relation_", "")
					# TODO: 调用NPC管理器修改好感度
				elif _is_player_stat(effect_name):
					player.modify_stat(effect_name, value)
