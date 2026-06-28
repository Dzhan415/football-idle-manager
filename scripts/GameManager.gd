# scripts/GameManager.gd
extends Node

# ─────────────────────────────────────────
#  MONEDAS
# ─────────────────────────────────────────
var fichas: float = 0.0
var tokens: int   = 0
var offline_fichas_pendientes: float = 0.0
var offline_segundos_pendientes: int = 0

# ─────────────────────────────────────────
#  PRODUCCIÓN IDLE
# ─────────────────────────────────────────
var fichas_por_segundo: float = 0.0

const PRODUCCION_BASE: float    = 0.2
const BONUS_GRADAS: float       = 0.5
const BONUS_TIENDA: float       = 0.8
const BONUS_CAFETERIA: float    = 1.3
const BONUS_SALA_PRENSA: float  = 2.0
const BONUS_PALCO_VIP: float    = 3.5
const BONUS_ACADEMIA: float     = 5.0

# ─────────────────────────────────────────
#  ESTADIO — niveles y costes base
# ─────────────────────────────────────────
var gradas_nivel: int      = 1
var tienda_nivel: int      = 1
var cafeteria_nivel: int   = 1
var sala_prensa_nivel: int = 1
var palco_vip_nivel: int   = 1
var academia_nivel: int    = 1

var palco_vip_desbloqueado: bool = false
var academia_desbloqueada: bool  = false

const COSTE_BASE_GRADAS: int      = 50
const COSTE_BASE_TIENDA: int      = 150
const COSTE_BASE_CAFETERIA: int   = 350
const COSTE_BASE_SALA_PRENSA: int = 800
const COSTE_BASE_PALCO_VIP: int   = 1800
const COSTE_BASE_ACADEMIA: int    = 3500

const COSTE_TOKEN_PALCO_VIP: int  = 5
const COSTE_TOKEN_ACADEMIA: int   = 10

# ─────────────────────────────────────────
#  EQUIPO Y LIGA
# ─────────────────────────────────────────
var overall_equipo: int = 45
var nivel_division: int = 1
var temporada: int      = 1
var jornada_actual: int = 0
var puntos: int         = 0
var partidos_ganados: int   = 0
var partidos_empatados: int = 0
var partidos_perdidos: int  = 0
var goles_favor: int  = 0
var goles_contra: int = 0

# ── NUEVO: Historial ───────────────────────────────────────────────────────────
var racha_actual: int            = 0   # victorias consecutivas en curso
var racha_maxima: int            = 0   # mejor racha de todos los tiempos
var ascensos_totales: int        = 0   # veces que ha ascendido
var descensos_totales: int       = 0   # veces que ha descendido
var trofeos: int                 = 0   # veces que ha terminado 1º (campeón)
var mejor_division_alcanzada: int = 1  # nivel_division más alto conseguido
var partidos_totales: int        = 0   # partidos jugados en toda la historia
# ──────────────────────────────────────────────────────────────────────────────

# ─────────────────────────────────────────
#  CONFIGURACIÓN DE DIVISIONES
# ─────────────────────────────────────────
const CONFIG_DIVISIONES: Array = [
	{"equipos":  6, "ovr_min": 48, "ovr_max": 52},
	{"equipos":  6, "ovr_min": 51, "ovr_max": 55},
	{"equipos":  6, "ovr_min": 54, "ovr_max": 58},
	{"equipos":  8, "ovr_min": 57, "ovr_max": 61},
	{"equipos":  8, "ovr_min": 60, "ovr_max": 64},
	{"equipos":  8, "ovr_min": 63, "ovr_max": 67},
	{"equipos": 10, "ovr_min": 66, "ovr_max": 70},
	{"equipos": 10, "ovr_min": 69, "ovr_max": 73},
	{"equipos": 10, "ovr_min": 72, "ovr_max": 76},
	{"equipos": 12, "ovr_min": 75, "ovr_max": 79},
	{"equipos": 12, "ovr_min": 78, "ovr_max": 82},
	{"equipos": 12, "ovr_min": 81, "ovr_max": 85},
	{"equipos": 14, "ovr_min": 84, "ovr_max": 88},
	{"equipos": 14, "ovr_min": 87, "ovr_max": 91},
	{"equipos": 14, "ovr_min": 90, "ovr_max": 95},
]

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
#  RIVALES IA
# ─────────────────────────────────────────
var rivales: Array = []

