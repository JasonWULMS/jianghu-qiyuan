extends Node

## 存档系统
## 处理游戏存档的读写，使用ConfigFile格式存储

const SAVE_DIR := "user://saves/"
const SAVE_FILE_PREFIX := "save_"
const MAX_SAVE_SLOTS := 5

var _save_slots_info: Array[Dictionary] = []


func _ready() -> void:
	_ensure_save_dir()
	_refresh_save_slots_info()


func _ensure_save_dir() -> void:
	if not DirAccess.dir_exists_absolute(SAVE_DIR):
		DirAccess.make_dir_recursive_absolute(SAVE_DIR)


## 刷新存档槽位信息
func _refresh_save_slots_info() -> void:
	_save_slots_info.clear()
	for i in range(MAX_SAVE_SLOTS):
		var info := _get_slot_info(i)
		_save_slots_info.append(info)


## 获取存档槽信息
func _get_slot_info(slot_index: int) -> Dictionary:
	var file_path := _get_save_path(slot_index)
	if not FileAccess.file_exists(file_path):
		return {"exists": false, "slot": slot_index}

	var config := ConfigFile.new()
	var err := config.load(file_path)
	if err != OK:
		return {"exists": false, "slot": slot_index}

	return {
		"exists": true,
		"slot": slot_index,
		"player_name": config.get_value("meta", "player_name", "未知"),
		"level": config.get_value("meta", "level", 1),
		"timestamp": config.get_value("meta", "timestamp", 0),
		"play_time": config.get_value("meta", "play_time", 0.0),
		"location": config.get_value("meta", "location", ""),
		"reincarnation_count": config.get_value("meta", "reincarnation_count", 0),
	}


## 保存游戏
func save_game(slot_index: int, data: Dictionary) -> bool:
	if slot_index < 0 or slot_index >= MAX_SAVE_SLOTS:
		push_error("SaveSystem: 无效的存档槽位: " + str(slot_index))
		return false

	var config := ConfigFile.new()

	# 元数据
	var player_data: Dictionary = data.get("player_data", {})
	config.set_value("meta", "player_name", player_data.get("player_name", "未知"))
	config.set_value("meta", "level", player_data.get("level", 1))
	config.set_value("meta", "timestamp", data.get("timestamp", Time.get_unix_time_from_system()))
	config.set_value("meta", "version", data.get("version", "0.1.0"))
	config.set_value("meta", "play_time", data.get("play_time", 0.0))
	config.set_value("meta", "location", data.get("location", ""))
	config.set_value("meta", "reincarnation_count", data.get("reincarnation_count", 0))

	# 玩家数据
	config.set_value("player", "data", var_to_str(player_data))

	# 世界数据
	config.set_value("world", "current_location", data.get("current_location", "starter_village"))
	config.set_value("world", "visited_locations", var_to_str(data.get("visited_locations", [])))

	# NPC数据
	config.set_value("npc", "data", var_to_str(data.get("npc_data", {})))
	config.set_value("npc", "spouse", data.get("spouse", ""))

	# 家庭数据
	config.set_value("family", "data", var_to_str(data.get("family_data", {})))

	# 任务数据
	config.set_value("quest", "data", var_to_str(data.get("quest_data", {})))

	# 轮回数据
	config.set_value("reincarnation", "data", var_to_str(data.get("reincarnation_data", {})))

	_ensure_save_dir()
	var err := config.save(_get_save_path(slot_index))
	if err != OK:
		push_error("SaveSystem: 保存失败，错误码: " + str(err))
		return false

	_refresh_save_slots_info()
	return true


