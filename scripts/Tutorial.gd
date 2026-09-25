extends Node

# ─────────────────────────────────────────
#  TUTORIAL — autoload central del "mister" (Bloque Tutorial, parte 1)
# ─────────────────────────────────────────
# Este script se añade como AUTOLOAD (como GameManager) para que cualquier
# pestaña pueda llamarlo con "Tutorial.algo()" sin tener que instanciar
# nada. Guarda en un único sitio todos los textos del mister, para que
# cambiar una frase no obligue a tocar cada pestaña por separado.
#
# CÓMO AÑADIRLO COMO AUTOLOAD (Proyecto > Configuración del Proyecto >
# pestaña Autoload): en el campo "Ruta" selecciona este archivo
# (Tutorial.gd), en "Nombre" pon exactamente "Tutorial" (respetando
# mayúsculas) y pulsa "Añadir". Debe quedar en la lista por DEBAJO de
# GameManager, ya que este script llama a GameManager.tutorial_ya_visto()
# y GameManager.marcar_tutorial_visto() — Godot carga los autoloads en el
# orden de la lista, así que GameManager tiene que existir primero.

# Emitida cuando el jugador pulsa "Manual completo" en un popup de ayuda.
# Main.gd la escucha para abrir el panel del Manual (Bloque 5). "clave"
# es la pantalla desde la que se pidió, por si el Manual quiere abrir
# directamente la sección más relacionada.
signal manual_solicitado(clave: String)

# Main.gd la pone a "true" en cuanto construye el panel del Manual
# (Bloque 5.1). Mientras sea "false", el botón "Manual completo" de los
# popups de ayuda aparece desactivado.
var manual_disponible: bool = false

# Cada clave se corresponde con una pantalla ("club", "mercado"...) o un
# hito reactivo ("hito_puede_prestigiar"...). Usa {club} como marcador de
# posición para el nombre del club — se sustituye al mostrar el texto.
const TEXTOS: Dictionary = {
	"intro": "¡Bienvenido al banquillo, capitán! Te vas a hacer cargo de {club}, y yo soy tu mister de cabecera — te iré contando lo que necesitas según lo vayas descubriendo. Para empezar, ve a Mercado y ficha a tu primer jugador. ¡Que no se quede tu plantilla vacía mucho tiempo!",

	"club": "Esta es la sala de máquinas de {club}, capitán. Aquí decides el nombre y el escudo, y también personalizas tu estadio (nombre, bandera y césped). Cuando tengas Logros pendientes, los reclamas aquí, y tienes el botón de +1 Ficha para esos momentos de impaciencia. Vigila también tu racha de login y el vídeo recompensado — son fichas fáciles que no cuestan nada. Y cuando estés lista, {club}, esta es la pantalla donde le darás al botón de Prestigiar.",

	"mercado": "Aquí es donde fichas jugadores, capitán. Cada uno que traigas suma overall a tu plantilla — y no todos valen lo mismo: hay normales, destacados, y hasta alguna estrella si tienes suerte en el Mercado Premium.",

	"plantilla": "Esta es tu plantilla, presi. Aquí ves a todos los que has fichado, y puedes entrenarlos para que suban de nivel — cuanto más entrenados y mejores fichajes tengas, más overall total llevarás al campo.",

	"estadio": "Bienvenido al Estadio, capitán. Aquí inviertes en mejorar tus instalaciones para generar más Fichas sin mover un dedo, y con el tiempo irás desbloqueando edificios especiales que te dan una ventaja extra.",

	"liga": "Esto es la Liga, {club}. Aquí juegas tus partidos y ves la clasificación — el objetivo es acabar arriba del todo y ascender de división.",

	"copa": "Bienvenido a la Copa, {club}. Toda nueva era necesita un reto nuevo, y este es el tuyo: cada ronda es una eliminatoria contra otro rival, y el que cae se queda fuera. Antes de prestigiar la Liga era tu única meta, pero ahora que has demostrado que sabes llegar arriba, la Copa te da una razón más para seguir compitiendo y seguir escribiendo la historia de {club}. Y ojo, que los rivales también juegan más fuerte desde que prestigiaste.",

	"historial": "Aquí puedes repasar tu trayectoria, capitán: los partidos de Liga y Copa de esta temporada, y también el total acumulado de toda tu carrera.",

	"hito_puede_prestigiar": "Capitán, ya has llegado arriba del todo — has sido campeón de Primera División I. Desde Club puedes Prestigiar cuando quieras: es como empezar la pretemporada desde cero, pero con la experiencia que no se borra. Vas a poder llegar más lejos que antes... aunque los rivales también se pondrán más chulos. Tú decides cuándo.",

	"hito_primer_prestigio": "¡Bienvenido a una nueva era, {club}! Al prestigiar se te ha desbloqueado la Copa, una competición nueva a eliminatorias contra otros rivales. Aviso: ahora que has prestigiado, todo el mundo juega un poco más fuerte — tú incluido.",

	"hito_entrenador": "Capitán, ya puedes ficharte a un Entrenador. Con él en el banquillo, tu equipo gana overall extra de forma pasiva, y además produce más Fichas cuanto más lo mejores. Doble beneficio por el mismo edificio.",
}

