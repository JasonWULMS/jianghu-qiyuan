extends Node

## 战斗管理器
## 管理回合制战斗的核心逻辑

## 战斗状态
enum BattleState {
	INIT,
	PLAYER_TURN,
	ENEMY_TURN,
	ANIMATING,
	VICTORY,
	DEFEAT,
	FLED,
}

## 战斗结果信号
signal battle_started()
signal battle_ended(victory: bool, rewards: Dictionary)
signal turn_started(unit: CombatUnitData)
signal turn_ended()
signal action_performed(action: Dictionary)
signal unit_damaged(unit: CombatUnitData, damage: float, is_crit: bool)
signal unit_healed(unit: CombatUnitData, amount: float)
signal unit_died(unit: CombatUnitData)

## 当前战斗状态
var _current_state: BattleState = BattleState.INIT
var _turn_count: int = 0

## 战斗单位
var _player_unit: CombatUnitData = null
var _enemy_units: Array[CombatUnitData] = []
var _ally_units: Array[CombatUnitData] = []

## 行动队列
var _action_queue: Array[Dictionary] = []
var _current_actor: CombatUnitData = null

## 武功数据库
var _martial_arts_db: Dictionary = {}

## 战斗奖励
var _battle_rewards: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load_martial_arts_database()


func _load_martial_arts_database() -> void:
	# 加载基础武功
	_register_martial_art(_create_basic_fist())
	_register_martial_art(_create_basic_sword())
	_register_martial_art(_create_basic_inner())
	_register_martial_art(_create_healing_art())
	_register_martial_art(_create_thunder_palm())
	_register_martial_art(_create_shadow_step())


func _register_martial_art(martial: MartialArtData) -> void:
	_martial_arts_db[martial.martial_id] = martial


func _create_basic_fist() -> MartialArtData:
	var m := MartialArtData.new()
	m.martial_id = "basic_fist"
	m.martial_name = "基础拳法"
	m.description = "江湖中最基础的拳法，朴实无华但实用。"
	m.martial_type = MartialArtData.MartialType.FIST
	m.quality = MartialArtData.Quality.COMMON
	m.base_damage = 12.0
	m.damage_growth = 1.5
	m.inner_power_cost = 5.0
	m.hit_rate = 0.95
	m.crit_rate = 0.05
	return m


func _create_basic_sword() -> MartialArtData:
	var m := MartialArtData.new()
	m.martial_id = "basic_sword"
	m.martial_name = "基础剑法"
	m.description = "剑法入门，讲究以柔克刚。"
	m.martial_type = MartialArtData.MartialType.SWORD
	m.quality = MartialArtData.Quality.COMMON
	m.base_damage = 15.0
	m.damage_growth = 2.0
	m.inner_power_cost = 8.0
	m.hit_rate = 0.9
	m.crit_rate = 0.08
	m.required_stats = {"agility": 12}
	return m


func _create_basic_inner() -> MartialArtData:
	var m := MartialArtData.new()
	m.martial_id = "basic_inner"
	m.martial_name = "吐纳心法"
	m.description = "基础内功，可恢复内力。"
	m.martial_type = MartialArtData.MartialType.INNER
	m.quality = MartialArtData.Quality.COMMON
	m.base_damage = 0.0
	m.inner_power_cost = 0.0
	m.effects = ["restore_ip"]
	m.stat_bonuses = {"spirit": 2, "max_inner_power": 20}
	return m


func _create_healing_art() -> MartialArtData:
	var m := MartialArtData.new()
	m.martial_id = "healing_art"
	m.martial_name = "回春诀"
	m.description = "可恢复自身生命值的疗伤心法。"
	m.martial_type = MartialArtData.MartialType.INNER
	m.quality = MartialArtData.Quality.UNCOMMON
	m.base_damage = -25.0  # 负数表示治疗
	m.inner_power_cost = 15.0
	m.effects = ["heal"]
	m.required_level = 3
	m.required_stats = {"intelligence": 12}
	return m


