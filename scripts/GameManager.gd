extends Node

# ─────────────────────────────────────────
#  MONEDAS
# ─────────────────────────────────────────
var fichas: float = 0.0
var tokens: int = 0
var offline_fichas_pendientes: float = 0.0   # ← NUEVO
var offline_segundos_pendientes: int = 0     # ← NUEVO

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
#  RIVALES IA
# ─────────────────────────────────────────
var rivales: Array = [
	{"nombre": "FC Vecindario",   "overall": 48, "puntos": 0},
	{"nombre": "Atlético Barrio", "overall": 50, "puntos": 0},
	{"nombre": "Deportivo Local", "overall": 52, "puntos": 0},
	{"nombre": "UD Periferia",    "overall": 47, "puntos": 0},
	{"nombre": "Racing Suburbio", "overall": 53, "puntos": 0},
]

# ─────────────────────────────────────────
#  SEÑALES (avisan a la UI cuando algo cambia)
# ─────────────────────────────────────────
signal partido_jugado(resultado: Dictionary)
signal fichas_actualizadas(cantidad: float)
signal produccion_actualizada(fps: float)
signal estadio_mejorado(edificio: String, nivel: int)
signal offline_earnings_recibidas(fichas_ganadas: float, segundos: int)  # ← NUEVA


# ─────────────────────────────────────────
#  ARRANQUE
# ─────────────────────────────────────────
func _ready() -> void:
	cargar()                  # ← carga la partida al arrancar
	recalcular_produccion()
	_iniciar_idle_timer()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		guardar()             # ← guarda al cerrar la ventana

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
	timer.wait_time = 1.0
	timer.autostart = true
	timer.timeout.connect(_on_idle_tick)
	add_child(timer)

	# Autosave cada 30 segundos
	var autosave_timer := Timer.new()
	autosave_timer.name = "AutosaveTimer"
	autosave_timer.wait_time = 30.0
	autosave_timer.autostart = true
	autosave_timer.timeout.connect(guardar)
	add_child(autosave_timer)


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

# ─────────────────────────────────────────
#  SIMULACIÓN DE PARTIDOS
# ─────────────────────────────────────────
func simular_partido() -> Dictionary:
	if jornada_actual >= rivales.size():
		return {"error": "temporada_terminada"}

	var rival = rivales[jornada_actual]

	var diferencia = overall_equipo - rival["overall"]
	var prob_victoria = 0.45 + diferencia * 0.01
	prob_victoria = clamp(prob_victoria, 0.1, 0.9)

	var tirada = randf()
	var resultado_texto: String
	var goles_local = randi_range(0, 3)
	var goles_visitante = randi_range(0, 3)

	if tirada < prob_victoria:
		goles_local = randi_range(1, 4)
		goles_visitante = randi_range(0, goles_local - 1)
		puntos += 3
		partidos_ganados += 1
		resultado_texto = "victoria"
	elif tirada < prob_victoria + 0.2:
		goles_local = randi_range(0, 3)
		goles_visitante = goles_local
		puntos += 1
		partidos_empatados += 1
		resultado_texto = "empate"
		rival["puntos"] += 1
	else:
		goles_visitante = randi_range(1, 4)
		goles_local = randi_range(0, goles_visitante - 1)
		partidos_perdidos += 1
		resultado_texto = "derrota"
		rival["puntos"] += 3

	goles_favor += goles_local
	goles_contra += goles_visitante
	jornada_actual += 1

	var recompensa = 10
	if resultado_texto == "victoria":
		recompensa = 30
	elif resultado_texto == "empate":
		recompensa = 15
	añadir_fichas(recompensa)

	var resultado = {
		"rival": rival["nombre"],
		"goles_local": goles_local,
		"goles_visitante": goles_visitante,
		"resultado": resultado_texto,
		"recompensa": recompensa,
		"jornada": jornada_actual
	}

	emit_signal("partido_jugado", resultado)
	return resultado


