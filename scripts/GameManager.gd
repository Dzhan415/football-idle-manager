# scripts/GameManager.gd
extends Node

# ─────────────────────────────────────────
#  MONEDAS
# ─────────────────────────────────────────
var fichas: float = 0.0
var tokens: int = 0
var offline_fichas_pendientes: float = 0.0
var offline_segundos_pendientes: int = 0

# ─────────────────────────────────────────
#  PRODUCCIÓN IDLE
# ─────────────────────────────────────────
var fichas_por_segundo: float = 0.0

const PRODUCCION_BASE: float = 0.2
const BONUS_GRADAS: float    = 0.5
const BONUS_TIENDA: float    = 0.3

# ─────────────────────────────────────────
#  ESTADIO
# ─────────────────────────────────────────
var gradas_nivel: int = 1
var tienda_nivel: int = 1

const COSTE_BASE_GRADAS: int = 50
const COSTE_BASE_TIENDA: int = 40

# ─────────────────────────────────────────
#  EQUIPO Y LIGA
# ─────────────────────────────────────────
var overall_equipo: int = 45
var nivel_division: int = 1   # 1 = Div5·III ... 15 = Div1·I
var temporada: int = 1
var jornada_actual: int = 0
var puntos: int = 0
var partidos_ganados: int = 0
var partidos_empatados: int = 0
var partidos_perdidos: int = 0
var goles_favor: int = 0
var goles_contra: int = 0

# ─────────────────────────────────────────
#  CONFIGURACIÓN DE DIVISIONES
#  Cada entrada: { equipos, ovr_min, ovr_max }
#  El índice 0 = nivel 1 (Div5·III), índice 14 = nivel 15 (Div1·I)
# ─────────────────────────────────────────
const CONFIG_DIVISIONES: Array = [
	{"equipos":  6, "ovr_min": 48, "ovr_max": 52},  # Div5·III
	{"equipos":  6, "ovr_min": 51, "ovr_max": 55},  # Div5·II
	{"equipos":  6, "ovr_min": 54, "ovr_max": 58},  # Div5·I
	{"equipos":  8, "ovr_min": 57, "ovr_max": 61},  # Div4·III
	{"equipos":  8, "ovr_min": 60, "ovr_max": 64},  # Div4·II
	{"equipos":  8, "ovr_min": 63, "ovr_max": 67},  # Div4·I
	{"equipos": 10, "ovr_min": 66, "ovr_max": 70},  # Div3·III
	{"equipos": 10, "ovr_min": 69, "ovr_max": 73},  # Div3·II
	{"equipos": 10, "ovr_min": 72, "ovr_max": 76},  # Div3·I
	{"equipos": 12, "ovr_min": 75, "ovr_max": 79},  # Div2·III
	{"equipos": 12, "ovr_min": 78, "ovr_max": 82},  # Div2·II
	{"equipos": 12, "ovr_min": 81, "ovr_max": 85},  # Div2·I
	{"equipos": 14, "ovr_min": 84, "ovr_max": 88},  # Div1·III
	{"equipos": 14, "ovr_min": 87, "ovr_max": 91},  # Div1·II
	{"equipos": 14, "ovr_min": 90, "ovr_max": 95},  # Div1·I
]

# Pool de 35 clubes para generar rivales sin repetición
const POOL_NOMBRES_CLUBES: Array = [
	"FC Vecindario",    "Atlético Barrio",   "Deportivo Local",  "UD Periferia",
	"Racing Suburbio",  "Real Alameda",      "CF Montaña",       "Sporting Ribera",
	"CD Vallejo",       "FC Estrella",       "Atlético Norte",   "Deportivo Sur",
	"UD Poniente",      "Racing Levante",    "CF Tramontana",    "Real Fortuna",
	"Sporting Colinas", "CD Esperanza",      "FC Progreso",      "UD Victoria",
	"Atlético Cumbre",  "Deportivo Roca",    "Racing Praderas",  "CF Torrente",
	"Real Campiña",     "Sporting Nobleza",  "CD Horizonte",     "FC Vanguardia",
	"UD Cenit",         "Racing Altamira",   "CF Primavera",     "Real Veredas",
	"Deportivo Cisne",  "FC Hidalgo",        "UD Serrano"
]

