extends Resource
class_name PlayerData

## 玩家角色数据模型
## 武侠养成类游戏的核心数据载体

## ============ 基础信息 ============
@export var player_name: String = "无名侠客"
@export var gender: int = 0           ## 0=男 1=女
@export var age: int = 18
@export var title: String = ""        ## 称号

## ============ 六维属性 ============
@export var strength: float = 10.0    ## 力量 - 影响攻击力
@export var agility: float = 10.0     ## 敏捷 - 影响闪避、速度
@export var endurance: float = 10.0   ## 耐力 - 影响生命值
@export var intelligence: float = 10.0 ## 悟性 - 影响武功修炼速度
@export var spirit: float = 10.0      ## 根骨 - 影响内力上限
@export var charm: float = 10.0       ## 魅力 - 影响江湖关系

## ============ 战斗属性 ============
@export var health: float = 100.0     ## 当前生命值
@export var max_health: float = 100.0 ## 最大生命值
@export var inner_power: float = 50.0 ## 当前内力
@export var max_inner_power: float = 50.0 ## 最大内力
@export var attack: float = 15.0      ## 攻击力
@export var defense: float = 10.0     ## 防御力
@export var speed: float = 10.0       ## 速度

## ============ 等级系统 ============
@export var level: int = 1            ## 当前等级
@export var experience: int = 0       ## 当前经验
@export var exp_to_next_level: int = 100 ## 升级所需经验

## ============ 武功系统 ============
@export var martial_arts: Array[String] = []     ## 已学武功名称列表
@export var current_style: String = ""           ## 当前装备武功

## ============ 资源 ============
@export var gold: int = 100           ## 金钱
@export var reputation: int = 0       ## 声望
@export var virtue: int = 50          ## 侠义值（善恶）

## ============ 门派 ============
@export var sect_name: String = ""    ## 所属门派
@export var sect_rank: int = 0        ## 门派地位


func initialize_default() -> void:
	player_name = "无名侠客"
	gender = 0
	age = 18
	strength = 10.0
	agility = 10.0
	endurance = 10.0
	intelligence = 10.0
	spirit = 10.0
	charm = 10.0
	_recalculate_combat_stats()
	health = max_health
	inner_power = max_inner_power
	level = 1
	experience = 0
	exp_to_next_level = 100
	martial_arts = []
	current_style = ""
	gold = 100
	reputation = 0
	virtue = 50
	sect_name = ""
	sect_rank = 0


## 重新计算战斗属性
func _recalculate_combat_stats() -> void:
	max_health = 80.0 + endurance * 5.0
	max_inner_power = 30.0 + spirit * 4.0
	attack = 8.0 + strength * 1.5
	defense = 5.0 + endurance * 1.0
	speed = 8.0 + agility * 1.2


## 添加经验
func add_experience(amount: int) -> void:
	var old_level := level
	experience += amount
	
	while experience >= exp_to_next_level:
		experience -= exp_to_next_level
		level += 1
		exp_to_next_level = _calculate_exp_requirement(level)
		_on_level_up()
	
	if level != old_level:
		EventBus.player_level_up.emit(level)


## 计算升级所需经验
func _calculate_exp_requirement(lv: int) -> int:
	return int(100 * pow(1.5, lv - 1))


## 升级回调
func _on_level_up() -> void:
	var stat_gain := 1.0 + level * 0.1
	strength += stat_gain
	agility += stat_gain
	endurance += stat_gain
	intelligence += stat_gain
	spirit += stat_gain
	charm += stat_gain
	_recalculate_combat_stats()
	health = max_health
	inner_power = max_inner_power


## 修改属性并发出信号
func modify_stat(stat_name: String, delta: float) -> void:
	var old_value: float = get(stat_name)
	set(stat_name, old_value + delta)
	if stat_name.begins_with("strength") or stat_name.begins_with("agility") or \
	   stat_name.begins_with("endurance") or stat_name.begins_with("spirit"):
		_recalculate_combat_stats()
	var new_value: float = get(stat_name)
	EventBus.player_stat_changed.emit(stat_name, old_value, new_value)


## 序列化为字典
func to_dict() -> Dictionary:
	return {
		"player_name": player_name,
		"gender": gender,
		"age": age,
		"title": title,
		"strength": strength,
		"agility": agility,
		"endurance": endurance,
		"intelligence": intelligence,
		"spirit": spirit,
		"charm": charm,
		"health": health,
		"max_health": max_health,
		"inner_power": inner_power,
		"max_inner_power": max_inner_power,
		"attack": attack,
		"defense": defense,
		"speed": speed,
		"level": level,
		"experience": experience,
		"exp_to_next_level": exp_to_next_level,
		"martial_arts": martial_arts,
		"current_style": current_style,
		"gold": gold,
		"reputation": reputation,
		"virtue": virtue,
		"sect_name": sect_name,
		"sect_rank": sect_rank,
	}


## 从字典反序列化
func from_dict(data: Dictionary) -> void:
	for key in data:
		if key in self:
			set(key, data[key])