## 加载存档
func load_game(slot_index: int) -> Dictionary:
	if slot_index < 0 or slot_index >= MAX_SAVE_SLOTS:
		push_error("SaveSystem: 无效的存档槽位: " + str(slot_index))
		return {}

	var file_path := _get_save_path(slot_index)
	if not FileAccess.file_exists(file_path):
		push_warning("SaveSystem: 存档文件不存在: " + file_path)
		return {}

	var config := ConfigFile.new()
	var err := config.load(file_path)
	if err != OK:
		push_error("SaveSystem: 加载失败，错误码: " + str(err))
		return {}

	# 解析玩家数据
	var raw_player_data: String = config.get_value("player", "data", "")
	var player_data: Dictionary = {}
	if not raw_player_data.is_empty():
		player_data = str_to_var(raw_player_data)

	# 解析世界数据
	var raw_visited: String = config.get_value("world", "visited_locations", "[]")
	var visited_locations: Array = str_to_var(raw_visited) if not raw_visited.is_empty() else []

	# 解析NPC数据
	var raw_npc_data: String = config.get_value("npc", "data", "{}")
	var npc_data: Dictionary = str_to_var(raw_npc_data) if not raw_npc_data.is_empty() else {}

	# 解析家庭数据
	var raw_family_data: String = config.get_value("family", "data", "{}")
	var family_data: Dictionary = str_to_var(raw_family_data) if not raw_family_data.is_empty() else {}

	# 解析任务数据
	var raw_quest_data: String = config.get_value("quest", "data", "{}")
	var quest_data: Dictionary = str_to_var(raw_quest_data) if not raw_quest_data.is_empty() else {}

	# 解析轮回数据
	var raw_reincarnation_data: String = config.get_value("reincarnation", "data", "{}")
	var reincarnation_data: Dictionary = str_to_var(raw_reincarnation_data) if not raw_reincarnation_data.is_empty() else {}

	return {
		"player_data": player_data,
		"timestamp": config.get_value("meta", "timestamp", 0),
		"version": config.get_value("meta", "version", "0.1.0"),
		"play_time": config.get_value("meta", "play_time", 0.0),
		"current_location": config.get_value("world", "current_location", "starter_village"),
		"visited_locations": visited_locations,
		"npc_data": npc_data,
		"spouse": config.get_value("npc", "spouse", ""),
		"family_data": family_data,
		"quest_data": quest_data,
		"reincarnation_data": reincarnation_data,
	}


## 删除存档
func delete_save(slot_index: int) -> bool:
	var file_path := _get_save_path(slot_index)
	if FileAccess.file_exists(file_path):
		DirAccess.remove_absolute(file_path)
		_refresh_save_slots_info()
		return true
	return false


## 获取所有存档槽信息
func get_save_slots() -> Array[Dictionary]:
	return _save_slots_info


## 获取存档文件路径
func _get_save_path(slot_index: int) -> String:
	return SAVE_DIR + SAVE_FILE_PREFIX + str(slot_index) + ".cfg"


## 收集所有游戏数据用于保存
func collect_game_data() -> Dictionary:
	var player := GameManager.get_player_data()

	return {
		"player_data": player.to_dict() if player else {},
		"timestamp": Time.get_unix_time_from_system(),
		"version": ProjectSettings.get_setting("application/config/version", "0.1.0"),
		"play_time": 0.0,  # TODO: 实现游戏时间追踪
		"current_location": WorldManager.get_current_location_id(),
		"visited_locations": WorldManager.get_visited_locations(),
		"npc_data": NPCManager.to_dict(),
		"spouse": FamilyManager.get_spouse_id(),
		"family_data": FamilyManager.to_dict(),
		"quest_data": QuestManager.to_dict(),
		"reincarnation_data": ReincarnationManager.to_dict(),
		"reincarnation_count": ReincarnationManager.get_reincarnation_count(),
	}


## 应用加载的存档数据
func apply_loaded_data(data: Dictionary) -> void:
	# 恢复玩家数据
	var player := PlayerData.new()
	player.from_dict(data.get("player_data", {}))
	GameManager.set_player_data(player)

	# 恢复世界数据
	WorldManager.set_current_location(data.get("current_location", "starter_village"))

	# 恢复NPC数据
	NPCManager.from_dict(data.get("npc_data", {}))

	# 恢复家庭数据
	FamilyManager.from_dict(data.get("family_data", {}))

	# 恢复任务数据
	QuestManager.from_dict(data.get("quest_data", {}))

	# 恢复轮回数据
	ReincarnationManager.from_dict(data.get("reincarnation_data", {}))