# ─────────────────────────────────────────
#  RIVALES IA (se generan dinámicamente)
# ─────────────────────────────────────────
var rivales: Array = []

# ─────────────────────────────────────────
#  MERCADO DE JUGADORES
# ─────────────────────────────────────────
var mercado_jugadores: Array = []
var tiempo_ultima_rotacion: float = 0.0

const JUGADORES_EN_MERCADO: int      = 3
const ROTACION_MERCADO_SEGUNDOS: int = 8 * 3600

const NOMBRES_JUGADORES: Array = [
	"Ramos", "García", "López", "Martínez", "Fernández",
	"González", "Sánchez", "Pérez", "Díaz", "Torres",
	"Jiménez", "Moreno", "Muñoz", "Álvarez", "Romero",
	"Alonso", "Gutiérrez", "Navarro", "Serrano", "Molina",
	"Castro", "Ortega", "Delgado", "Vega", "Rubio"
]

# ─────────────────────────────────────────
#  SEÑALES
# ─────────────────────────────────────────
signal partido_jugado(resultado: Dictionary)
signal fichas_actualizadas(cantidad: float)
signal produccion_actualizada(fps: float)
signal estadio_mejorado(edificio: String, nivel: int)
signal offline_earnings_recibidas(fichas_ganadas: float, segundos: int)
signal mercado_actualizado
signal overall_actualizado(nuevo_overall: int)
signal temporada_finalizada(posicion: int, total: int)  # NUEVO


# ─────────────────────────────────────────
#  ARRANQUE
# ─────────────────────────────────────────
func _ready() -> void:
	cargar()
	if rivales.is_empty():
		_generar_rivales()   # primera vez o save sin rivales
	recalcular_produccion()
	_iniciar_idle_timer()
	_verificar_rotacion_mercado()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		guardar()


func recalcular_produccion() -> void:
	fichas_por_segundo = (
		PRODUCCION_BASE
		+ gradas_nivel * BONUS_GRADAS
		+ tienda_nivel * BONUS_TIENDA
	)
	emit_signal("produccion_actualizada", fichas_por_segundo)


# ─────────────────────────────────────────
#  IDLE TIMER
# ─────────────────────────────────────────
func _iniciar_idle_timer() -> void:
	var timer := Timer.new()
	timer.name = "IdleTimer"
	timer.wait_time = 1.0
	timer.autostart = true
	timer.timeout.connect(_on_idle_tick)
	add_child(timer)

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
#  DIVISIONES
# ─────────────────────────────────────────

# Convierte nivel_division (1-15) a texto legible: "División 5·III"
func get_nombre_division() -> String:
	var div_num: int = 5 - ((nivel_division - 1) / 3)
	var sub_idx: int = (nivel_division - 1) % 3
	var sub_nombres: Array = ["III", "II", "I"]
	return "División %d·%s" % [div_num, sub_nombres[sub_idx]]

# Genera rivales nuevos según el nivel_division actual
func _generar_rivales() -> void:
	var config = CONFIG_DIVISIONES[nivel_division - 1]
	var num_rivales: int = config["equipos"] - 1
	var ovr_min: int     = config["ovr_min"]
	var ovr_max: int     = config["ovr_max"]

	# Nombres sin repetición: mezclamos el pool y cogemos los primeros N
	var nombres: Array = POOL_NOMBRES_CLUBES.duplicate()
	nombres.shuffle()

	rivales.clear()
	for i in num_rivales:
		rivales.append({
			"nombre":  nombres[i],
			"overall": randi_range(ovr_min, ovr_max),
			"puntos":  0, "pg": 0, "pe": 0, "pp": 0, "gf": 0, "gc": 0
		})