func _create_thunder_palm() -> MartialArtData:
	var m := MartialArtData.new()
	m.martial_id = "thunder_palm"
	m.martial_name = "雷霆掌"
	m.description = "刚猛无比的掌法，有几率使敌人眩晕。"
	m.martial_type = MartialArtData.MartialType.PALM
	m.quality = MartialArtData.Quality.RARE
	m.element = MartialArtData.Element.THUNDER
	m.base_damage = 25.0
	m.damage_growth = 4.0
	m.inner_power_cost = 20.0
	m.hit_rate = 0.85
	m.crit_rate = 0.15
	m.effects = ["stun"]
	m.effect_chance = 0.2
	m.effect_duration = 1
	m.cooldown = 2
	m.required_level = 5
	m.required_stats = {"strength": 18, "spirit": 12}
	return m


func _create_shadow_step() -> MartialArtData:
	var m := MartialArtData.new()
	m.martial_id = "shadow_step"
	m.martial_name = "幻影步"
	m.description = "神秘轻功，提高闪避率。"
	m.martial_type = MartialArtData.MartialType.LIGHT
	m.quality = MartialArtData.Quality.UNCOMMON
	m.base_damage = 0.0
	m.inner_power_cost = 10.0
	m.effects = ["dodge_boost"]
	m.effect_duration = 2
	m.stat_bonuses = {"agility": 3, "speed": 5}
	m.required_level = 3
	m.required_stats = {"agility": 15}
	return m


## 开始战斗
func start_battle(player: PlayerData, enemies: Array[Dictionary], rewards: Dictionary = {}) -> void:
	_current_state = BattleState.INIT
	_turn_count = 0
	_battle_rewards = rewards

	# 创建玩家战斗单位
	_player_unit = CombatUnitData.from_player_data(player)

	# 创建敌人单位
	_enemy_units.clear()
	for i in range(enemies.size()):
		var enemy_data = enemies[i]
		var enemy := _create_enemy_unit(enemy_data, i)
		_enemy_units.append(enemy)

	battle_started.emit()

	# 开始第一回合
	_start_new_turn()


## 创建敌人单位
func _create_enemy_unit(data: Dictionary, index: int) -> CombatUnitData:
	var enemy := CombatUnitData.new()
	enemy.unit_id = data.get("id", "enemy_%d" % index)
	enemy.unit_name = data.get("name", "敌人")
	enemy.unit_type = CombatUnitData.UnitType.ENEMY
	enemy.level = data.get("level", 1)
	enemy.max_health = data.get("max_health", 50.0)
	enemy.health = enemy.max_health
	enemy.max_inner_power = data.get("max_inner_power", 30.0)
	enemy.inner_power = enemy.max_inner_power
	enemy.attack = data.get("attack", 10.0)
	enemy.defense = data.get("defense", 5.0)
	enemy.speed = data.get("speed", 8.0)
	enemy.dodge_rate = data.get("dodge_rate", 0.05)
	enemy.crit_rate = data.get("crit_rate", 0.05)
	enemy.martial_arts = data.get("martial_arts", ["basic_fist"])
	enemy.position_index = index
	return enemy


## 开始新回合
func _start_new_turn() -> void:
	_turn_count += 1

	# 收集所有存活单位并按速度排序
	var all_units: Array[CombatUnitData] = []
	if _player_unit.is_alive():
		all_units.append(_player_unit)
	for enemy in _enemy_units:
		if enemy.is_alive():
			all_units.append(enemy)
	for ally in _ally_units:
		if ally.is_alive():
			all_units.append(ally)

	all_units.sort_custom(func(a, b): return a.speed > b.speed)

	# 创建行动队列
	_action_queue.clear()
	for unit in all_units:
		_action_queue.append({"unit": unit, "processed": false})

	_process_next_action()


