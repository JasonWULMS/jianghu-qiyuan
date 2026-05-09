extends Node

## 全局事件总线
## 负责模块间的解耦通信，所有信号集中在此定义

## ============ 游戏生命周期信号 ============

## 游戏启动完成
signal game_started()
## 游戏暂停
signal game_paused()
## 游戏恢复
signal game_resumed()
## 游戏结束
signal game_over()

## ============ 场景管理信号 ============

## 场景即将切换
signal scene_changing(from_scene: String, to_scene: String)
## 场景切换完成
signal scene_changed(scene_name: String)
## 场景加载进度
signal scene_loading_progress(progress: float)

## ============ UI事件信号 ============

## UI面板打开
signal ui_opened(ui_name: String)
## UI面板关闭
signal ui_closed(ui_name: String)

## ============ 玩家数据信号 ============

## 玩家数据加载完成
signal player_data_loaded(data: Dictionary)
## 玩家数据更新
signal player_data_updated(data: Dictionary)
## 玩家等级提升
signal player_level_up(new_level: int)
## 属性变化
signal player_stat_changed(stat_name: String, old_value: float, new_value: float)

## ============ 游戏系统信号 ============

## 显示提示消息
signal show_message(text: String, duration: float)
## 显示对话
signal show_dialog(dialog_data: Dictionary)
## 加载存档
signal save_loaded(save_data: Dictionary)
## 保存游戏
signal game_saved(slot_index: int)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
