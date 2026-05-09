extends Resource
class_name MartialArtData

## 武功数据模型
## 定义武功的各种属性和效果

## 武功类型
enum MartialType {
	SWORD,      ## 剑法
	BLADE,      ## 刀法
	FIST,       ## 拳法
	PALM,       ## 掌法
	FINGER,     ## 指法
	INNER,      ## 内功
	LIGHT,      ## 轻功
	SPECIAL,    ## 特殊武功
}

## 武功品质
enum Quality {
	COMMON = 1,     ## 普通
	UNCOMMON = 2,   ## 稀有
	RARE = 3,       ## 珍贵
	EPIC = 4,       ## 传说
	LEGENDARY = 5,  ## 神话
}

## 武功属性
enum Element {
	NONE = 0,       ## 无属性
	FIRE = 1,       ## 火
	ICE = 2,        ## 冰
	THUNDER = 3,    ## 雷
	WIND = 4,       ## 风
	EARTH = 5,      ## 土
	YIN = 6,        ## 阴
	YANG = 7,       ## 阳
}

@export var martial_id: String = ""
@export var martial_name: String = ""
@export var description: String = ""
@export var martial_type: MartialType = MartialType.FIST
@export var quality: Quality = Quality.COMMON
@export var element: Element = Element.NONE

@export var icon: Texture2D

## 学习条件
@export var required_level: int = 1
@export var required_stats: Dictionary = {}  ## {"strength": 15, "agility": 10}
@export var required_martial: String = ""    ## 前置武功

## 基础伤害
@export var base_damage: float = 10.0
@export var damage_growth: float = 2.0       ## 每级伤害成长

## 内力消耗
@export var inner_power_cost: float = 10.0
@export var inner_power_growth: float = 1.5  ## 每级消耗成长

## 命中率与暴击
@export var hit_rate: float = 0.9
@export var crit_rate: float = 0.05
@export var crit_multiplier: float = 1.5

## 特殊效果
@export var effects: Array[String] = []      ## ["stun", "bleed", "poison"]
@export var effect_chance: float = 0.0
@export var effect_duration: int = 1

## 范围效果
@export var is_aoe: bool = false
@export var aoe_range: int = 1

## 冷却回合
@export var cooldown: int = 0

## 学习武功的属性加成
@export var stat_bonuses: Dictionary = {}    ## {"strength": 2, "agility": 1}


## 计算指定等级的伤害
func get_damage_at_level(level: int) -> float:
	return base_damage + damage_growth * (level - 1)


## 计算指定等级的内力消耗
func get_inner_power_cost_at_level(level: int) -> float:
	return inner_power_cost + inner_power_growth * (level - 1)


## 检查玩家是否满足学习条件
func can_learn(player: PlayerData) -> Dictionary:
	var result = {"can_learn": true, "reasons": []}

	if player.level < required_level:
		result.can_learn = false
		result.reasons.append("等级不足，需要%d级" % required_level)

	for stat_name in required_stats:
		var required_value: float = required_stats[stat_name]
		var current_value: float = _get_player_stat(player, stat_name)
		if current_value < required_value:
			result.can_learn = false
			result.reasons.append("%s不足，需要%.1f" % [stat_name, required_value])

	if not required_martial.is_empty():
		if required_martial not in player.martial_arts:
			result.can_learn = false
			result.reasons.append("需要先学习%s" % required_martial)

	return result


## 安全获取玩家属性
func _get_player_stat(player: PlayerData, stat_name: String) -> float:
	match stat_name:
		"strength": return player.strength
		"agility": return player.agility
		"endurance": return player.endurance
		"intelligence": return player.intelligence
		"spirit": return player.spirit
		"charm": return player.charm
		_: return 0.0


## 安全设置玩家属性
func _set_player_stat(player: PlayerData, stat_name: String, value: float) -> void:
	match stat_name:
		"strength": player.strength = value
		"agility": player.agility = value
		"endurance": player.endurance = value
		"intelligence": player.intelligence = value
		"spirit": player.spirit = value
		"charm": player.charm = value


## 应用学习加成到玩家
func apply_learning_bonus(player: PlayerData) -> void:
	for stat_name in stat_bonuses:
		var bonus: float = stat_bonuses[stat_name]
		var current: float = _get_player_stat(player, stat_name)
		_set_player_stat(player, stat_name, current + bonus)
	player._recalculate_combat_stats()