# Llamado al terminar la última jornada: calcula posición y sube/baja
func _calcular_fin_temporada() -> void:
	var clasificacion = get_clasificacion()
	var posicion: int = 1
	for i in clasificacion.size():
		if "Tu Equipo" in clasificacion[i]["nombre"]:
			posicion = i + 1
			break

	var total: int = clasificacion.size()

	if posicion == 1 and nivel_division < 15:
		nivel_division += 1   # ascenso
	elif posicion == total and nivel_division > 1:
		nivel_division -= 1   # descenso

	emit_signal("temporada_finalizada", posicion, total)

# Resetea la temporada y genera rivales nuevos para la división actual
func nueva_temporada() -> void:
	jornada_actual     = 0
	puntos             = 0
	partidos_ganados   = 0
	partidos_empatados = 0
	partidos_perdidos  = 0
	goles_favor        = 0
	goles_contra       = 0
	temporada          += 1
	_generar_rivales()
	guardar()


# ─────────────────────────────────────────
#  MERCADO DE JUGADORES
# ─────────────────────────────────────────
func _verificar_rotacion_mercado() -> void:
	var ahora: float = Time.get_unix_time_from_system()
	var transcurrido: float = ahora - tiempo_ultima_rotacion
	if tiempo_ultima_rotacion == 0.0 or transcurrido >= ROTACION_MERCADO_SEGUNDOS:
		generar_mercado()

func generar_mercado() -> void:
	mercado_jugadores.clear()
	for i in JUGADORES_EN_MERCADO:
		var overall_jugador: int = randi_range(
			max(30, overall_equipo - 2),
			overall_equipo + 3   # cap reducido a +3 para progresión más lenta
		)
		var diferencia: int = max(0, overall_jugador - overall_equipo)
		var precio: int = 50 + diferencia * 25

		mercado_jugadores.append({
			"nombre":  NOMBRES_JUGADORES[randi_range(0, NOMBRES_JUGADORES.size() - 1)],
			"overall": overall_jugador,
			"precio":  precio
		})

	tiempo_ultima_rotacion = Time.get_unix_time_from_system()
	emit_signal("mercado_actualizado")

func fichar_jugador(indice: int) -> bool:
	if indice >= mercado_jugadores.size():
		return false
	var jugador = mercado_jugadores[indice]
	if not gastar_fichas(jugador["precio"]):
		return false

	# Mejora más lenta: /5 en vez de /3
	var mejora: int = max(1, int((jugador["overall"] - overall_equipo) / 5.0))
	overall_equipo = min(99, overall_equipo + mejora)

	mercado_jugadores.remove_at(indice)
	emit_signal("mercado_actualizado")
	emit_signal("overall_actualizado", overall_equipo)
	return true

func segundos_para_rotacion() -> int:
	var ahora: float = Time.get_unix_time_from_system()
	var transcurrido: float = ahora - tiempo_ultima_rotacion
	return max(0, int(ROTACION_MERCADO_SEGUNDOS - transcurrido))


