extends Node

## 任务管理器
## 管理游戏中的所有任务

signal quest_available(quest_id: String)
signal quest_accepted(quest_id: String)
signal quest_updated(quest_id: String, objective_index: int)
signal quest_completed(quest_id: String, rewards: Dictionary)
signal quest_failed(quest_id: String)

var _quests: Dictionary = {}
var _active_quests: Array[String] = []
var _completed_quests: Array[String] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_register_default_quests()


func _register_default_quests() -> void:
	# 清理竹林任务
	var clear_bamboo: QuestData = QuestData.new()
	clear_bamboo.quest_id = "clear_bamboo"
	clear_bamboo.quest_name = "清理竹林"
	clear_bamboo.description = "村长委托你清理竹林中的野兽。"
	clear_bamboo.quest_type = QuestData.QuestType.SIDE
	clear_bamboo.giver_npc = "village_chief"
	clear_bamboo.completion_npc = "village_chief"
	clear_bamboo.required_level = 1

	var obj1: QuestObjective = QuestObjective.new()
	obj1.objective_type = QuestObjective.ObjectiveType.KILL
	obj1.target_id = "wild_boar"
	obj1.target_name = "野猪"
	obj1.required_amount = 3
	obj1.description = "击败野猪"
	clear_bamboo.objectives = [obj1]

	clear_bamboo.reward_gold = 50
	clear_bamboo.reward_experience = 30
	clear_bamboo.reward_reputation = 5
	clear_bamboo.accept_dialog = "竹林里的野兽越来越猖獗了，请务必小心。"
	clear_bamboo.complete_dialog = "做得好！村民们会感谢你的。"
	_quests[clear_bamboo.quest_id] = clear_bamboo

	# 送信任务
	var deliver_letter: QuestData = QuestData.new()
	deliver_letter.quest_id = "deliver_letter"
	deliver_letter.quest_name = "送信江畔"
	deliver_letter.description = "帮村长送一封信到江畔镇。"
	deliver_letter.quest_type = QuestData.QuestType.SIDE
	deliver_letter.giver_npc = "village_chief"
	deliver_letter.completion_npc = "innkeeper"
	deliver_letter.required_level = 1

	var obj2: QuestObjective = QuestObjective.new()
	obj2.objective_type = QuestObjective.ObjectiveType.TALK
	obj2.target_id = "innkeeper"
	obj2.target_name = "张掌柜"
	obj2.required_amount = 1
	obj2.description = "与江畔镇张掌柜交谈"
	deliver_letter.objectives = [obj2]

	deliver_letter.reward_gold = 30
	deliver_letter.reward_experience = 20
	deliver_letter.reward_reputation = 3
	_quests[deliver_letter.quest_id] = deliver_letter

	# 学习武功任务
	var learn_martial: QuestData = QuestData.new()
	learn_martial.quest_id = "learn_first_martial"
	learn_martial.quest_name = "初入武道"
	learn_martial.description = "学习你的第一个武功。"
	learn_martial.quest_type = QuestData.QuestType.MAIN
	learn_martial.required_level = 1

	var obj3: QuestObjective = QuestObjective.new()
	obj3.objective_type = QuestObjective.ObjectiveType.LEARN
	obj3.target_id = "any"
	obj3.target_name = "任意武功"
	obj3.required_amount = 1
	obj3.description = "学习一门武功"
	learn_martial.objectives = [obj3]

	learn_martial.reward_gold = 100
	learn_martial.reward_experience = 50
	learn_martial.reward_martial_art = "basic_sword"
	_quests[learn_martial.quest_id] = learn_martial

	# 击败副本BOSS任务
	var defeat_guardian: QuestData = QuestData.new()
	defeat_guardian.quest_id = "defeat_temple_guardian"
	defeat_guardian.quest_name = "古刹守护者"
	defeat_guardian.description = "击败古刹中的石像守卫。"
	defeat_guardian.quest_type = QuestData.QuestType.MAIN
	defeat_guardian.required_level = 5
	defeat_guardian.prerequisite_quests = ["learn_first_martial"]

	var obj4: QuestObjective = QuestObjective.new()
	obj4.objective_type = QuestObjective.ObjectiveType.DEFEAT
	obj4.target_id = "stone_guardian"
	obj4.target_name = "石像守卫"
	obj4.required_amount = 1
	obj4.description = "击败石像守卫"
	defeat_guardian.objectives = [obj4]

	defeat_guardian.reward_gold = 200
	defeat_guardian.reward_experience = 100
	defeat_guardian.reward_reputation = 20
	defeat_guardian.reward_martial_art = "thunder_palm"
	_quests[defeat_guardian.quest_id] = defeat_guardian


