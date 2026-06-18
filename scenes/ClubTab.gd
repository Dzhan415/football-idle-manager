# scripts/ClubTab.gd
extends MarginContainer

@onready var click_button: Button = $VBoxContainer/ClickButton

func _ready() -> void:
	click_button.pressed.connect(_on_click_button_pressed)

func _on_click_button_pressed() -> void:
	GameManager.añadir_fichas(1.0)