# ─────────────────────────────────────────
#  SIMULACIÓN DE PARTIDOS
# ─────────────────────────────────────────
func simular_partido() -> Dictionary:
	if jornada_actual >= rivales.size():
		return {"error": "temporada_terminada"}

	var rival = rivales[jornada_actual]

	var diferencia    = overall_equipo - rival["overall"]
	var prob_victoria = clamp(0.45 + diferencia * 0.01, 0.1, 0.9)
	var tirada        = randf()
	var resultado_texto: String
	var goles_local: int
	var goles_visitante: int

	if tirada < prob_victoria:
		goles_local      = randi_range(1, 4)
		goles_visitante  = randi_range(0, goles_local - 1)
		puntos           += 3
		partidos_ganados += 1
		resultado_texto  = "victoria"
		rival["pp"]      += 1
	elif tirada < prob_victoria + 0.2:
		goles_local        = randi_range(0, 3)
		goles_visitante    = goles_local
		puntos             += 1
		partidos_empatados += 1
		resultado_texto    = "empate"
		rival["puntos"]    += 1
		rival["pe"]        += 1
	else:
		goles_visitante   = randi_range(1, 4)
		goles_local       = randi_range(0, goles_visitante - 1)
		partidos_perdidos += 1
		resultado_texto   = "derrota"
		rival["puntos"]   += 3
		rival["pg"]       += 1

	rival["gf"] += goles_visitante
	rival["gc"] += goles_local
	goles_favor  += goles_local
	goles_contra += goles_visitante

	simular_jornada_rivales(jornada_actual)
	jornada_actual += 1

	# ¿Fue la última jornada? → calcular fin de temporada
	if jornada_actual >= rivales.size():
		_calcular_fin_temporada()

	var recompensa = 10
	if resultado_texto == "victoria":
		recompensa = 30
	elif resultado_texto == "empate":
		recompensa = 15
	añadir_fichas(recompensa)

	var resultado = {
		"rival":           rival["nombre"],
		"goles_local":     goles_local,
		"goles_visitante": goles_visitante,
		"resultado":       resultado_texto,
		"recompensa":      recompensa,
		"jornada":         jornada_actual
	}

	emit_signal("partido_jugado", resultado)
	return resultado


func simular_jornada_rivales(indice_rival_jugador: int) -> void:
	var disponibles: Array = []
	for i in range(rivales.size()):
		if i != indice_rival_jugador:
			disponibles.append(i)
	disponibles.shuffle()
	for i in range(0, disponibles.size() - 1, 2):
		_simular_partido_rival(disponibles[i], disponibles[i + 1])


func _simular_partido_rival(idx_local: int, idx_visitante: int) -> void:
	var local     = rivales[idx_local]
	var visitante = rivales[idx_visitante]

	var dif           = local["overall"] - visitante["overall"]
	var prob_victoria = clamp(0.45 + dif * 0.01, 0.1, 0.9)
	var tirada        = randf()
	var goles_local: int
	var goles_visitante: int

	if tirada < prob_victoria:
		goles_local     = randi_range(1, 4)
		goles_visitante = randi_range(0, goles_local - 1)
		local["puntos"] += 3
		local["pg"]     += 1
		visitante["pp"] += 1
	elif tirada < prob_victoria + 0.2:
		goles_local         = randi_range(0, 3)
		goles_visitante     = goles_local
		local["puntos"]     += 1
		visitante["puntos"] += 1
		local["pe"]         += 1
		visitante["pe"]     += 1
	else:
		goles_visitante     = randi_range(1, 4)
		goles_local         = randi_range(0, goles_visitante - 1)
		visitante["puntos"] += 3
		visitante["pg"]     += 1
		local["pp"]         += 1

	local["gf"]     += goles_local
	local["gc"]     += goles_visitante
	visitante["gf"] += goles_visitante
	visitante["gc"] += goles_local


func get_clasificacion() -> Array:
	var tabla = []
	tabla.append({
		"nombre": "⭐ Tu Equipo",
		"puntos": puntos,
		"pg":     partidos_ganados,
		"pe":     partidos_empatados,
		"pp":     partidos_perdidos,
		"gf":     goles_favor,
		"gc":     goles_contra
	})
	for r in rivales:
		tabla.append({
			"nombre": r["nombre"],
			"puntos": r["puntos"],
			"pg":     r["pg"],
			"pe":     r["pe"],
			"pp":     r["pp"],
			"gf":     r["gf"],
			"gc":     r["gc"]
		})
	tabla.sort_custom(func(a, b): return a["puntos"] > b["puntos"])
	return tabla