## 处理下一个行动
func _process_next_action() -> void:
	# 检查战斗是否结束
	if _check_battle_end():
		return

	# 找到下一个未处理的单位
	var next_action: Dictionary = {}
	for action in _action_queue:
		if not action.processed:
			var unit: CombatUnitData = action.unit
			if unit.is_alive():
				next_action = action
				break
			else:
				action.processed = true

	if next_action.is_empty():
		# 回合结束，开始新回合
		turn_ended.emit()
		await get_tree().create_timer(0.5).timeout
		_start_new_turn()
		return

	_current_actor = next_action.unit
	next_action.processed = true

	# 开始单位的回合
	_current_actor.start_turn()
	turn_started.emit(_current_actor)

	if _current_actor.unit_type == CombatUnitData.UnitType.PLAYER:
		_current_state = BattleState.PLAYER_TURN
		# 等待玩家输入
	else:
		_current_state = BattleState.ENEMY_TURN
		# AI行动
		await get_tree().create_timer(0.3).timeout
		_perform_enemy_ai_action(_current_actor)


## 玩家执行攻击
func player_attack(target_index: int = 0) -> void:
	if _current_state != BattleState.PLAYER_TURN:
		return

	_current_state = BattleState.ANIMATING

	var target: CombatUnitData = _get_valid_target(target_index)
	if target == null:
		target = _get_first_alive_enemy()

	if target == null:
		return

	# 普通攻击
	var damage_result := _calculate_attack_damage(_player_unit, target)
	var result := target.take_damage(damage_result.damage)

	action_performed.emit({
		"type": "attack",
		"attacker": _player_unit,
		"target": target,
		"damage": result.damage,
		"is_crit": result.is_crit,
	})

	unit_damaged.emit(target, result.damage, result.is_crit)

	if not target.is_alive():
		unit_died.emit(target)

	await get_tree().create_timer(0.5).timeout
	_process_next_action()


## 玩家使用武功
func player_use_martial(martial_id: String, target_index: int = 0) -> void:
	if _current_state != BattleState.PLAYER_TURN:
		return

	var martial: MartialArtData = _martial_arts_db.get(martial_id)
	if martial == null:
		return

	var level: int = _player_unit.martial_levels.get(martial_id, 1)
	var ip_cost: float = martial.get_inner_power_cost_at_level(level)

	if not _player_unit.use_inner_power(ip_cost):
		action_performed.emit({"type": "failed", "reason": "内力不足"})
		return

	if _player_unit.is_on_cooldown(martial_id):
		action_performed.emit({"type": "failed", "reason": "技能冷却中"})
		return

	_current_state = BattleState.ANIMATING

	# 设置冷却
	if martial.cooldown > 0:
		_player_unit.set_cooldown(martial_id, martial.cooldown)

	var target: CombatUnitData = null
	if martial.is_aoe:
		target = null  # AOE无特定目标
	else:
		target = _get_valid_target(target_index)
		if target == null:
			target = _get_first_alive_enemy()

	# 执行武功效果
	await _execute_martial_art(_player_unit, target, martial, level)

	_process_next_action()


## 玩家防御
func player_defend() -> void:
	if _current_state != BattleState.PLAYER_TURN:
		return

	_current_state = BattleState.ANIMATING
	_player_unit.is_defending = true

	action_performed.emit({
		"type": "defend",
		"unit": _player_unit,
	})

	await get_tree().create_timer(0.3).timeout
	_process_next_action()


## 玩家逃跑
func player_flee() -> void:
	if _current_state != BattleState.PLAYER_TURN:
		return

	# 逃跑成功率基于速度差
	var avg_enemy_speed := 0.0
	var alive_count := 0
	for enemy in _enemy_units:
		if enemy.is_alive():
			avg_enemy_speed += enemy.speed
			alive_count += 1
	if alive_count > 0:
		avg_enemy_speed /= alive_count

	var flee_chance := 0.3 + (_player_unit.speed - avg_enemy_speed) * 0.02
	flee_chance = clamp(flee_chance, 0.1, 0.8)

	if randf() < flee_chance:
		_current_state = BattleState.FLED
		battle_ended.emit(false, {})
	else:
		action_performed.emit({"type": "flee_failed"})
		_current_state = BattleState.ANIMATING
		await get_tree().create_timer(0.3).timeout
		_process_next_action()


