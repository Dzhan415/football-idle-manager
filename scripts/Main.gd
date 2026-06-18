extends Node
@onready var fichas_label: Label = $CanvasLayer/UI/TopBar/HBoxContainer/FichasLabel
@onready var fps_label: Label    = $CanvasLayer/UI/TopBar/HBoxContainer/FpsLabel

func _ready() -> void:
	GameManager.fichas_actualizadas.connect(_on_fichas_actualizadas)
	GameManager.produccion_actualizada.connect(_on_produccion_actualizada)
	_on_fichas_actualizadas(GameManager.fichas)
	_on_produccion_actualizada(GameManager.fichas_por_segundo)

func _on_fichas_actualizadas(cantidad: float) -> void:
	fichas_label.text = "💵 " + _fmt(cantidad)

func _on_produccion_actualizada(fps: float) -> void:
	fps_label.text = "+%.2f/s" % fps

func _fmt(n: float) -> String:
	if n >= 1_000_000.0:
		return "%.1fM" % (n / 1_000_000.0)
	elif n >= 1_000.0:
		return "%.1fK" % (n / 1_000.0)
	else:
		return str(int(n))