func get_quest(quest_id: String) -> QuestData:
	return _quests.get(quest_id)


func get_available_quests() -> Array[QuestData]:
	var result: Array[QuestData] = []
	var player: PlayerData = GameManager.get_player_data()

	for quest_id in _quests:
		var quest: QuestData = _quests[quest_id]
		if quest.status == QuestData.QuestStatus.LOCKED:
			var check: Dictionary = quest.can_accept(player, _completed_quests)
			if check.can_accept:
				quest.status = QuestData.QuestStatus.AVAILABLE
				result.append(quest)
		elif quest.status == QuestData.QuestStatus.AVAILABLE:
			result.append(quest)

	return result


func get_active_quests() -> Array[QuestData]:
	var result: Array[QuestData] = []
	for quest_id in _active_quests:
		var quest: QuestData = _quests.get(quest_id)
		if quest != null:
			result.append(quest)
	return result


func get_completed_quests() -> Array[String]:
	return _completed_quests


func accept_quest(quest_id: String) -> bool:
	var quest: QuestData = _quests.get(quest_id)
	if quest == null:
		return false

	var player: PlayerData = GameManager.get_player_data()
	var check: Dictionary = quest.can_accept(player, _completed_quests)
	if not check.can_accept:
		return false

	quest.accept()
	_active_quests.append(quest_id)
	quest_accepted.emit(quest_id)
	return true


func update_objective(objective_type: int, target_id: String, amount: int = 1) -> void:
	for quest_id in _active_quests:
		var quest: QuestData = _quests.get(quest_id)
		if quest == null:
			continue

		if quest.update_objective(objective_type, target_id, amount):
			quest_updated.emit(quest_id, -1)
			if quest.check_completion():
				_complete_quest_internal(quest_id)


func _complete_quest_internal(quest_id: String) -> void:
	var quest: QuestData = _quests.get(quest_id)
	if quest == null:
		return

	quest.complete()
	_active_quests.erase(quest_id)
	_completed_quests.append(quest_id)

	var rewards: Dictionary = quest.get_rewards()
	quest_completed.emit(quest_id, rewards)

	var player: PlayerData = GameManager.get_player_data()
	if player != null:
		player.gold += rewards.get("gold", 0)
		player.add_experience(rewards.get("experience", 0))
		player.reputation += rewards.get("reputation", 0)

		var martial: String = rewards.get("martial_art", "")
		if not martial.is_empty() and martial not in player.martial_arts:
			player.martial_arts.append(martial)
			player.martial_levels[martial] = 1


func complete_quest(quest_id: String) -> bool:
	var quest: QuestData = _quests.get(quest_id)
	if quest == null:
		return false

	if quest.status != QuestData.QuestStatus.COMPLETED:
		if quest.check_completion():
			_complete_quest_internal(quest_id)
		else:
			return false

	return true


func abandon_quest(quest_id: String) -> bool:
	var quest: QuestData = _quests.get(quest_id)
	if quest == null:
		return false

	if quest_id not in _active_quests:
		return false

	_active_quests.erase(quest_id)
	quest.status = QuestData.QuestStatus.AVAILABLE

	for obj in quest.objectives:
		obj.current_amount = 0

	return true


func is_quest_completed(quest_id: String) -> bool:
	return quest_id in _completed_quests


func is_quest_active(quest_id: String) -> bool:
	return quest_id in _active_quests


func to_dict() -> Dictionary:
	var quests_data: Dictionary = {}
	for quest_id in _quests:
		var quest: QuestData = _quests[quest_id]
		quests_data[quest_id] = quest.to_dict()

	return {
		"quests": quests_data,
		"active_quests": _active_quests,
		"completed_quests": _completed_quests,
	}


func from_dict(data: Dictionary) -> void:
	var quests_data: Dictionary = data.get("quests", {})
	for quest_id in quests_data:
		var quest: QuestData = _quests.get(quest_id)
		if quest != null:
			quest.from_dict(quests_data[quest_id])

	_active_quests = data.get("active_quests", [])
	_completed_quests = data.get("completed_quests", [])
