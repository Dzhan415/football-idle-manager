# scripts/EstadioTab.gd
extends MarginContainer

@onready var gradas_titulo: Label  = $VBoxContainer/GradasPanel/GradasTituloLabel
@onready var gradas_info: Label    = $VBoxContainer/GradasPanel/GradasInfoLabel
@onready var gradas_btn: Button    = $VBoxContainer/GradasPanel/GradasButton
@onready var tienda_titulo: Label  = $VBoxContainer/TiendaPanel/TiendaTituloLabel
@onready var tienda_info: Label    = $VBoxContainer/TiendaPanel/TiendaInfoLabel
@onready var tienda_btn: Button    = $VBoxContainer/TiendaPanel/TiendaButton


func _ready() -> void:
	gradas_btn.pressed.connect(_on_gradas_pressed)
	tienda_btn.pressed.connect(_on_tienda_pressed)
	GameManager.fichas_actualizadas.connect(_on_fichas_actualizadas)
	GameManager.estadio_mejorado.connect(_on_estadio_mejorado)
	_actualizar_ui()


func _on_gradas_pressed() -> void:
	GameManager.mejorar_gradas()


func _on_tienda_pressed() -> void:
	GameManager.mejorar_tienda()


func _on_fichas_actualizadas(_cantidad: float) -> void:
	_actualizar_botones()


func _on_estadio_mejorado(_edificio: String, _nivel: int) -> void:
	_actualizar_ui()


func _actualizar_ui() -> void:
	gradas_titulo.text = "🏟️ Gradas — Nivel %d" % GameManager.gradas_nivel
	gradas_info.text   = "+%.1f/s | Coste: %d" % [
		GameManager.gradas_nivel * GameManager.BONUS_GRADAS,
		GameManager.coste_gradas()
	]
	tienda_titulo.text = "🏪 Tienda — Nivel %d" % GameManager.tienda_nivel
	tienda_info.text   = "+%.1f/s | Coste: %d" % [
		GameManager.tienda_nivel * GameManager.BONUS_TIENDA,
		GameManager.coste_tienda()
	]
	_actualizar_botones()


# Bloquea los botones si no hay fichas suficientes
func _actualizar_botones() -> void:
	gradas_btn.disabled = GameManager.fichas < GameManager.coste_gradas()
	tienda_btn.disabled = GameManager.fichas < GameManager.coste_tienda()
