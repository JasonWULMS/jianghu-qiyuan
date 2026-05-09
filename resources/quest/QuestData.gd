extends Resource
class_name QuestData

## 任务数据模型
## 定义游戏中的任务

## 任务类型
enum QuestType {
	MAIN,       ## 主线任务
	SIDE,       ## 支线任务
	DAILY,      ## 日常任务
	REPEATABLE, ## 可重复任务
}

## 任务状态
enum QuestStatus {
	LOCKED,     ## 未解锁
	AVAILABLE,  ## 可接取
	IN_PROGRESS,## 进行中
	COMPLETED,  ## 已完成
	FAILED,     ## 失败
}

@export var quest_id: String = ""
@export var quest_name: String = ""
@export var description: String = ""
@export var quest_type: QuestType = QuestType.SIDE

@export var giver_npc: String = ""
@export var completion_npc: String = ""

## 前置任务
@export var prerequisite_quests: Array[String] = []
@export var required_level: int = 1

## 任务目标
@export var objectives: Array[QuestObjective] = []

## 任务奖励
@export var reward_gold: int = 0
@export var reward_experience: int = 0
@export var reward_reputation: int = 0
@export var reward_items: Array[String] = []
@export var reward_martial_art: String = ""

## 任务对话
@export var accept_dialog: String = ""
@export var progress_dialog: String = ""
@export var complete_dialog: String = ""

## 时间限制（0表示无限制）
@export var time_limit: int = 0

## 当前状态
var status: QuestStatus = QuestStatus.LOCKED


## 检查是否可以接取
func can_accept(player: PlayerData, completed_quests: Array[String]) -> Dictionary:
	var result = {"can_accept": true, "reasons": []}

	if status == QuestStatus.IN_PROGRESS:
		result.can_accept = false
		result.reasons.append("任务已在进行中")
		return result

	if status == QuestStatus.COMPLETED and quest_type != QuestType.REPEATABLE:
		result.can_accept = false
		result.reasons.append("任务已完成")
		return result

	if player.level < required_level:
		result.can_accept = false
		result.reasons.append("等级不足，需要%d级" % required_level)

	for preq in prerequisite_quests:
		if preq not in completed_quests:
			result.can_accept = false
			result.reasons.append("需要先完成前置任务")

	return result


## 接取任务
func accept() -> void:
	status = QuestStatus.IN_PROGRESS
	for obj in objectives:
		obj.current_amount = 0


## 更新目标进度
func update_objective(objective_type: int, target_id: String, amount: int = 1) -> bool:
	var updated: bool = false
	for obj in objectives:
		if obj.objective_type == objective_type and obj.target_id == target_id:
			obj.current_amount = min(obj.current_amount + amount, obj.required_amount)
			updated = true
	return updated


## 检查是否完成
func check_completion() -> bool:
	for obj in objectives:
		if not obj.is_complete():
			return false
	return true


## 完成任务
func complete() -> void:
	status = QuestStatus.COMPLETED


## 获取奖励
func get_rewards() -> Dictionary:
	return {
		"gold": reward_gold,
		"experience": reward_experience,
		"reputation": reward_reputation,
		"items": reward_items.duplicate(),
		"martial_art": reward_martial_art,
	}


## 获取进度描述
func get_progress_description() -> String:
	var text: String = ""
	for i in range(objectives.size()):
		var obj: QuestObjective = objectives[i]
		if i > 0:
			text += "\n"
		text += "- %s: %s" % [obj.description, obj.get_progress_text()]
	return text


## 序列化
func to_dict() -> Dictionary:
	var objectives_data: Array = []
	for obj in objectives:
		objectives_data.append(obj.to_dict())

	return {
		"quest_id": quest_id,
		"status": status,
		"objectives": objectives_data,
	}


## 反序列化
func from_dict(data: Dictionary) -> void:
	status = data.get("status", QuestStatus.LOCKED)

	var objectives_data: Array = data.get("objectives", [])
	for i in range(min(objectives_data.size(), objectives.size())):
		objectives[i].from_dict(objectives_data[i])
