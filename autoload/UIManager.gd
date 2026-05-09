extends CanvasLayer

## UI管理器
## 管理所有UI面板的栈式显示/隐藏，处理UI层级关系

const UI_SCENE_PATH := "res://scenes/ui/"

var _ui_stack: Array[Node] = []
var _ui_cache: Dictionary = {}

## UI层级定义
enum UILayer {
	BACKGROUND = 0,    ## 背景层
	MAIN = 1,          ## 主界面层
	PANEL = 2,         ## 面板层
	POPUP = 3,         ## 弹出层
	TIPS = 4,          ## 提示层
	TOP = 5,           ## 最顶层（遮罩等）
}

var _layers: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_create_layers()


## 创建UI层级节点
func _create_layers() -> void:
	var layer_names := ["BackgroundLayer", "MainLayer", "PanelLayer", "PopupLayer", "TipsLayer", "TopLayer"]
	for i in range(layer_names.size()):
		var layer: CanvasLayer = CanvasLayer.new()
		layer.name = layer_names[i]
		layer.layer = 100 + i * 10
		add_child(layer)
		_layers[i] = layer


## 打开UI（通过注册名称）
func open_ui(ui_name: String, data: Dictionary = {}) -> Node:
	if _ui_cache.has(ui_name):
		var ui: Node = _ui_cache[ui_name]
		_show_ui(ui, data)
		return ui

	var ui_scene_path: String = UI_SCENE_PATH + ui_name + ".tscn"
	if not ResourceLoader.exists(ui_scene_path):
		push_error("UIManager: UI场景不存在: " + ui_scene_path)
		return null

	var scene: PackedScene = load(ui_scene_path)
	if scene == null:
		push_error("UIManager: UI场景加载失败: " + ui_scene_path)
		return null
	
	var ui := scene.instantiate()
	_ui_cache[ui_name] = ui
	
	var layer_index: int = ui.get_meta("ui_layer", UILayer.PANEL) if ui.has_meta("ui_layer") else UILayer.PANEL
	_layers[layer_index].add_child(ui)
	
	_show_ui(ui, data)
	EventBus.ui_opened.emit(ui_name)
	return ui


## 关闭UI
func close_ui(ui_name: String) -> void:
	if not _ui_cache.has(ui_name):
		return

	var ui: Node = _ui_cache[ui_name]
	ui.hide()
	_ui_stack.erase(ui)
	EventBus.ui_closed.emit(ui_name)


## 关闭最上层UI
func close_top_ui() -> void:
	if _ui_stack.is_empty():
		return
	
	var top_ui: Node = _ui_stack.pop_back()
	top_ui.hide()
	EventBus.ui_closed.emit(top_ui.name)


## 关闭所有UI
func close_all_ui() -> void:
	while not _ui_stack.is_empty():
		var ui: Node = _ui_stack.pop_back()
		ui.hide()
		EventBus.ui_closed.emit(ui.name)


## 检查UI是否打开
func is_ui_open(ui_name: String) -> bool:
	if not _ui_cache.has(ui_name):
		return false
	return (_ui_cache[ui_name] as Node).visible


## 清除UI缓存
func clear_ui_cache() -> void:
	for ui in _ui_cache.values():
		if is_instance_valid(ui):
			ui.queue_free()
	_ui_cache.clear()
	_ui_stack.clear()


func _show_ui(ui: Node, data: Dictionary) -> void:
	if ui.has_method("on_open"):
		ui.on_open(data)
	ui.show()
	if ui not in _ui_stack:
		_ui_stack.append(ui)