## 执行武功
func _execute_martial_art(user: CombatUnitData, target: CombatUnitData, martial: MartialArtData, level: int) -> void:
	var base_damage: float = martial.get_damage_at_level(level)

	# 处理治疗效果
	if "heal" in martial.effects:
		var heal_amount: float = abs(base_damage)
		var healed: float = user.heal(heal_amount)
		action_performed.emit({
			"type": "heal",
			"user": user,
			"amount": healed,
		})
		unit_healed.emit(user, healed)
		await get_tree().create_timer(0.5).timeout
		return

	# 处理恢复内力
	if "restore_ip" in martial.effects:
		var restore_amount: float = 20.0 + level * 5.0
		var restored: float = user.restore_inner_power(restore_amount)
		action_performed.emit({
			"type": "restore_ip",
			"user": user,
			"amount": restored,
		})
		await get_tree().create_timer(0.5).timeout
		return

	# 处理闪避增益
	if "dodge_boost" in martial.effects:
		user.add_effect("dodge_boost", 0.3, martial.effect_duration)
		action_performed.emit({
			"type": "buff",
			"user": user,
			"buff": "dodge_boost",
		})
		await get_tree().create_timer(0.5).timeout
		return

	# 攻击型武功
	if martial.is_aoe:
		# AOE攻击所有敌人
		for enemy in _enemy_units:
			if enemy.is_alive():
				await _deal_martial_damage(user, enemy, martial, base_damage, level)
				await get_tree().create_timer(0.3).timeout
	else:
		if target and target.is_alive():
			await _deal_martial_damage(user, target, martial, base_damage, level)


## 造成武功伤害
func _deal_martial_damage(user: CombatUnitData, target: CombatUnitData, martial: MartialArtData, base_damage: float, level: int) -> void:
	var damage_result := _calculate_martial_damage(user, target, martial, base_damage)
	var result := target.take_damage(damage_result.damage)

	action_performed.emit({
		"type": "martial",
		"attacker": user,
		"target": target,
		"martial": martial.martial_name,
		"damage": result.damage,
		"is_crit": result.is_crit,
	})

	unit_damaged.emit(target, result.damage, result.is_crit)

	# 应用状态效果
	if martial.effects.size() > 0 and randf() < martial.effect_chance:
		var effect_type: String = martial.effects[0]
		var effect_value: float = base_damage * 0.1
		target.add_effect(effect_type, effect_value, martial.effect_duration)
		action_performed.emit({
			"type": "effect_applied",
			"target": target,
			"effect": effect_type,
		})

	if not target.is_alive():
		unit_died.emit(target)


## 计算普通攻击伤害
func _calculate_attack_damage(attacker: CombatUnitData, defender: CombatUnitData) -> Dictionary:
	var damage: float = attacker.attack * (1.0 + randf_range(-0.1, 0.1))

	# 防御减伤
	if defender.is_defending:
		damage *= 0.5

	return {"damage": damage}


## 计算武功伤害
func _calculate_martial_damage(attacker: CombatUnitData, defender: CombatUnitData, martial: MartialArtData, base_damage: float) -> Dictionary:
	var damage: float = base_damage + attacker.attack * 0.5
	damage *= (1.0 + randf_range(-0.15, 0.15))

	# 属性克制
	# TODO: 实现属性克制系统

	# 防御减伤
	if defender.is_defending:
		damage *= 0.5

	return {"damage": damage}


