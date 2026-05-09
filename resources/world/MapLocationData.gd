extends Resource
class_name MapLocationData

## 地图位置数据
## 定义游戏世界中的一个地点

## 地点类型
enum LocationType {
	VILLAGE,    ## 村庄
	TOWN,       ## 城镇
	SECT,       ## 门派
	DUNGEON,    ## 副本/秘境
	WILDERNESS, ## 荒野
	SPECIAL,    ## 特殊地点
}

@export var location_id: String = ""
@export var location_name: String = ""
@export var description: String = ""
@export var location_type: LocationType = LocationType.VILLAGE

@export var icon: Texture2D
@export var background: Texture2D

## 地图位置
@export var map_position: Vector2 = Vector2.ZERO

## 相邻地点
@export var connected_locations: Array[String] = []

## 解锁条件
@export var required_level: int = 1
@export var required_quest: String = ""
@export var required_item: String = ""

## 地点内的NPC
@export var npcs: Array[String] = []

## 可触发的事件
@export var random_events: Array[String] = []
@export var event_chance: float = 0.1

## 可遇到的敌人
@export var enemies: Array[Dictionary] = []
@export var encounter_chance: float = 0.2

## 商店
@export var has_shop: bool = false
@export var shop_items: Array[String] = []

## 是否可以休息
@export var can_rest: bool = false
@export var rest_cost: int = 0

## 是否可以修炼
@export var can_train: bool = false
@export var training_bonus: float = 1.0


## 检查是否可以进入
func can_enter(player: PlayerData) -> Dictionary:
	var result = {"can_enter": true, "reasons": []}

	if player.level < required_level:
		result.can_enter = false
		result.reasons.append("等级不足，需要%d级" % required_level)

	if not required_quest.is_empty():
		# TODO: 检查任务完成状态
		pass

	if not required_item.is_empty():
		# TODO: 检查物品
		pass

	return result


## 获取随机敌人遭遇
func get_random_encounter() -> Dictionary:
	if enemies.is_empty() or randf() > encounter_chance:
		return {}

	return enemies.pick_random()