# ─────────────────────────────────────────
#  GUARDADO Y CARGA
# ─────────────────────────────────────────
const RUTA_GUARDADO = "user://savegame.json"

func guardar() -> void:
	var datos = {
		"fichas":                 fichas,
		"tokens":                 tokens,
		"gradas_nivel":           gradas_nivel,
		"tienda_nivel":           tienda_nivel,
		"overall_equipo":         overall_equipo,
		"nivel_division":         nivel_division,
		"temporada":              temporada,
		"jornada_actual":         jornada_actual,
		"puntos":                 puntos,
		"partidos_ganados":       partidos_ganados,
		"partidos_empatados":     partidos_empatados,
		"partidos_perdidos":      partidos_perdidos,
		"goles_favor":            goles_favor,
		"goles_contra":           goles_contra,
		"rivales":                rivales,
		"mercado_jugadores":      mercado_jugadores,
		"tiempo_ultima_rotacion": tiempo_ultima_rotacion,
		"tiempo_cierre":          Time.get_unix_time_from_system()
	}
	var archivo = FileAccess.open(RUTA_GUARDADO, FileAccess.WRITE)
	archivo.store_string(JSON.stringify(datos))
	archivo.close()


func cargar() -> void:
	if not FileAccess.file_exists(RUTA_GUARDADO):
		return

	var archivo = FileAccess.open(RUTA_GUARDADO, FileAccess.READ)
	var texto   = archivo.get_as_text()
	archivo.close()

	var datos = JSON.parse_string(texto)
	if datos == null:
		return

	fichas                 = datos.get("fichas", 0.0)
	tokens                 = datos.get("tokens", 0)
	gradas_nivel           = datos.get("gradas_nivel", 1)
	tienda_nivel           = datos.get("tienda_nivel", 1)
	overall_equipo         = datos.get("overall_equipo", 50)
	nivel_division         = datos.get("nivel_division", 1)  # save antiguo → nivel 1
	temporada              = datos.get("temporada", 1)
	jornada_actual         = datos.get("jornada_actual", 0)
	puntos                 = datos.get("puntos", 0)
	partidos_ganados       = datos.get("partidos_ganados", 0)
	partidos_empatados     = datos.get("partidos_empatados", 0)
	partidos_perdidos      = datos.get("partidos_perdidos", 0)
	goles_favor            = datos.get("goles_favor", 0)
	goles_contra           = datos.get("goles_contra", 0)
	rivales                = datos.get("rivales", [])
	mercado_jugadores      = datos.get("mercado_jugadores", [])
	tiempo_ultima_rotacion = datos.get("tiempo_ultima_rotacion", 0.0)

	# ── Migración: saves antiguos sin stats de rivales ────────────────
	for r in rivales:
		if not r.has("pg"): r["pg"] = 0
		if not r.has("pe"): r["pe"] = 0
		if not r.has("pp"): r["pp"] = 0
		if not r.has("gf"): r["gf"] = 0
		if not r.has("gc"): r["gc"] = 0

	# ── Offline earnings ──────────────────────────────────────────────
	var tiempo_cierre: float = datos.get("tiempo_cierre", 0.0)
	if tiempo_cierre > 0:
		var ahora: float = Time.get_unix_time_from_system()
		var segundos_offline: int = int(ahora - tiempo_cierre)

		const MAX_OFFLINE_SEGUNDOS: int = 8 * 3600
		segundos_offline = min(segundos_offline, MAX_OFFLINE_SEGUNDOS)

		if segundos_offline > 60:
			recalcular_produccion()
			var fichas_offline: float = fichas_por_segundo * segundos_offline
			añadir_fichas(fichas_offline)
			offline_fichas_pendientes   = fichas_offline
			offline_segundos_pendientes = segundos_offline
			emit_signal("offline_earnings_recibidas", fichas_offline, segundos_offline)