func get_clasificacion() -> Array:
	var tabla = []
	tabla.append({
		"nombre": "⭐ Tu Equipo",
		"puntos": puntos,
		"pg": partidos_ganados,
		"pe": partidos_empatados,
		"pp": partidos_perdidos,
		"gf": goles_favor,
		"gc": goles_contra
	})
	for r in rivales:
		tabla.append({
			"nombre": r["nombre"],
			"puntos": r["puntos"],
			"pg": 0, "pe": 0, "pp": 0,
			"gf": 0, "gc": 0
		})
	tabla.sort_custom(func(a, b): return a["puntos"] > b["puntos"])
	return tabla

# ─────────────────────────────────────────
#  GUARDADO Y CARGA
# ─────────────────────────────────────────
const RUTA_GUARDADO = "user://savegame.json"

func guardar() -> void:
	var datos = {
		"fichas": fichas,
		"tokens": tokens,
		"gradas_nivel": gradas_nivel,
		"tienda_nivel": tienda_nivel,
		"overall_equipo": overall_equipo,
		"division": division,
		"temporada": temporada,
		"jornada_actual": jornada_actual,
		"puntos": puntos,
		"partidos_ganados": partidos_ganados,
		"partidos_empatados": partidos_empatados,
		"partidos_perdidos": partidos_perdidos,
		"goles_favor": goles_favor,
		"goles_contra": goles_contra,
		"rivales": rivales,
		"tiempo_cierre": Time.get_unix_time_from_system()  # ← NUEVO
	}
	var archivo = FileAccess.open(RUTA_GUARDADO, FileAccess.WRITE)
	archivo.store_string(JSON.stringify(datos))
	archivo.close()


func cargar() -> void:
	if not FileAccess.file_exists(RUTA_GUARDADO):
		return  # primera vez que se abre el juego, no hay nada que cargar

	var archivo = FileAccess.open(RUTA_GUARDADO, FileAccess.READ)
	var texto = archivo.get_as_text()
	archivo.close()

	var datos = JSON.parse_string(texto)
	if datos == null:
		return  # archivo corrupto, empezamos de cero

	fichas             = datos.get("fichas", 0.0)
	tokens             = datos.get("tokens", 0)
	gradas_nivel       = datos.get("gradas_nivel", 1)
	tienda_nivel       = datos.get("tienda_nivel", 1)
	overall_equipo     = datos.get("overall_equipo", 50)
	division           = datos.get("division", 5)
	temporada          = datos.get("temporada", 1)
	jornada_actual     = datos.get("jornada_actual", 0)
	puntos             = datos.get("puntos", 0)
	partidos_ganados   = datos.get("partidos_ganados", 0)
	partidos_empatados = datos.get("partidos_empatados", 0)
	partidos_perdidos  = datos.get("partidos_perdidos", 0)
	goles_favor        = datos.get("goles_favor", 0)
	goles_contra       = datos.get("goles_contra", 0)
	rivales            = datos.get("rivales", rivales)

	# ── Offline earnings ──────────────────────────────────────────── ← NUEVO
	var tiempo_cierre: float = datos.get("tiempo_cierre", 0.0)
	if tiempo_cierre > 0:
		var ahora: float = Time.get_unix_time_from_system()
		var segundos_offline: int = int(ahora - tiempo_cierre)

		# Cap de 8 horas para no romper el balance
		const MAX_OFFLINE_SEGUNDOS: int = 8 * 3600
		segundos_offline = min(segundos_offline, MAX_OFFLINE_SEGUNDOS)

		if segundos_offline > 60:  # solo si estuvo cerrado más de 1 minuto
			recalcular_produccion()  # aseguramos que fps es correcto antes de calcular
			var fichas_offline: float = fichas_por_segundo * segundos_offline
			añadir_fichas(fichas_offline)
			offline_fichas_pendientes = fichas_offline        # ← NUEVO
			offline_segundos_pendientes = segundos_offline    # ← NUEVO
			emit_signal("offline_earnings_recibidas", fichas_offline, segundos_offline)