# ─────────────────────────────────────────
#  MERCADO DE JUGADORES
# ─────────────────────────────────────────
var mercado_jugadores: Array      = []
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

var mercado_premium: Array               = []
const JUGADORES_EN_MERCADO_PREMIUM: int  = 2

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
signal tokens_actualizados(cantidad: int)
signal temporada_finalizada(posicion: int, total: int, fichas_bonus: float, tokens_ganados: int)
signal mercado_premium_actualizado

# ─────────────────────────────────────────
#  ARRANQUE
# ─────────────────────────────────────────
func _ready() -> void:
	cargar()
	if rivales.is_empty():
		_generar_rivales()
	recalcular_produccion()
	_iniciar_idle_timer()
	_verificar_rotacion_mercado()
	if mercado_premium.is_empty():
		generar_mercado_premium()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		guardar()


func recalcular_produccion() -> void:
	fichas_por_segundo = PRODUCCION_BASE
	fichas_por_segundo += gradas_nivel      * BONUS_GRADAS
	fichas_por_segundo += tienda_nivel      * BONUS_TIENDA
	fichas_por_segundo += cafeteria_nivel   * BONUS_CAFETERIA
	fichas_por_segundo += sala_prensa_nivel * BONUS_SALA_PRENSA
	if palco_vip_desbloqueado:
		fichas_por_segundo += palco_vip_nivel * BONUS_PALCO_VIP
	if academia_desbloqueada:
		fichas_por_segundo += academia_nivel  * BONUS_ACADEMIA
	emit_signal("produccion_actualizada", fichas_por_segundo)


# ─────────────────────────────────────────
#  IDLE TIMER
# ─────────────────────────────────────────
func _iniciar_idle_timer() -> void:
	var timer := Timer.new()
	timer.name      = "IdleTimer"
	timer.wait_time = 1.0
	timer.autostart = true
	timer.timeout.connect(_on_idle_tick)
	add_child(timer)

	var autosave_timer := Timer.new()
	autosave_timer.name      = "AutosaveTimer"
	autosave_timer.wait_time = 30.0
	autosave_timer.autostart = true
	autosave_timer.timeout.connect(guardar)
	add_child(autosave_timer)


func _on_idle_tick() -> void:
	añadir_fichas(fichas_por_segundo)


# ─────────────────────────────────────────
#  ECONOMÍA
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
#  ESTADIO — costes y mejoras
# ─────────────────────────────────────────
func _coste_exponencial(base: int, nivel: int) -> int:
	return int(base * pow(1.8, nivel - 1))

func coste_gradas() -> int:      return _coste_exponencial(COSTE_BASE_GRADAS,      gradas_nivel)
func coste_tienda() -> int:      return _coste_exponencial(COSTE_BASE_TIENDA,      tienda_nivel)
func coste_cafeteria() -> int:   return _coste_exponencial(COSTE_BASE_CAFETERIA,   cafeteria_nivel)
func coste_sala_prensa() -> int: return _coste_exponencial(COSTE_BASE_SALA_PRENSA, sala_prensa_nivel)
func coste_palco_vip() -> int:   return _coste_exponencial(COSTE_BASE_PALCO_VIP,   palco_vip_nivel)
func coste_academia() -> int:    return _coste_exponencial(COSTE_BASE_ACADEMIA,    academia_nivel)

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

func mejorar_cafeteria() -> bool:
	if gastar_fichas(coste_cafeteria()):
		cafeteria_nivel += 1
		recalcular_produccion()
		emit_signal("estadio_mejorado", "Cafetería", cafeteria_nivel)
		return true
	return false

