extends Node

## 家庭系统管理器
## 管理结婚、生子、家庭关系

signal marriage_occurred(npc_id: String, npc_name: String)
signal child_born(child_data: Dictionary)
signal child_grown(child_id: String)

var _children: Array[ChildData] = []
var _spouse_id: String = ""
var _marriage_year: int = 0
var _family_name: String = ""

var _child_counter: int = 0

var _current_year: int = 1


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func marry(npc_id: String) -> Dictionary:
	var result = {"success": false, "message": ""}

	if is_married():
		result.message = "你已经结婚了！"
		return result

	var npc: NPCData = NPCManager.get_npc(npc_id)
	if npc == null:
		result.message = "找不到此人"
		return result

	var check := npc.can_marry_player(GameManager.get_player_data())
	if not check.can_marry:
		result.message = "\n".join(check.reasons)
		return result

	if NPCManager.marry_npc(npc_id):
		_spouse_id = npc_id
		_marriage_year = _current_year
		_family_name = GameManager.get_player_data().player_name

		result.success = true
		result.message = "你与%s喜结连理！" % npc.npc_name

		marriage_occurred.emit(npc_id, npc.npc_name)
	else:
		result.message = "结婚失败"

	return result


func divorce() -> Dictionary:
	var result = {"success": false, "message": ""}

	if not is_married():
		result.message = "你还没有结婚"
		return result

	var npc: NPCData = NPCManager.get_npc(_spouse_id)
	var spouse_name: String = npc.npc_name if npc else "配偶"

	if npc != null:
		npc.relation_status = NPCData.RelationStatus.ENEMY
		npc.current_relation = -50

	_spouse_id = ""
	_marriage_year = 0

	result.success = true
	result.message = "你与%s离婚了" % spouse_name

	return result


func try_conceive() -> Dictionary:
	var result = {"success": false, "message": ""}

	if not is_married():
		result.message = "需要先结婚"
		return result

	if _children.size() >= 3:
		result.message = "子女数量已达上限"
		return result

	var player: PlayerData = GameManager.get_player_data()
	var conceive_chance: float = 0.3 + player.charm * 0.01

	if randf() > conceive_chance:
		result.message = "这次没有成功..."
		return result

	var child: ChildData = _create_child()
	_children.append(child)

	result.success = true
	result.message = "恭喜！你们有了孩子！"

	child_born.emit({
		"child_id": child.child_id,
		"child_name": child.child_name,
		"gender": child.gender,
	})

	return result


func _create_child() -> ChildData:
	var child: ChildData = ChildData.new()
	_child_counter += 1

	child.child_id = "child_%d" % _child_counter
	child.gender = randi() % 2
	child.age = 0
	child.birth_year = _current_year
	child.growth_stage = 0

	child.child_name = _generate_child_name(child.gender)
	child.inherited_stats = _calculate_inherited_stats()

	return child


func _generate_child_name(gender: int) -> String:
	var family_name: String = _family_name.substr(0, 1) if _family_name.length() > 0 else "李"

	var male_names: Array[String] = ["云", "风", "天", "龙", "剑", "峰", "明", "浩", "轩", "逸"]
	var female_names: Array[String] = ["雪", "月", "琳", "瑶", "芸", "婷", "婉", "晴", "雨", "灵"]

	var given_name: String = male_names.pick_random() if gender == 0 else female_names.pick_random()

	return family_name + given_name


func _calculate_inherited_stats() -> Dictionary:
	var player: PlayerData = GameManager.get_player_data()
	if player == null:
		return {}

	var inherited: Dictionary = {}

	var stats: Array[String] = ["strength", "agility", "endurance", "intelligence", "spirit", "charm"]
	for stat in stats:
		var player_value: float = _get_player_stat(player, stat)
		var inherited_value: float = player_value * randf_range(0.3, 0.5)
		inherited[stat] = snapped(inherited_value, 0.5)

	return inherited


func _get_player_stat(player: PlayerData, stat_name: String) -> float:
	match stat_name:
		"strength": return player.strength
		"agility": return player.agility
		"endurance": return player.endurance
		"intelligence": return player.intelligence
		"spirit": return player.spirit
		"charm": return player.charm
		_: return 10.0


func update_children_age() -> void:
	for child in _children:
		child.age = _current_year - child.birth_year

		if child.age >= 18:
			child.growth_stage = 3
		elif child.age >= 12:
			child.growth_stage = 2
		elif child.age >= 3:
			child.growth_stage = 1

		if child.growth_stage == 3 and child.can_inherit:
			child_grown.emit(child.child_id)


func get_family_children() -> Array[ChildData]:
	return _children


func get_adult_children() -> Array[ChildData]:
	var result: Array[ChildData] = []
	for child in _children:
		if child.growth_stage >= 3:
			result.append(child)
	return result


func is_married() -> bool:
	return not _spouse_id.is_empty()


func get_spouse_id() -> String:
	return _spouse_id


func get_spouse() -> NPCData:
	if _spouse_id.is_empty():
		return null
	return NPCManager.get_npc(_spouse_id)


func get_family_child_count() -> int:
	return _children.size()


func set_current_year(year: int) -> void:
	_current_year = year
	update_children_age()


func to_dict() -> Dictionary:
	var children_data: Array = []
	for child in _children:
		children_data.append({
			"child_id": child.child_id,
			"child_name": child.child_name,
			"gender": child.gender,
			"age": child.age,
			"birth_year": child.birth_year,
			"growth_stage": child.growth_stage,
			"inherited_stats": child.inherited_stats,
			"relation_father": child.relation_father,
			"relation_mother": child.relation_mother,
			"can_inherit": child.can_inherit,
		})

	return {
		"spouse_id": _spouse_id,
		"marriage_year": _marriage_year,
		"family_name": _family_name,
		"children": children_data,
		"child_counter": _child_counter,
		"current_year": _current_year,
	}


func from_dict(data: Dictionary) -> void:
	_spouse_id = data.get("spouse_id", "")
	_marriage_year = data.get("marriage_year", 0)
	_family_name = data.get("family_name", "")
	_child_counter = data.get("child_counter", 0)
	_current_year = data.get("current_year", 1)

	_children.clear()
	var children_data: Array = data.get("children", [])
	for child_data in children_data:
		var child: ChildData = ChildData.new()
		child.child_id = child_data.get("child_id", "")
		child.child_name = child_data.get("child_name", "")
		child.gender = child_data.get("gender", 0)
		child.age = child_data.get("age", 0)
		child.birth_year = child_data.get("birth_year", 0)
		child.growth_stage = child_data.get("growth_stage", 0)
		child.inherited_stats = child_data.get("inherited_stats", {})
		child.relation_father = child_data.get("relation_father", 50)
		child.relation_mother = child_data.get("relation_mother", 50)
		child.can_inherit = child_data.get("can_inherit", true)
		_children.append(child)
