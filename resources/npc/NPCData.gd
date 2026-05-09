extends Resource
class_name NPCData

## NPC数据模型
## 定义非玩家角色的属性和行为

## NPC类型
enum NPCType {
	VILLAGER,   ## 普通村民
	MERCHANT,   ## 商人
	QUEST_GIVER,## 任务发布者
	TRAINER,    ## 武功导师
	GATEKEEPER, ## 守门人
	SPECIAL,    ## 特殊NPC
}

## 关系状态
enum RelationStatus {
	STRANGER,   ## 陌生人
	ACQUAINTANCE, ## 熟人
	FRIEND,     ## 朋友
	CLOSE_FRIEND, ## 好友
	LOVER,      ## 恋人
	SPOUSE,     ## 配偶
	ENEMY,      ## 敌人
}

@export var npc_id: String = ""
@export var npc_name: String = "无名"
@export var npc_type: NPCType = NPCType.VILLAGER

@export var portrait: Texture2D

## 基本信息
@export var title: String = ""
@export var age: int = 30
@export var gender: int = 0  ## 0=男 1=女
@export var personality: String = ""

## 所在地点
@export var location_id: String = ""

## 对话ID
@export var default_dialog: String = ""
@export var special_dialogs: Dictionary = {}  ## {"quest_complete": "dialog_id"}

## 关系系统
@export var base_relation: int = 0  ## 基础好感度
@export var max_relation: int = 100
@export var relation_status: RelationStatus = RelationStatus.STRANGER

## 商店（如果是商人）
@export var shop_items: Array[String] = []
@export var shop_buy_multiplier: float = 1.0
@export var shop_sell_multiplier: float = 0.5

## 可教授武功（如果是导师）
@export var teachable_martial_arts: Array[String] = []

## 可给的任务
@export var available_quests: Array[String] = []

## 可结婚
@export var can_marry: bool = false
@export var marriage_requirements: Dictionary = {}  ## {"relation": 80, "gold": 1000}

## 当前好感度（运行时）
var current_relation: int = 0


## 初始化
func initialize() -> void:
	current_relation = base_relation


## 修改好感度
func modify_relation(amount: int) -> void:
	current_relation = clamp(current_relation + amount, -100, max_relation)
	_update_relation_status()


## 更新关系状态
func _update_relation_status() -> void:
	if current_relation >= 80:
		relation_status = RelationStatus.CLOSE_FRIEND
	elif current_relation >= 60:
		relation_status = RelationStatus.FRIEND
	elif current_relation >= 30:
		relation_status = RelationStatus.ACQUAINTANCE
	elif current_relation <= -50:
		relation_status = RelationStatus.ENEMY
	else:
		relation_status = RelationStatus.STRANGER


## 获取关系状态名称
func get_relation_status_name() -> String:
	match relation_status:
		RelationStatus.STRANGER: return "陌生人"
		RelationStatus.ACQUAINTANCE: return "熟人"
		RelationStatus.FRIEND: return "朋友"
		RelationStatus.CLOSE_FRIEND: return "好友"
		RelationStatus.LOVER: return "恋人"
		RelationStatus.SPOUSE: return "配偶"
		RelationStatus.ENEMY: return "敌人"
		_: return "未知"


## 检查是否可以结婚
func can_marry_player(player: PlayerData) -> Dictionary:
	var result = {"can_marry": false, "reasons": []}

	if not can_marry:
		result.reasons.append("此人不可结婚")
		return result

	if relation_status == RelationStatus.SPOUSE:
		result.reasons.append("你们已经是夫妻了")
		return result

	for req in marriage_requirements:
		match req:
			"relation":
				if current_relation < marriage_requirements[req]:
					result.reasons.append("好感度不足")
			"gold":
				if player.gold < marriage_requirements[req]:
					result.reasons.append("金钱不足")
			"level":
				if player.level < marriage_requirements[req]:
					result.reasons.append("等级不足")

	if result.reasons.is_empty():
		result.can_marry = true

	return result


## 结婚
func marry_player() -> void:
	relation_status = RelationStatus.SPOUSE
	current_relation = max_relation


## 序列化
func to_dict() -> Dictionary:
	return {
		"npc_id": npc_id,
		"current_relation": current_relation,
		"relation_status": relation_status,
	}


## 反序列化
func from_dict(data: Dictionary) -> void:
	current_relation = data.get("current_relation", base_relation)
	relation_status = data.get("relation_status", RelationStatus.STRANGER)
