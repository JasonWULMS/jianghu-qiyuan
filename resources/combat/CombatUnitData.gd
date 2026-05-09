extends Resource
class_name CombatUnitData

## 战斗单位数据
## 用于战斗系统中玩家和敌人的基础数据

## 单位类型
enum UnitType {
	PLAYER,
	ENEMY,
	ALLY,
}

## 单位状态
enum UnitState {
	IDLE,
	ACTING,
	HURT,
	DYING,
	DEAD,
}

@export var unit_id: String = ""
@export var unit_name: String = "无名"
@export var unit_type: UnitType = UnitType.ENEMY

## 基础属性
@export var level: int = 1
@export var max_health: float = 100.0
@export var health: float = 100.0
@export var max_inner_power: float = 50.0
@export var inner_power: float = 50.0

## 战斗属性
@export var attack: float = 10.0
@export var defense: float = 5.0
@export var speed: float = 10.0
@export var dodge_rate: float = 0.05
@export var crit_rate: float = 0.05
@export var crit_multiplier: float = 1.5

## 已学武功
@export var martial_arts: Array[String] = []
@export var martial_levels: Dictionary = {}  ## {"martial_id": level}

## 状态效果
var active_effects: Array[Dictionary] = []   ## 当前生效的状态效果
var cooldowns: Dictionary = {}               ## 技能冷却

## 战斗状态
var current_state: UnitState = UnitState.IDLE
var is_defending: bool = false
var position_index: int = 0                  ## 战斗位置


## 从PlayerData创建战斗单位
static func from_player_data(player: PlayerData) -> CombatUnitData:
	var unit := CombatUnitData.new()
	unit.unit_id = "player"
	unit.unit_name = player.player_name
	unit.unit_type = UnitType.PLAYER
	unit.level = player.level
	unit.max_health = player.max_health
	unit.health = player.health
	unit.max_inner_power = player.max_inner_power
	unit.inner_power = player.inner_power
	unit.attack = player.attack
	unit.defense = player.defense
	unit.speed = player.speed
	unit.martial_arts = player.martial_arts.duplicate()
	return unit


## 应用伤害
func take_damage(amount: float) -> Dictionary:
	var actual_damage: float = max(1.0, amount - defense * 0.5)
	var is_crit: bool = randf() < 0.1
	if is_crit:
		actual_damage *= 1.5

	health = max(0.0, health - actual_damage)

	if health <= 0:
		current_state = UnitState.DEAD

	return {
		"damage": actual_damage,
		"is_crit": is_crit,
		"is_dead": health <= 0,
	}


## 恢复生命
func heal(amount: float) -> float:
	var old_health := health
	health = min(max_health, health + amount)
	return health - old_health


## 消耗内力
func use_inner_power(amount: float) -> bool:
	if inner_power >= amount:
		inner_power -= amount
		return true
	return false


## 恢复内力
func restore_inner_power(amount: float) -> float:
	var old_ip := inner_power
	inner_power = min(max_inner_power, inner_power + amount)
	return inner_power - old_ip


## 是否存活
func is_alive() -> bool:
	return health > 0 and current_state != UnitState.DEAD


## 开始新回合
func start_turn() -> void:
	is_defending = false
	# 减少冷却
	for skill_id in cooldowns.keys():
		cooldowns[skill_id] -= 1
		if cooldowns[skill_id] <= 0:
			cooldowns.erase(skill_id)
	# 处理状态效果
	_process_effects()


## 处理状态效果
func _process_effects() -> void:
	var effects_to_remove: Array[int] = []

	for i in range(active_effects.size()):
		var effect = active_effects[i]
		var effect_type: String = effect.get("type", "")
		var value: float = effect.get("value", 0.0)

		match effect_type:
			"poison":
				take_damage(value)
			"burn":
				take_damage(value)
			"regen":
				heal(value)

		effect["duration"] -= 1
		if effect["duration"] <= 0:
			effects_to_remove.append(i)

	# 移除过期效果
	for i in effects_to_remove:
		active_effects.remove_at(i)


## 添加状态效果
func add_effect(effect_type: String, value: float, duration: int) -> void:
	active_effects.append({
		"type": effect_type,
		"value": value,
		"duration": duration,
	})


## 设置技能冷却
func set_cooldown(skill_id: String, turns: int) -> void:
	cooldowns[skill_id] = turns


## 检查技能是否在冷却
func is_on_cooldown(skill_id: String) -> bool:
	return cooldowns.has(skill_id) and cooldowns[skill_id] > 0


## 获取技能冷却剩余回合
func get_cooldown(skill_id: String) -> int:
	return cooldowns.get(skill_id, 0)