# Sustituye {club} por el nombre real del club en el texto de una clave.
func _texto_formateado(clave: String) -> String:
	var texto: String = TEXTOS.get(clave, "")
	return texto.replace("{club}", GameManager.club_nombre)

# ── Contextual por pantalla ───────────────────────────────────────────────
# Main.gd llama a esto al cambiar de pestaña (y al arrancar), pasándole
# "self" como "parent" (el nodo donde colgar el popup). Si la clave ya se
# vio, no hace nada y devuelve null. Si se muestra, DEVUELVE el diálogo,
# para que quien llame pueda esperar a que se cierre (ver Main.gd).
func mostrar_si_no_visto(clave: String, parent: Node) -> AcceptDialog:
	if GameManager.tutorial_ya_visto(clave):
		return null
	var dialogo: AcceptDialog = _mostrar_popup(_texto_formateado(clave), parent)
	GameManager.marcar_tutorial_visto(clave)
	return dialogo

# ── Ayuda bajo demanda (botón "?") ─────────────────────────────────────────
# Igual que mostrar_si_no_visto(), pero SIN mirar ni marcar los flags: el
# jugador puede pedir la ayuda de la pantalla todas las veces que quiera.
# Incluye el botón "Manual completo": activado solo si Main.gd ya ha
# construido el panel del Manual (manual_disponible == true); mientras
# tanto se muestra en gris.
func mostrar_ayuda(clave: String, parent: Node) -> AcceptDialog:
	var dialogo: AcceptDialog = _mostrar_popup(_texto_formateado(clave), parent)
	if dialogo == null:
		return null

	var boton_manual: Button = dialogo.add_button("Manual completo", false, "manual")
	boton_manual.disabled = not manual_disponible
	if manual_disponible:
		# No usamos la señal "custom_action" del diálogo por simplicidad:
		# conectamos directamente el botón, emitimos la señal para que
		# Main.gd abra el panel, y cerramos este popup.
		boton_manual.pressed.connect(func():
			manual_solicitado.emit(clave)
			dialogo.queue_free()
		)

	return dialogo

# ── Hitos reactivos ────────────────────────────────────────────────────────
# GameManager llama a esto directamente desde el punto exacto del código
# donde ocurre el hito (ver desbloquear_entrenador(), prestigiar() y
# _calcular_fin_temporada() en GameManager.gd). GameManager no tiene
# acceso directo a un nodo de pantalla, así que el popup se cuelga del
# árbol raíz de la escena actual.
func mostrar_hito(clave: String) -> void:
	if GameManager.tutorial_ya_visto(clave):
		return
	var raiz: Node = Engine.get_main_loop().current_scene
	_mostrar_popup(_texto_formateado(clave), raiz)
	GameManager.marcar_tutorial_visto(clave)

# ── Construcción del popup ─────────────────────────────────────────────────
# Mismo patrón visual que los ConfirmationDialog/AcceptDialog que ya usa
# el resto del juego (ver _abrir_dialogo_prestigio en ClubTab.gd): un
# AcceptDialog con el texto del mister y un único botón de cerrar.
# Devuelve el diálogo creado (o null si no se pudo crear).
func _mostrar_popup(texto: String, parent: Node) -> AcceptDialog:
	if texto == "" or parent == null:
		return null

	var dialogo := AcceptDialog.new()
	dialogo.title       = "El mister dice..."
	dialogo.dialog_text = texto

	# El texto de un AcceptDialog NO se parte en líneas por defecto: con un
	# texto largo se estira en una sola línea y se sale de la pantalla.
	# Por eso se activa el salto de línea en su Label y se le da un ancho
	# fijo, calculado según el tamaño de pantalla (así también sirve en móvil).
	var ancho_pantalla: float = parent.get_viewport().get_visible_rect().size.x
	var ancho_texto: float = clampf(ancho_pantalla - 120.0, 240.0, 560.0)

	var etiqueta: Label = dialogo.get_label()
	etiqueta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	etiqueta.custom_minimum_size = Vector2(ancho_texto, 0)

	# Con esto la ventana se ajusta sola al alto que ocupe el texto.
	dialogo.wrap_controls = true

	parent.add_child(dialogo)
	dialogo.popup_centered()

	# Autodestrucción al cerrar, igual que los diálogos ya existentes en
	# ClubTab.gd — evita ir acumulando nodos huérfanos en el árbol.
	dialogo.confirmed.connect(func(): dialogo.queue_free())
	dialogo.canceled.connect(func(): dialogo.queue_free())

	return dialogo