## 敌人AI行动
func _perform_enemy_ai_action(enemy: CombatUnitData) -> void:
	_current_state = BattleState.ANIMATING

	await get_tree().create_timer(0.5).timeout

	# 简单AI：随机选择攻击或武功
	var available_martials: Array[String] = []
	for m_id in enemy.martial_arts:
		if not enemy.is_on_cooldown(m_id):
			var m: MartialArtData = _martial_arts_db.get(m_id)
			if m and enemy.inner_power >= m.get_inner_power_cost_at_level(enemy.martial_levels.get(m_id, 1)):
				available_martials.append(m_id)

	if available_martials.size() > 0 and randf() < 0.4:
		# 使用武功
		var m_id: String = available_martials.pick_random()
		var martial: MartialArtData = _martial_arts_db[m_id]
		var level: int = enemy.martial_levels.get(m_id, 1)
		enemy.use_inner_power(martial.get_inner_power_cost_at_level(level))
		if martial.cooldown > 0:
			enemy.set_cooldown(m_id, martial.cooldown)
		await _execute_martial_art(enemy, _player_unit, martial, level)
	else:
		# 普通攻击
		var damage_result := _calculate_attack_damage(enemy, _player_unit)
		var result := _player_unit.take_damage(damage_result.damage)

		action_performed.emit({
			"type": "attack",
			"attacker": enemy,
			"target": _player_unit,
			"damage": result.damage,
			"is_crit": result.is_crit,
		})

		unit_damaged.emit(_player_unit, result.damage, result.is_crit)

		if not _player_unit.is_alive():
			unit_died.emit(_player_unit)

	await get_tree().create_timer(0.3).timeout
	_process_next_action()


## 检查战斗结束
func _check_battle_end() -> bool:
	# 检查玩家是否死亡
	if not _player_unit.is_alive():
		_current_state = BattleState.DEFEAT
		battle_ended.emit(false, {})
		return true

	# 检查敌人是否全部死亡
	var all_enemies_dead := true
	for enemy in _enemy_units:
		if enemy.is_alive():
			all_enemies_dead = false
			break

	if all_enemies_dead:
		_current_state = BattleState.VICTORY
		var rewards := _calculate_rewards()
		battle_ended.emit(true, rewards)
		return true

	return false


## 计算战斗奖励
func _calculate_rewards() -> Dictionary:
	var exp_reward := 0
	var gold_reward := 0
	var item_rewards: Array[String] = []

	for enemy in _enemy_units:
		exp_reward += enemy.level * 10
		gold_reward += enemy.level * 5

	# 奖励加成
	exp_reward = int(exp_reward * (1.0 + _turn_count * 0.05))
	gold_reward = int(gold_reward * (1.0 + randf() * 0.5))

	return {
		"experience": exp_reward,
		"gold": gold_reward,
		"items": item_rewards,
	}


## 获取有效目标
func _get_valid_target(target_index: int) -> CombatUnitData:
	var alive_enemies: Array[CombatUnitData] = []
	for enemy in _enemy_units:
		if enemy.is_alive():
			alive_enemies.append(enemy)

	if target_index >= 0 and target_index < alive_enemies.size():
		return alive_enemies[target_index]
	return null


## 获取第一个存活的敌人
func _get_first_alive_enemy() -> CombatUnitData:
	for enemy in _enemy_units:
		if enemy.is_alive():
			return enemy
	return null


## 获取武功数据
func get_martial_art(martial_id: String) -> MartialArtData:
	return _martial_arts_db.get(martial_id)


## 获取当前状态
func get_battle_state() -> BattleState:
	return _current_state


## 获取玩家单位
func get_player_unit() -> CombatUnitData:
	return _player_unit


## 获取敌人单位列表
func get_enemy_units() -> Array[CombatUnitData]:
	return _enemy_units


## 是否玩家回合
func is_player_turn() -> bool:
	return _current_state == BattleState.PLAYER_TURN