func mejorar_sala_prensa() -> bool:
	if gastar_fichas(coste_sala_prensa()):
		sala_prensa_nivel += 1
		recalcular_produccion()
		emit_signal("estadio_mejorado", "Sala de Prensa", sala_prensa_nivel)
		return true
	return false

func desbloquear_palco_vip() -> bool:
	if palco_vip_desbloqueado or tokens < COSTE_TOKEN_PALCO_VIP:
		return false
	tokens -= COSTE_TOKEN_PALCO_VIP
	palco_vip_desbloqueado = true
	recalcular_produccion()
	emit_signal("tokens_actualizados", tokens)
	emit_signal("estadio_mejorado", "Palco VIP", palco_vip_nivel)
	return true

func mejorar_palco_vip() -> bool:
	if not palco_vip_desbloqueado:
		return false
	if gastar_fichas(coste_palco_vip()):
		palco_vip_nivel += 1
		recalcular_produccion()
		emit_signal("estadio_mejorado", "Palco VIP", palco_vip_nivel)
		return true
	return false

func desbloquear_academia() -> bool:
	if academia_desbloqueada or tokens < COSTE_TOKEN_ACADEMIA:
		return false
	tokens -= COSTE_TOKEN_ACADEMIA
	academia_desbloqueada = true
	recalcular_produccion()
	emit_signal("tokens_actualizados", tokens)
	emit_signal("estadio_mejorado", "Academia", academia_nivel)
	return true

func mejorar_academia() -> bool:
	if not academia_desbloqueada:
		return false
	if gastar_fichas(coste_academia()):
		academia_nivel += 1
		recalcular_produccion()
		emit_signal("estadio_mejorado", "Academia", academia_nivel)
		return true
	return false


# ─────────────────────────────────────────
#  DIVISIONES
# ─────────────────────────────────────────
func get_nombre_division() -> String:
	var div_num: int = 5 - ((nivel_division - 1) / 3)
	var sub_idx: int = (nivel_division - 1) % 3
	var sub_nombres  = ["III", "II", "I"]
	return "División %d·%s" % [div_num, sub_nombres[sub_idx]]

func _generar_rivales() -> void:
	var config      = CONFIG_DIVISIONES[nivel_division - 1]
	var num_rivales = config["equipos"] - 1
	var ovr_min     = config["ovr_min"]
	var ovr_max     = config["ovr_max"]

	var nombres: Array = POOL_NOMBRES_CLUBES.duplicate()
	nombres.shuffle()

	rivales.clear()
	for i in num_rivales:
		rivales.append({
			"nombre":  nombres[i],
			"overall": randi_range(ovr_min, ovr_max),
			"puntos":  0, "pg": 0, "pe": 0, "pp": 0, "gf": 0, "gc": 0
		})

func _calcular_fin_temporada() -> void:
	var clasificacion = get_clasificacion()
	var posicion: int = 1
	for i in clasificacion.size():
		if "Tu Equipo" in clasificacion[i]["nombre"]:
			posicion = i + 1
			break

	var total: int          = clasificacion.size()
	var fichas_bonus: float = 0.0
	var tokens_ganados: int = 0

	if posicion == 1 and nivel_division < 15:
		nivel_division += 1
		fichas_bonus    = 150.0 * pow(1.6, nivel_division - 1)
		añadir_fichas(fichas_bonus)
		tokens_ganados += 1
		tokens         += tokens_ganados
		emit_signal("tokens_actualizados", tokens)
		# ── NUEVO: actualizar historial de ascenso ──
		ascensos_totales          += 1
		trofeos                   += 1   # ascender como 1º = trofeo
		mejor_division_alcanzada   = max(mejor_division_alcanzada, nivel_division)
	elif posicion == total and nivel_division > 1:
		nivel_division    -= 1
		# ── NUEVO: actualizar historial de descenso ──
		descensos_totales += 1

	emit_signal("temporada_finalizada", posicion, total, fichas_bonus, tokens_ganados)

