extends Node

## NPC管理器
## 管理游戏中所有NPC的状态

## 信号
signal npc_relation_changed(npc_id: String, old_relation: int, new_relation: int)

## NPC数据库
var _npcs: Dictionary = {}

## 玩家的配偶
var _player_spouse: String = ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_register_default_npcs()


func _register_default_npcs() -> void:
	# 村长
	var chief := NPCData.new()
	chief.npc_id = "village_chief"
	chief.npc_name = "李村长"
	chief.npc_type = NPCData.NPCType.QUEST_GIVER
	chief.title = "青云村村长"
	chief.age = 55
	chief.gender = 0
	chief.personality = "慈祥、睿智、关心村民"
	chief.location_id = "starter_village"
	chief.default_dialog = "village_chief_greeting"
	chief.base_relation = 10
	chief.available_quests = ["clear_bamboo", "deliver_letter"]
	_npcs[chief.npc_id] = chief

	# 铁匠
	var blacksmith := NPCData.new()
	blacksmith.npc_id = "blacksmith"
	blacksmith.npc_name = "王铁匠"
	blacksmith.npc_type = NPCData.NPCType.MERCHANT
	blacksmith.title = "铁匠铺老板"
	blacksmith.age = 40
	blacksmith.gender = 0
	blacksmith.personality = "豪爽、直率、热爱锻造"
	blacksmith.location_id = "starter_village"
	blacksmith.default_dialog = "blacksmith_greeting"
	blacksmith.shop_items = ["iron_sword", "iron_blade", "leather_armor"]
	blacksmith.shop_buy_multiplier = 1.0
	blacksmith.shop_sell_multiplier = 0.5
	_npcs[blacksmith.npc_id] = blacksmith

	# 药师
	var herbalist := NPCData.new()
	herbalist.npc_id = "herbalist"
	herbalist.npc_name = "林药师"
	herbalist.npc_type = NPCData.NPCType.MERCHANT
	herbalist.title = "药铺老板"
	herbalist.age = 35
	herbalist.gender = 1
	herbalist.personality = "温和、细心、医术高明"
	herbalist.location_id = "starter_village"
	herbalist.default_dialog = "herbalist_greeting"
	herbalist.shop_items = ["healing_pill", "inner_power_pill", "antidote"]
	herbalist.can_marry = true
	herbalist.marriage_requirements = {"relation": 80, "gold": 500}
	_npcs[herbalist.npc_id] = herbalist

	# 客栈老板
	var innkeeper := NPCData.new()
	innkeeper.npc_id = "innkeeper"
	innkeeper.npc_name = "张掌柜"
	innkeeper.npc_type = NPCData.NPCType.MERCHANT
	innkeeper.title = "江畔客栈掌柜"
	innkeeper.age = 45
	innkeeper.gender = 0
	innkeeper.personality = "精明、热情、消息灵通"
	innkeeper.location_id = "river_town"
	innkeeper.default_dialog = "innkeeper_greeting"
	_npcs[innkeeper.npc_id] = innkeeper

	# 云山派长老
	var elder := NPCData.new()
	elder.npc_id = "sect_elder"
	elder.npc_name = "云松长老"
	elder.npc_type = NPCData.NPCType.TRAINER
	elder.title = "云山派长老"
	elder.age = 60
	elder.gender = 0
	elder.personality = "严厉、公正、武学造诣深厚"
	elder.location_id = "cloud_mountain"
	elder.teachable_martial_arts = ["cloud_sword", "cloud_step", "cloud_inner"]
	elder.base_relation = 0
	_npcs[elder.npc_id] = elder


## 获取NPC
func get_npc(npc_id: String) -> NPCData:
	return _npcs.get(npc_id)


## 获取地点内的所有NPC
func get_npcs_at_location(location_id: String) -> Array[NPCData]:
	var result: Array[NPCData] = []
	for npc_id in _npcs:
		var npc: NPCData = _npcs[npc_id]
		if npc.location_id == location_id:
			result.append(npc)
	return result


## 修改NPC好感度
func modify_relation(npc_id: String, amount: int) -> void:
	var npc: NPCData = _npcs.get(npc_id)
	if npc == null:
		return

	var old_relation := npc.current_relation
	npc.modify_relation(amount)

	npc_relation_changed.emit(npc_id, old_relation, npc.current_relation)


## 获取NPC好感度
func get_relation(npc_id: String) -> int:
	var npc: NPCData = _npcs.get(npc_id)
	if npc == null:
		return 0
	return npc.current_relation


## 与NPC结婚
func marry_npc(npc_id: String) -> bool:
	var npc: NPCData = _npcs.get(npc_id)
	if npc == null:
		return false

	var player := GameManager.get_player_data()
	if player == null:
		return false

	var check := npc.can_marry_player(player)
	if not check.can_marry:
		return false

	# 扣除结婚费用
	if npc.marriage_requirements.has("gold"):
		player.gold -= npc.marriage_requirements["gold"]

	npc.marry_player()
	_player_spouse = npc_id

	return true


## 获取玩家配偶
func get_player_spouse() -> String:
	return _player_spouse


## 是否已婚
func is_married() -> bool:
	return not _player_spouse.is_empty()


## 序列化所有NPC状态
func to_dict() -> Dictionary:
	var data := {}
	for npc_id in _npcs:
		var npc: NPCData = _npcs[npc_id]
		data[npc_id] = npc.to_dict()
	data["_player_spouse"] = _player_spouse
	return data


## 反序列化
func from_dict(data: Dictionary) -> void:
	for npc_id in data:
		if npc_id == "_player_spouse":
			_player_spouse = data[npc_id]
			continue
		var npc: NPCData = _npcs.get(npc_id)
		if npc != null:
			npc.from_dict(data[npc_id])


## 注册新NPC
func register_npc(npc: NPCData) -> void:
	_npcs[npc.npc_id] = npc
