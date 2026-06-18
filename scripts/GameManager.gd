# scripts/GameManager.gd
extends Node

# ─────────────────────────────────────────
#  MONEDAS
# ─────────────────────────────────────────
var fichas: float = 0.0
var tokens: int = 0

# ─────────────────────────────────────────
#  PRODUCCIÓN IDLE
# ─────────────────────────────────────────
var fichas_por_segundo: float = 0.0

# Constantes de producción base por nivel de edificio
const PRODUCCION_BASE: float    = 0.2  # mínimo siempre activo
const BONUS_GRADAS: float       = 0.5  # fichas/s que añade cada nivel de Gradas
const BONUS_TIENDA: float       = 0.3  # fichas/s que añade cada nivel de Tienda

# ─────────────────────────────────────────
#  ESTADIO
# ─────────────────────────────────────────
var gradas_nivel: int = 1
var tienda_nivel: int = 1

const COSTE_BASE_GRADAS: int = 50  # coste nivel 1→2 (se multiplica por nivel)
const COSTE_BASE_TIENDA: int = 40

# ─────────────────────────────────────────
#  EQUIPO Y LIGA
# ─────────────────────────────────────────
var overall_equipo: int = 50
var division: int = 5          # 5 = barrio, 1 = élite
var temporada: int = 1
var jornada_actual: int = 0
var puntos: int = 0
var partidos_ganados: int = 0
var partidos_empatados: int = 0
var partidos_perdidos: int = 0
var goles_favor: int = 0
var goles_contra: int = 0

# ─────────────────────────────────────────
#  SEÑALES (avisan a la UI cuando algo cambia)
# ─────────────────────────────────────────
signal fichas_actualizadas(cantidad: float)
signal produccion_actualizada(fps: float)
signal estadio_mejorado(edificio: String, nivel: int)


# ─────────────────────────────────────────
#  ARRANQUE
# ─────────────────────────────────────────
func _ready() -> void:
	recalcular_produccion()
	_iniciar_idle_timer()


# Calcula cuántas fichas produce el estadio por segundo
func recalcular_produccion() -> void:
	fichas_por_segundo = (
		PRODUCCION_BASE
		+ gradas_nivel * BONUS_GRADAS
		+ tienda_nivel * BONUS_TIENDA
	)
	emit_signal("produccion_actualizada", fichas_por_segundo)


# ─────────────────────────────────────────
#  IDLE TIMER (corazón del juego idle)
# ─────────────────────────────────────────
func _iniciar_idle_timer() -> void:
	var timer := Timer.new()
	timer.name = "IdleTimer"
	timer.wait_time = 1.0   # cada segundo
	timer.autostart = true
	timer.timeout.connect(_on_idle_tick)
	add_child(timer)


func _on_idle_tick() -> void:
	añadir_fichas(fichas_por_segundo)


# ─────────────────────────────────────────
#  OPERACIONES DE ECONOMÍA
# ─────────────────────────────────────────
func añadir_fichas(cantidad: float) -> void:
	fichas += cantidad
	emit_signal("fichas_actualizadas", fichas)


# Devuelve true si había suficientes fichas, false si no
func gastar_fichas(cantidad: float) -> bool:
	if fichas >= cantidad:
		fichas -= cantidad
		emit_signal("fichas_actualizadas", fichas)
		return true
	return false


# ─────────────────────────────────────────
#  MEJORAS DE ESTADIO
# ─────────────────────────────────────────
func coste_gradas() -> int:
	return gradas_nivel * COSTE_BASE_GRADAS

func coste_tienda() -> int:
	return tienda_nivel * COSTE_BASE_TIENDA

func mejorar_gradas() -> bool:
	if gastar_fichas(coste_gradas()):
		gradas_nivel += 1
		recalcular_produccion()
		emit_signal("estadio_mejorado", "Gradas", gradas_nivel)
		return true
	return false

func mejorar_tienda() -> bool:
	if gastar_fichas(coste_tienda()):
		tienda_nivel += 1
		recalcular_produccion()
		emit_signal("estadio_mejorado", "Tienda", tienda_nivel)
		return true
	return false