func nueva_temporada() -> void:
	jornada_actual     = 0
	puntos             = 0
	partidos_ganados   = 0
	partidos_empatados = 0
	partidos_perdidos  = 0
	goles_favor        = 0
	goles_contra       = 0
	temporada          += 1
	racha_actual       = 0
	_generar_rivales()
	guardar()


# ─────────────────────────────────────────
#  MERCADO
# ─────────────────────────────────────────
func _verificar_rotacion_mercado() -> void:
	var ahora:        float = Time.get_unix_time_from_system()
	var transcurrido: float = ahora - tiempo_ultima_rotacion
	if tiempo_ultima_rotacion == 0.0 or transcurrido >= ROTACION_MERCADO_SEGUNDOS:
		generar_mercado()

func generar_mercado() -> void:
	mercado_jugadores.clear()
	for i in JUGADORES_EN_MERCADO:
		var overall_jugador: int = randi_range(
			max(30, overall_equipo - 2),
			overall_equipo + 3
		)
		var diferencia: int = max(0, overall_jugador - overall_equipo)
		var precio: int     = 50 + diferencia * 25
		mercado_jugadores.append({
			"nombre":  NOMBRES_JUGADORES[randi_range(0, NOMBRES_JUGADORES.size() - 1)],
			"overall": overall_jugador,
			"precio":  precio
		})
	tiempo_ultima_rotacion = Time.get_unix_time_from_system()
	generar_mercado_premium()
	emit_signal("mercado_actualizado")

func fichar_jugador(indice: int) -> bool:
	if indice >= mercado_jugadores.size():
		return false
	var jugador = mercado_jugadores[indice]
	if not gastar_fichas(jugador["precio"]):
		return false
	var mejora: int = max(1, int((jugador["overall"] - overall_equipo) / 5.0))
	overall_equipo  = min(99, overall_equipo + mejora)
	mercado_jugadores.remove_at(indice)
	emit_signal("mercado_actualizado")
	emit_signal("overall_actualizado", overall_equipo)
	return true

func segundos_para_rotacion() -> int:
	var ahora:        float = Time.get_unix_time_from_system()
	var transcurrido: float = ahora - tiempo_ultima_rotacion
	return max(0, int(ROTACION_MERCADO_SEGUNDOS - transcurrido))


func generar_mercado_premium() -> void:
	mercado_premium.clear()
	for i in JUGADORES_EN_MERCADO_PREMIUM:
		var diferencia: int      = randi_range(10, 20)
		var overall_jugador: int = min(99, overall_equipo + diferencia)
		diferencia               = overall_jugador - overall_equipo
		var precio_tokens: int   = 1 + int((diferencia - 10) / 5)
		mercado_premium.append({
			"nombre":        NOMBRES_JUGADORES[randi_range(0, NOMBRES_JUGADORES.size() - 1)],
			"overall":       overall_jugador,
			"precio_tokens": precio_tokens
		})
	emit_signal("mercado_premium_actualizado")

func fichar_jugador_premium(indice: int) -> bool:
	if indice >= mercado_premium.size():
		return false
	var jugador = mercado_premium[indice]
	if tokens < jugador["precio_tokens"]:
		return false
	tokens         -= jugador["precio_tokens"]
	emit_signal("tokens_actualizados", tokens)
	var diferencia: int = jugador["overall"] - overall_equipo
	var mejora: int     = max(2, int(diferencia / 3.0))
	overall_equipo      = min(99, overall_equipo + mejora)
	mercado_premium.remove_at(indice)
	emit_signal("mercado_premium_actualizado")
	emit_signal("overall_actualizado", overall_equipo)
	return true


