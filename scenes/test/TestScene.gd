extends Control

func _ready():
	print("TestScene loaded successfully")

func _on_quit():
	get_tree().quit()
