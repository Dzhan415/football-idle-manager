# scripts/Main.gd
extends Node

@onready var fichas_label: Label  = $CanvasLayer/UI/TopBar/HBoxContainer/FichasLabel
@onready var fps_label: Label     = $CanvasLayer/UI/TopBar/HBoxContainer/FpsLabel
@onready var tokens_label: Label  = $CanvasLayer/UI/TopBar/HBoxContainer/TokensLabel  # NUEVO

func _ready() -> void:
	GameManager.fichas_actualizadas.connect(_on_fichas_actualizadas)
	GameManager.produccion_actualizada.connect(_on_produccion_actualizada)
	GameManager.tokens_actualizados.connect(_on_tokens_actualizados)  # NUEVO
	_on_fichas_actualizadas(GameManager.fichas)
	_on_produccion_actualizada(GameManager.fichas_por_segundo)
	_on_tokens_actualizados(GameManager.tokens)  # NUEVO: inicializa el contador
	_mostrar_offline_earnings()
	fps_label.add_theme_color_override("font_color", Color("#F4C430"))

func _on_fichas_actualizadas(cantidad: float) -> void:
	fichas_label.text = "💵 " + _fmt(cantidad)  # CAMBIO: añade emoji billete

func _on_produccion_actualizada(fps: float) -> void:
	fps_label.text = "+%.2f/s" % fps

func _on_tokens_actualizados(cantidad: int) -> void:  # NUEVO
	tokens_label.text = str(cantidad)

# ── Offline earnings popup ────────────────────────────────────────────────────
func _mostrar_offline_earnings() -> void:
	if GameManager.offline_fichas_pendientes <= 0:
		return

	var fichas   = GameManager.offline_fichas_pendientes
	var segundos = GameManager.offline_segundos_pendientes

	var tiempo_texto: String
	if segundos >= 3600:
		tiempo_texto = "%dh %dm" % [segundos / 3600, (segundos % 3600) / 60]
	else:
		tiempo_texto = "%d min" % (segundos / 60)

	var dialog := AcceptDialog.new()
	dialog.title       = "¡Bienvenido de vuelta!"
	dialog.dialog_text = "⏱ Estuviste fuera %s\n💵 Ganaste %s fichas" % [tiempo_texto, _fmt(fichas)]  # CAMBIO: añade 💵
	add_child(dialog)
	dialog.popup_centered()

	GameManager.offline_fichas_pendientes   = 0.0
	GameManager.offline_segundos_pendientes = 0

# ── Formato de números ────────────────────────────────────────────────────────
func _fmt(n: float) -> String:
	if n >= 1_000_000.0:
		return "%.1fM" % (n / 1_000_000.0)
	elif n >= 1_000.0:
		return "%.1fK" % (n / 1_000.0)
	else:
		return str(int(n))