# ─────────────────────────────────────────
#  SIMULACIÓN DE PARTIDOS
# ─────────────────────────────────────────
func simular_partido() -> Dictionary:
	if jornada_actual >= rivales.size():
		return {"error": "temporada_terminada"}

	var rival         = rivales[jornada_actual]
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
		# ── NUEVO: racha de victorias ──
		racha_actual += 1
		racha_maxima  = max(racha_maxima, racha_actual)
	elif tirada < prob_victoria + 0.2:
		goles_local        = randi_range(0, 3)
		goles_visitante    = goles_local
		puntos             += 1
		partidos_empatados += 1
		resultado_texto    = "empate"
		rival["puntos"]    += 1
		rival["pe"]        += 1
		# ── NUEVO: empate corta la racha ──
		racha_actual = 0
	else:
		goles_visitante   = randi_range(1, 4)
		goles_local       = randi_range(0, goles_visitante - 1)
		partidos_perdidos += 1
		resultado_texto   = "derrota"
		rival["puntos"]   += 3
		rival["pg"]       += 1
		# ── NUEVO: derrota corta la racha ──
		racha_actual = 0

	rival["gf"] += goles_visitante
	rival["gc"] += goles_local
	goles_favor  += goles_local
	goles_contra += goles_visitante

	# ── NUEVO: acumular partidos totales históricos ──
	partidos_totales += 1

	simular_jornada_rivales(jornada_actual)
	jornada_actual += 1

	if jornada_actual >= rivales.size():
		_calcular_fin_temporada()

	var recompensa = 10
	if resultado_texto == "victoria": recompensa = 30
	elif resultado_texto == "empate": recompensa = 15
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
		local["puntos"] += 3; local["pg"] += 1; visitante["pp"] += 1
	elif tirada < prob_victoria + 0.2:
		goles_local = randi_range(0, 3); goles_visitante = goles_local
		local["puntos"] += 1; visitante["puntos"] += 1
		local["pe"] += 1; visitante["pe"] += 1
	else:
		goles_visitante = randi_range(1, 4)
		goles_local     = randi_range(0, goles_visitante - 1)
		visitante["puntos"] += 3; visitante["pg"] += 1; local["pp"] += 1

	local["gf"] += goles_local;         local["gc"] += goles_visitante
	visitante["gf"] += goles_visitante; visitante["gc"] += goles_local


func get_clasificacion() -> Array:
	var tabla = []
	tabla.append({
		"nombre": "⭐ Tu Equipo", "puntos": puntos,
		"pg": partidos_ganados, "pe": partidos_empatados,
		"pp": partidos_perdidos, "gf": goles_favor, "gc": goles_contra
	})
	for r in rivales:
		tabla.append({
			"nombre": r["nombre"], "puntos": r["puntos"],
			"pg": r["pg"], "pe": r["pe"], "pp": r["pp"],
			"gf": r["gf"], "gc": r["gc"]
		})
	tabla.sort_custom(func(a, b): return a["puntos"] > b["puntos"])
	return tabla


# ─────────────────────────────────────────
#  GUARDADO Y CARGA
# ─────────────────────────────────────────
const RUTA_GUARDADO = "user://savegame.json"

