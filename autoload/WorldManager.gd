extends Node

## 世界地图管理器
## 管理游戏世界的地点和移动

## 信号
signal location_changed(from: String, to: String)
signal encounter_started(enemies: Array)
signal event_triggered(event_id: String)

## 当前位置
var _current_location: String = "starter_village"
var _visited_locations: Array[String] = []

## 地点数据库
var _locations: Dictionary = {}

## 移动冷却
var _move_cooldown: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_register_default_locations()


func _process(delta: float) -> void:
	if _move_cooldown > 0:
		_move_cooldown -= delta


func _register_default_locations() -> void:
	# 起始村庄
	var starter := MapLocationData.new()
	starter.location_id = "starter_village"
	starter.location_name = "青云村"
	starter.description = "一个宁静的小村庄，是许多江湖新人的起点。"
	starter.location_type = MapLocationData.LocationType.VILLAGE
	starter.map_position = Vector2(100, 300)
	starter.connected_locations = ["bamboo_forest", "river_town"]
	starter.npcs = ["village_chief", "blacksmith", "herbalist"]
	starter.has_shop = true
	starter.can_rest = true
	starter.can_train = true
	_locations[starter.location_id] = starter

	# 竹林
	var bamboo := MapLocationData.new()
	bamboo.location_id = "bamboo_forest"
	bamboo.location_name = "翠竹林"
	bamboo.description = "一片茂密的竹林，常有野兽出没。"
	bamboo.location_type = MapLocationData.LocationType.WILDERNESS
	bamboo.map_position = Vector2(200, 250)
	bamboo.connected_locations = ["starter_village", "ancient_temple"]
	bamboo.required_level = 2
	bamboo.enemies = [
		{"id": "wild_boar", "name": "野猪", "level": 2, "max_health": 40, "attack": 8, "defense": 3, "speed": 5},
		{"id": "bamboo_snake", "name": "竹叶青", "level": 3, "max_health": 30, "attack": 12, "defense": 2, "speed": 10},
	]
	bamboo.encounter_chance = 0.3
	_locations[bamboo.location_id] = bamboo

	# 江边小镇
	var river_town := MapLocationData.new()
	river_town.location_id = "river_town"
	river_town.location_name = "江畔镇"
	river_town.description = "繁华的水乡小镇，商贾云集。"
	river_town.location_type = MapLocationData.LocationType.TOWN
	river_town.map_position = Vector2(150, 400)
	river_town.connected_locations = ["starter_village", "cloud_mountain"]
	river_town.npcs = ["innkeeper", "merchant", "swordsman"]
	river_town.has_shop = true
	river_town.can_rest = true
	river_town.rest_cost = 10
	_locations[river_town.location_id] = river_town

	# 古庙
	var temple := MapLocationData.new()
	temple.location_id = "ancient_temple"
	temple.location_name = "古刹"
	temple.description = "一座古老的寺庙，据说藏有武功秘籍。"
	temple.location_type = MapLocationData.LocationType.DUNGEON
	temple.map_position = Vector2(350, 200)
	temple.connected_locations = ["bamboo_forest"]
	temple.required_level = 5
	temple.enemies = [
		{"id": "stone_guardian", "name": "石像守卫", "level": 5, "max_health": 80, "attack": 15, "defense": 8, "speed": 5},
		{"id": "shadow_monk", "name": "暗影僧侣", "level": 6, "max_health": 60, "attack": 20, "defense": 5, "speed": 12},
	]
	temple.encounter_chance = 0.4
	temple.can_train = true
	temple.training_bonus = 1.5
	_locations[temple.location_id] = temple

	# 云山派
	var cloud := MapLocationData.new()
	cloud.location_id = "cloud_mountain"
	cloud.location_name = "云山派"
	cloud.description = "江湖正道门派之一，以剑法著称。"
	cloud.location_type = MapLocationData.LocationType.SECT
	cloud.map_position = Vector2(300, 350)
	cloud.connected_locations = ["river_town"]
	cloud.required_level = 3
	cloud.npcs = ["sect_elder", "sect_disciple"]
	cloud.can_train = true
	cloud.training_bonus = 2.0
	_locations[cloud.location_id] = cloud


## 获取当前位置
func get_current_location() -> MapLocationData:
	return _locations.get(_current_location)


## 获取当前位置ID
func get_current_location_id() -> String:
	return _current_location


## 移动到指定地点
func travel_to(location_id: String) -> Dictionary:
	var result = {"success": false, "message": ""}

	if _move_cooldown > 0:
		result.message = "移动冷却中，请稍候..."
		return result

	var current := get_current_location()
	if current == null:
		result.message = "当前位置无效"
		return result

	# 检查是否相邻
	if location_id not in current.connected_locations:
		result.message = "无法直接到达该地点"
		return result

	var target: MapLocationData = _locations.get(location_id)
	if target == null:
		result.message = "目标地点不存在"
		return result

	# 检查进入条件
	var enter_check := target.can_enter(GameManager.get_player_data())
	if not enter_check.can_enter:
		result.message = "\n".join(enter_check.reasons)
		return result

	# 执行移动
	var old_location := _current_location
	_current_location = location_id

	if location_id not in _visited_locations:
		_visited_locations.append(location_id)

	location_changed.emit(old_location, location_id)
	result.success = true
	result.message = "到达了 %s" % target.location_name

	# 检查随机遭遇
	var encounter := target.get_random_encounter()
	if not encounter.is_empty():
		encounter_started.emit([encounter])

	_move_cooldown = 1.0
	return result


## 获取所有已访问的地点
func get_visited_locations() -> Array[String]:
	return _visited_locations


## 获取所有地点
func get_all_locations() -> Dictionary:
	return _locations


## 获取指定地点数据
func get_location(location_id: String) -> MapLocationData:
	return _locations.get(location_id)


## 检查是否可以移动到指定地点
func can_travel_to(location_id: String) -> bool:
	var current := get_current_location()
	if current == null:
		return false

	if location_id not in current.connected_locations:
		return false

	var target: MapLocationData = _locations.get(location_id)
	if target == null:
		return false

	var enter_check := target.can_enter(GameManager.get_player_data())
	return enter_check.can_enter


## 获取相邻地点列表
func get_connected_locations() -> Array[MapLocationData]:
	var current := get_current_location()
	if current == null:
		return []

	var result: Array[MapLocationData] = []
	for loc_id in current.connected_locations:
		var loc: MapLocationData = _locations.get(loc_id)
		if loc != null:
			result.append(loc)

	return result


## 设置当前位置（用于加载存档）
func set_current_location(location_id: String) -> void:
	if _locations.has(location_id):
		_current_location = location_id
		if location_id not in _visited_locations:
			_visited_locations.append(location_id)