func guardar() -> void:
	var datos = {
		"fichas": fichas, "tokens": tokens,
		"gradas_nivel": gradas_nivel, "tienda_nivel": tienda_nivel,
		"cafeteria_nivel": cafeteria_nivel, "sala_prensa_nivel": sala_prensa_nivel,
		"palco_vip_nivel": palco_vip_nivel, "academia_nivel": academia_nivel,
		"palco_vip_desbloqueado": palco_vip_desbloqueado,
		"academia_desbloqueada": academia_desbloqueada,
		"overall_equipo": overall_equipo, "nivel_division": nivel_division,
		"temporada": temporada, "jornada_actual": jornada_actual,
		"puntos": puntos, "partidos_ganados": partidos_ganados,
		"partidos_empatados": partidos_empatados, "partidos_perdidos": partidos_perdidos,
		"goles_favor": goles_favor, "goles_contra": goles_contra,
		"rivales": rivales, "mercado_jugadores": mercado_jugadores,
		"mercado_premium": mercado_premium,
		"tiempo_ultima_rotacion": tiempo_ultima_rotacion,
		"tiempo_cierre": Time.get_unix_time_from_system(),
		"racha_actual":             racha_actual,
		"racha_maxima":             racha_maxima,
		"ascensos_totales":         ascensos_totales,
		"descensos_totales":        descensos_totales,
		"trofeos":                  trofeos,
		"mejor_division_alcanzada": mejor_division_alcanzada,
		"partidos_totales":         partidos_totales,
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

	fichas                   = datos.get("fichas", 0.0)
	tokens                   = datos.get("tokens", 0)
	gradas_nivel             = datos.get("gradas_nivel", 1)
	tienda_nivel             = datos.get("tienda_nivel", 1)
	cafeteria_nivel          = datos.get("cafeteria_nivel", 1)
	sala_prensa_nivel        = datos.get("sala_prensa_nivel", 1)
	palco_vip_nivel          = datos.get("palco_vip_nivel", 1)
	academia_nivel           = datos.get("academia_nivel", 1)
	palco_vip_desbloqueado   = datos.get("palco_vip_desbloqueado", false)
	academia_desbloqueada    = datos.get("academia_desbloqueada", false)
	overall_equipo           = datos.get("overall_equipo", 45)
	nivel_division           = datos.get("nivel_division", 1)
	temporada                = datos.get("temporada", 1)
	jornada_actual           = datos.get("jornada_actual", 0)
	puntos                   = datos.get("puntos", 0)
	partidos_ganados         = datos.get("partidos_ganados", 0)
	partidos_empatados       = datos.get("partidos_empatados", 0)
	partidos_perdidos        = datos.get("partidos_perdidos", 0)
	goles_favor              = datos.get("goles_favor", 0)
	goles_contra             = datos.get("goles_contra", 0)
	rivales                  = datos.get("rivales", [])
	mercado_jugadores        = datos.get("mercado_jugadores", [])
	mercado_premium          = datos.get("mercado_premium", [])
	tiempo_ultima_rotacion   = datos.get("tiempo_ultima_rotacion", 0.0)
	racha_actual             = datos.get("racha_actual", 0)
	racha_maxima             = datos.get("racha_maxima", 0)
	ascensos_totales         = datos.get("ascensos_totales", 0)
	descensos_totales        = datos.get("descensos_totales", 0)
	trofeos                  = datos.get("trofeos", 0)
	mejor_division_alcanzada = datos.get("mejor_division_alcanzada", nivel_division)
	partidos_totales         = datos.get("partidos_totales", 0)

	# ── Migración: saves sin stats de rivales ─────────────────────────
	for r in rivales:
		if not r.has("pg"): r["pg"] = 0
		if not r.has("pe"): r["pe"] = 0
		if not r.has("pp"): r["pp"] = 0
		if not r.has("gf"): r["gf"] = 0
		if not r.has("gc"): r["gc"] = 0

	# ── Offline earnings ──────────────────────────────────────────────
	var tiempo_cierre: float  = datos.get("tiempo_cierre", 0.0)
	if tiempo_cierre > 0:
		var ahora: float          = Time.get_unix_time_from_system()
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
	# ── Migración: saves sin stats de rivales ─────────────────────────
	for r in rivales:
		if not r.has("pg"): r["pg"] = 0
		if not r.has("pe"): r["pe"] = 0
		if not r.has("pp"): r["pp"] = 0
		if not r.has("gf"): r["gf"] = 0
		if not r.has("gc"): r["gc"] = 0

	# ── Offline earnings ──────────────────────────────────────────────
# ── Offline earnings ──────────────────────────────────────────────
	if datos.get("tiempo_cierre", 0.0) > 0:
		var ahora: float          = Time.get_unix_time_from_system()
		var segundos_offline: int = int(ahora - datos.get("tiempo_cierre", 0.0))
		const MAX_OFFLINE_SEGUNDOS: int = 8 * 3600
		segundos_offline = min(segundos_offline, MAX_OFFLINE_SEGUNDOS)
		if segundos_offline > 60:
			recalcular_produccion()
			var fichas_offline: float = fichas_por_segundo * segundos_offline
			añadir_fichas(fichas_offline)
			offline_fichas_pendientes   = fichas_offline
			offline_segundos_pendientes = segundos_offline
			emit_signal("offline_earnings_recibidas", fichas_offline, segundos_offline)
