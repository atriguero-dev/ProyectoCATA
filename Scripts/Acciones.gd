# Imports
extends Node

# --- Constantes ---
const _FIRMA_CLAVE: String = "mi_clave_secreta_2026"
const _FIRMA_CAMPO: String = "_firma"
const _DB_CLAVE: String  = "clave_db_historial_2026"
const _DB_RUTA_CIFRADA: String = "Historial.bin"

const VIDEO_FONDO: String = "res://Videos/FondoMenus.ogv"

# Escena del menú cargada en memoria para acceso rápido
const CANTIDAD_EFECTOS_SIMULTANEOS: int = 16
const NOMBRE_JUGADOR_PREDTERMINADO: String = "Invitado"
const MENUPRINCIPAL = preload("res://Escenas/MenuPrincipal.tscn")

# Diccionario que centraliza las rutas de todas las escenas del proyecto
const ESCENAS: Dictionary = {
	"Partida" : "res://Escenas/Partida.tscn",
	"PrepararPartida" : "res://Escenas/PrepararPartida.tscn",
	"Configuracion" : "res://Escenas/Configuracion.tscn",
	"Historial" : "res://Escenas/Historial.tscn",
	"PantallaDeCarga": "res://Escenas/PantallaDeCarga.tscn",
	"ContinuarPartida": "res://Escenas/ContinuarPartida.tscn"
}

# Diccionario para gestionar las rutas de los archivos de audio
const MUSICAS: Dictionary = {
	"MusicaInicio" : "res://Sonidos/Musica/MusicaInicio.mp3",
	"MusicaPartida" : "res://Sonidos/Musica/MusicaPartida.mp3"
}

const EFECTOS: Dictionary = {
	"ClicBoton" : "res://Sonidos/Efectos/Botones/ClicBoton.mp3",
	"SeleccionBoton" : "res://Sonidos/Efectos/Botones/SeleccionBoton.mp3",
	"ColisionPersonaje" : "res://Sonidos/Efectos/Personaje/ColisionPersonaje.mp3",
	"RecogerMoneda" : "res://Sonidos/Efectos/Recompensa/RecogerMoneda.mp3",
	"RecibirDanho" : "res://Sonidos/Efectos/Personaje/RecibirDanho.mp3",
	"DanhoEnemigo" : "res://Sonidos/Efectos/Enemigos/DanhoEnemigo.mp3",
	"HechizoFuego" : "res://Sonidos/Efectos/Proyectiles/HechizoFuego.mp3",
	"HechizoViento" : "res://Sonidos/Efectos/Proyectiles/HechizoViento.mp3",
	"HechizoNormal" : "res://Sonidos/Efectos/Proyectiles/HechizoNormal.mp3",
	"EfectoMuerte" : "res://Sonidos/Efectos/Personaje/EfectoMuerte.mp3",
	"SonidoMuerte" : "res://Sonidos/Efectos/Personaje/SonidoMuerte.mp3"
}

# Opciones de resolución disponibles para el usuario
# La opción 3 es una resolución específica para mac
const RESOLUCIONES: Dictionary = {
	0 : Vector2i(1280, 720),
	1 : Vector2i(1920, 1080),
	2 : Vector2i(2560, 1440),
	3 : Vector2i(3420, 2224)
}

# Opciones de límite de FPS (la opción 0 es para fps ilimitados)
const FOTOGRAMASSEGUNDO: Dictionary = {
	0 : 60, 
	1 : 120, 
	2 : 180, 
	3 : 240, 
	4 : 0
}

const LISTAPERSONAJES: Array[String] = ["Piromante", "Druida", "Hechicero"]

# --- Variables ---
# Almacena el tamaño nativo de la pantalla al iniciar
var resolucionPredeterminada = DisplayServer.screen_get_size(DisplayServer.window_get_current_screen())
var resolucion: Vector2i
var fps: int
var resolucionActual: Vector2i # Estado aplicado actualmente
var fpsActual: int

# Gestión de audio, escenas y estado global del juego
var reproductorMusica: Node = AudioStreamPlayer.new()
var reproductorEfectos: Array[AudioStreamPlayer] = []

var cargandoEscena: bool = false

var escenaAnterior: Node
var root: Window
var cambiosPendientes: bool = false # Indica si hay ajustes sin aplicar
var proximaEscenaCarga: String = "" # Clave de la escena que debe cargar la pantalla de carga
var guardarPartida: bool = false
var cargarPartida: bool = false
var juegoIniciado: bool = false # Controla si el video de intro ya se saltó o terminó
var ventanaConfirmacion: bool = false
var rutaBase: String
var desbloqueables: float = 1.0
var archivoConfiguracion: String
var archivoPartida: String
var carpetaDatos: String
var db
var personajeUtilizado: String
var personajeMuerto: bool = false

var nombreJugador: String = ""

var datosPartidaGuardado: Dictionary = {}
var datosPartidaCargado: Dictionary = {}

var nuevoPersonaje: bool = false
var mensajeToastPendiente: String = ""
var eligiendoRecompensa: bool = false

var confirmacionSinGuardar: bool = false

var _tween: Tween

var capaVideo: CanvasLayer
var reproductorVideo: VideoStreamPlayer

var guardandoDatos: bool = false

# Variables para el efecto TV
var capaTransicion: CanvasLayer
var rectArriba: ColorRect
var rectAbajo: ColorRect
var lineaBlanca: ColorRect


# --- Ciclo de Vida e Inicialización ---

"""
Inicialización del Singleton (Autoload). 
Configura el motor de audio, video, genera los nodos de transición visual, recupera 
la configuración del usuario, prepara la conexión criptográfica con la base de datos y centra la ventana.
Al ser un Singleton, process_mode = PROCESS_MODE_ALWAYS asegura que nunca se pause.
"""
func _ready() -> void:
	guardandoDatos = true
	process_mode = Node.PROCESS_MODE_ALWAYS # El singleton no se pausa nunca
	
	get_tree().node_added.connect(_quitar_focus_elementos)
	
	generarReproductorSonido()
	generarReproductorVideo()
	generarNodosTransicion()
	obtenerConfiguracion()
	configurarBaseDeDatos()
	
	insertarUsuarioPredeterminado()
	
	centrarVentana()
	guardandoDatos = false

"""
Quita la selección por tabulador y los recuadros visuales de toda la interfaz.
Se conecta a la señal 'node_added' para limpiar automáticamente cualquier botón, 
slider o campo de texto nuevo que aparezca en pantalla.
"""
func _quitar_focus_elementos(nodo: Node) -> void:
	if nodo is BaseButton or nodo is Slider:
		nodo.focus_mode = Control.FOCUS_NONE
	elif nodo is LineEdit:
		nodo.focus_mode = Control.FOCUS_CLICK
		nodo.add_theme_stylebox_override("focus", StyleBoxEmpty.new())

"""
Maneja eventos críticos del sistema, principalmente la petición del usuario (o SO)
de cerrar la ventana del juego (la 'X' de la ventana o Alt+F4). 
Realiza un guardado forzoso y seguro de configuraciones y bases de datos antes de cerrar.
"""
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		if not guardandoDatos:
			# Bloquea interacciones para evitar errores durante el guardado de salida
			var botones := get_tree().current_scene.find_children("*", "BaseButton", true, false)
			for boton in botones:
				boton.disabled = true
				
			mostrarMensajeTemporal("Guardando, por favor espere...")
			guardarConfiguracion() # Guarda antes de salir
			
			if db != null:
				# Si hay transacciones abiertas, las fuerza a cerrarse
				if not db.query("PRAGMA get_autocommit;"):
					db.query("COMMIT;")
					
				guardarDB()
				db.close_db()
				db = null

			# Espera a que el mensaje temporal termine de mostrarse antes de cerrar el juego
			if _tween and _tween.is_running():
				await _tween.finished
			
			efecto_tv(func():
				get_tree().quit()
			)

"""
Captura la entrada del teclado a nivel global (Singleton).
Gestiona la tecla 'Escape' (ui_cancel) para menús o pausas, y contiene atajos
especiales de desarrollador para alterar los desbloqueables o simular hackeos.
"""
func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if not ventanaConfirmacion:
			if get_tree().current_scene.scene_file_path != ESCENAS.get("Partida"):
				comprobarEscenaAnterior()
			else:
				if not personajeMuerto:
					pausarPartida()
		get_viewport().set_input_as_handled()
		
	elif event.is_action_pressed("ui_cedilla"): # Atajo de Testeo
		match(desbloqueables):
			1.0:
				desbloqueables = 2.0
			2.0:
				desbloqueables = 0.0
			0.0:
				desbloqueables = 1.0
		guardarConfiguracion()
		
	elif event.is_action_pressed("ui_tilde"): # Atajo de Testeo
		_simular_hackeo_inteligente()


# --- Gestión de Escenas y Transiciones Visuales ---

"""
Instancia una nueva escena, aplica la lógica correspondiente de audio según el destino
(ej. silenciar en pantallas de carga o reiniciar música en Partida) y reemplaza 
la escena actual en el árbol de nodos usando el efecto de transición de TV.
"""
func cambiarEscena(escena) -> void:
	efecto_tv(func():
		comprobarEstadoVideo(escena)
		
		# 1. Si vamos a la pantalla de carga, SILENCIO TOTAL
		if (escena == ESCENAS.get("PantallaDeCarga")):
			pararMusica()

		# 2. Si vamos a la Partida, ponemos su música y quitamos cualquier pausa
		elif (escena == ESCENAS.get("Partida")):
			aplicarMusica(MUSICAS.get("MusicaPartida"))
			reproductorMusica.stream_paused = false
			reproducirMusica()
			
		# 3. Si vamos a cualquier otra (Ej: Configuración), la música hereda la pausa del juego
		else:
			reproductorMusica.stream_paused = get_tree().paused
		
		root = get_tree().root
		escenaAnterior = get_tree().current_scene
		root.remove_child(escenaAnterior)
		
		var nuevaEscena = load(escena).instantiate()
		root.add_child(nuevaEscena)
		get_tree().current_scene = nuevaEscena
	)

"""
Gestiona el flujo lógico al intentar volver "hacia atrás" en la interfaz.
Revisa en qué menú se encuentra el jugador para decidir si debe lanzar popups de 
confirmación (ej. Configuración sin guardar) o si debe enrutar a la pantalla de carga.
"""
func comprobarEscenaAnterior() -> void:
	if (get_tree().current_scene.scene_file_path != ESCENAS.get("Partida")):
		# Lógica específica para salir de configuración con o sin guardar cambios
		if(get_tree().current_scene.scene_file_path == ESCENAS.get("Configuracion")):
			if(cambiosPendientes):
				var confirmarAjustes = get_tree().current_scene.get_node("ConfirmarAjustes")
				if(confirmarAjustes.visible):
					cancelarAjustesPersonalizados()
					ventanaConfirmacion = false
					confirmarAjustes.hide()
					volverEscenaAnterior()
				else:
					ventanaConfirmacion = true
					confirmarAjustes.show()
					var animador = confirmarAjustes.get_node("ColorRect/Panel")
					animador.abrir()
			else:
				volverEscenaAnterior()
		else:
			volverEscenaAnterior()
	else:
		# Si salimos de partida, se prepara la vuelta al menú vía pantalla de carga
		proximaEscenaCarga = "" 
		cambiarEscena(ESCENAS.get("PantallaDeCarga"))

"""
Recupera la escena que se guardó previamente en memoria (escenaAnterior) 
y la vuelve a inyectar en el árbol, destruyendo la actual.
"""
func volverEscenaAnterior() -> void:
	if(escenaAnterior):
		efecto_tv(func():
			comprobarEstadoVideo(escenaAnterior.scene_file_path)
			
			if(escenaAnterior.scene_file_path == ESCENAS.get("ContinuarPartida")):
				escenaAnterior.queue_free()
				escenaAnterior = MENUPRINCIPAL.instantiate()
			
			root = get_tree().root
			get_tree().current_scene.queue_free()
			root.add_child(escenaAnterior)
			get_tree().current_scene = escenaAnterior
			escenaAnterior = null
			
			# Sincronizamos la música con el estado del juego al que acabamos de volver
			reproductorMusica.stream_paused = get_tree().paused
		)

"""
Limpia los estados temporales, reinicia el motor de pausa, restablece la música 
del menú y carga directamente el menú principal (MainMenu).
"""
func volverMenuPrincipal() -> void:
	efecto_tv(func():
		proximaEscenaCarga = ""
		get_tree().change_scene_to_packed(MENUPRINCIPAL)
		comprobarEstadoVideo(MENUPRINCIPAL.resource_path)
		
		# Al volver al menú principal, ponemos la música de inicio y quitamos la pausa
		aplicarMusica(MUSICAS.get("MusicaInicio"))
		reproductorMusica.stream_paused = false 
		reproducirMusica()
		
		get_tree().paused = false 
		
		if mensajeToastPendiente != "":
			mostrarMensajeTemporal(mensajeToastPendiente)
			mensajeToastPendiente = ""
	)

"""
Propaga el cierre de la ventana hacia el sistema de notificaciones.
Es el método que llaman los botones de "Salir" para desencadenar el proceso de guardado y cierre seguro.
"""
func salir() -> void:
	get_tree().root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST)

"""
Instancia los ColorRects que actúan como "persianas" para realizar
el efecto visual de apagado y encendido de una televisión antigua.
"""
func generarNodosTransicion() -> void:
	capaTransicion = CanvasLayer.new()
	capaTransicion.layer = 100 
	capaTransicion.hide()
	
	rectArriba = ColorRect.new()
	rectArriba.color = Color.BLACK
	
	rectAbajo = ColorRect.new()
	rectAbajo.color = Color.BLACK
	
	lineaBlanca = ColorRect.new()
	lineaBlanca.color = Color.WHITE
	
	capaTransicion.add_child(rectArriba)
	capaTransicion.add_child(rectAbajo)
	capaTransicion.add_child(lineaBlanca)
	add_child(capaTransicion)

"""
Ejecuta la animación de transición de escena simulando una TV antigua apagándose y encendiéndose.
Bloquea la entrada de usuario, ejecuta la animación de colapso, invoca el Callable (la carga de escena)
"en la sombra" y vuelve a abrir la pantalla fluídamente.
"""
func efecto_tv(accion: Callable) -> void:
	# Bloqueamos los clics para que el jugador no rompa nada tocando botones mientras cambia
	get_tree().root.gui_disable_input = true
	capaTransicion.show()
	
	# Calculamos el tamaño actual de la pantalla (funciona incluso si cambiaste la resolución)
	var viewport_size = get_viewport().get_visible_rect().size
	var alto = viewport_size.y
	var ancho = viewport_size.x
	var mitad_alto = alto / 2.0
	var grosor_linea = 8.0 # Grosor del destello blanco
	
	# Preparamos las posiciones iniciales (Pantalla abierta)
	rectArriba.size = Vector2(ancho, 0)
	rectArriba.position = Vector2(0, 0)
	
	rectAbajo.size = Vector2(ancho, 0)
	rectAbajo.position = Vector2(0, alto)
	
	lineaBlanca.size = Vector2(ancho, grosor_linea)
	lineaBlanca.pivot_offset = lineaBlanca.size / 2.0
	lineaBlanca.position = Vector2(0, mitad_alto - (grosor_linea / 2.0))
	lineaBlanca.scale = Vector2(1, 0)
	lineaBlanca.show()
	
	var tween = create_tween()
	var tiempo_cierre = 0.15
	var tiempo_linea = 0.15
	
	# --- FASE 1: APAGAR TV ---
	# 1. Las franjas negras cierran la pantalla aplastándola hacia el centro
	tween.parallel().tween_property(rectArriba, "size:y", mitad_alto, tiempo_cierre).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(rectAbajo, "size:y", mitad_alto, tiempo_cierre).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(rectAbajo, "position:y", mitad_alto, tiempo_cierre).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	# 2. Aparece la línea brillante en medio
	tween.parallel().tween_property(lineaBlanca, "scale:y", 1.0, tiempo_cierre).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	# 3. La línea colapsa horizontalmente hasta desaparecer
	tween.chain().tween_property(lineaBlanca, "scale:x", 0.0, tiempo_linea).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	
	# --- FASE 2: CAMBIO DE ESCENA REAL ---
	tween.tween_callback(func():
		lineaBlanca.hide()
		accion.call() # ¡AQUÍ SE EJECUTA EL CAMBIO DE ESCENA MIENTRAS LA PANTALLA ESTÁ NEGRA!
	)
	
	# --- FASE 3: ENCENDER TV ---
	tween.tween_interval(0.1) # Pequeña pausa de seguridad
	tween.tween_callback(func(): lineaBlanca.show())
	
	# 4. La línea blanca crece hacia los lados
	tween.chain().tween_property(lineaBlanca, "scale:x", 1.0, tiempo_linea).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	# 5. La pantalla se abre y la luz desaparece
	tween.chain().tween_property(rectArriba, "size:y", 0.0, tiempo_cierre).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(rectAbajo, "size:y", 0.0, tiempo_cierre).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(rectAbajo, "position:y", alto, tiempo_cierre).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(lineaBlanca, "scale:y", 0.0, tiempo_cierre).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	
	# 6. Limpieza final
	tween.tween_callback(func():
		capaTransicion.hide()
		get_tree().root.gui_disable_input = false
	)

"""
Coloca físicamente la ventana del juego en el centro exacto del monitor principal.
"""
func centrarVentana() -> void:
	DisplayServer.window_set_position(Vector2i((Vector2(resolucionPredeterminada - resolucion) / 2.0) + Vector2(DisplayServer.screen_get_position())))


# --- Audio y Video ---

"""
Genera dinámicamente un nodo VideoStreamPlayer, lo añade a un CanvasLayer profundo (layer -1)
y lo configura en bucle para que actúe como fondo animado global detrás de los menús.
"""
func generarReproductorVideo() -> void:
	capaVideo = CanvasLayer.new()
	capaVideo.layer = -1 
	
	reproductorVideo = VideoStreamPlayer.new()
	reproductorVideo.stream = load(VIDEO_FONDO)
	reproductorVideo.autoplay = true
	reproductorVideo.loop = true
	reproductorVideo.expand = true
	reproductorVideo.set_anchors_preset(Control.PRESET_FULL_RECT) 
	reproductorVideo.mouse_filter = Control.MOUSE_FILTER_IGNORE 
	
	reproductorVideo.modulate = Color(1.5, 1.5, 1.5, 1.0)
	
	capaVideo.add_child(reproductorVideo)
	add_child(capaVideo)

"""
Gestiona si el video animado de fondo debe mostrarse o reproducirse según la escena.
En la Partida y Pantalla de Carga, oculta el CanvasLayer para ahorrar GPU.
"""
func comprobarEstadoVideo(ruta_escena: String) -> void:
	if ruta_escena == ESCENAS.get("Partida") or ruta_escena == ESCENAS.get("PantallaDeCarga"):
		capaVideo.hide()
		reproductorVideo.paused = true
	else:
		capaVideo.show()
		reproductorVideo.paused = false

"""
Prepara el nodo de audio principal y carga un array (pool) de nodos reproductores 
secundarios para permitir múltiples efectos de sonido (como golpes o recolección) superpuestos simultáneamente.
"""
func generarReproductorSonido() -> void:
	add_child(reproductorMusica)
	reproductorMusica.bus = "Musica"
	reproductorMusica.process_mode = Node.PROCESS_MODE_ALWAYS
	
	for i in CANTIDAD_EFECTOS_SIMULTANEOS:
		var player := AudioStreamPlayer.new()
		player.bus = "Efectos"
		player.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(player)
		reproductorEfectos.append(player)
	
	aplicarMusica(MUSICAS.get("MusicaInicio"))

"""
Carga una ruta de archivo de música en el Stream del reproductor principal.
"""
func aplicarMusica(musica) -> void:
	reproductorMusica.stream = load(musica)

"""
Busca un nodo reproductor secundario que esté libre (no reproduciendo nada en este momento) 
y lo utiliza para lanzar un efecto de sonido (SFX).
"""
func aplicarEfecto(sonido) -> void:
	var i := 0
	while i < reproductorEfectos.size() and reproductorEfectos[i].playing:
		i += 1
		
	if i < reproductorEfectos.size():
		reproductorEfectos[i].stream = load(sonido)
		reproductorEfectos[i].play()

"""
Inicia la reproducción de la música cargada.
"""
func reproducirMusica() -> void:
	reproductorMusica.play()

"""
Detiene la música.
"""
func pararMusica() -> void:
	reproductorMusica.stop()

"""
Ajusta el volumen global de un bus de audio específico (Master, Música o Efectos).
Calcula y mutéa automáticamente la salida si el volumen cae por debajo del umbral mínimo
para optimizar los recursos del motor, y lo guarda en el disco.
"""
func cambiarSonido(canalVolumen: String, nuevoValor: float) -> void:
	# Mutea si el volumen es casi cero para ahorrar recursos
	AudioServer.set_bus_mute(AudioServer.get_bus_index(canalVolumen), nuevoValor <= 0.003)
	
	# Convierte el valor lineal del slider a escala logarítmica de decibelios
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(canalVolumen), linear_to_db(nuevoValor))
	guardarConfiguracion()


# --- Interfaz en Juego y UI ---

"""
Alterna el estado de pausa del SceneTree. Afecta a todo el mundo del juego, 
enemigos y también pausa el bus musical para que el audio quede suspendido.
"""
func juegoPausado() -> void:
	if(get_tree().current_scene && get_tree().current_scene.scene_file_path == ESCENAS.get("Partida")):
		if !get_tree().paused:
			get_tree().paused = true
			reproductorMusica.stream_paused = true
		else:
			get_tree().paused = false
			reproductorMusica.stream_paused = false

"""
Muestra u oculta el menú flotante de pausa dentro del nivel.
Aplica animaciones de apertura/cierre sincronizadas con el congelamiento del SceneTree.
"""
func pausarPartida() -> void:
	if(get_tree().current_scene.scene_file_path == ESCENAS.get("Partida") and not eligiendoRecompensa and not confirmacionSinGuardar):
		var menuPausa = get_tree().current_scene.get_node_or_null("MenuPausa")
		
		if menuPausa:
			var animador = menuPausa.get_node("ColorRect/Panel") 
			
			if get_tree().paused:
				await animador.cerrar()
				menuPausa.hide()
				get_tree().paused = false
				
				# Reanudamos la música
				reproductorMusica.stream_paused = false 
			else:
				get_tree().paused = true
				
				# Congelamos la música
				reproductorMusica.stream_paused = true 
				menuPausa.show()
				animador.abrir()

"""
Genera notificaciones emergentes (Toasts) globales en la pantalla.
Crea el contenedor dinámicamente con bordes, sombreados, detecta si es un error 
(para teñirlo de rojo), y realiza una animación con Tween para que entre 
deslizándose desde el margen derecho, permanezca 3 segundos y salga.
"""
func mostrarMensajeTemporal(mensaje: String, es_error: bool = false) -> void:
	# 1. Cacheamos el árbol para no llamar a la API de C++ repetidas veces
	var arbol := get_tree()
	
	# 2. Esperamos a que el motor asigne la nueva escena
	while arbol.current_scene == null:
		await arbol.process_frame
		
	# 3. Cacheamos la escena ahora que sabemos que existe
	var escena_actual := arbol.current_scene
	
	# 4. Comprobamos si está lista usando nuestra variable local
	if not escena_actual.is_node_ready():
		await escena_actual.ready

	# 5. Buscamos el panel usando la misma variable optimizada
	var toast_panel := escena_actual.get_node_or_null("ToastContainer")

	if toast_panel != null:
		var etiqueta: Label = toast_panel.get_child(0)

		# Detenemos cualquier animación anterior si se lanza otro mensaje rápido
		if _tween and _tween.is_running():
			_tween.kill()

		# Preparamos el texto
		etiqueta.text = mensaje

		# --- 1. DISEÑO VISUAL (StyleBoxFlat) ---
		var estilo := StyleBoxFlat.new()
		
		# Es error si se pasó el parámetro 'true' O si el mensaje contiene la palabra "error"
		if es_error or mensaje.to_upper().contains("ERROR"):
			estilo.bg_color = Color(0.85, 0.15, 0.15, 0.95)
			estilo.border_color = Color(0.5, 0.05, 0.05, 1.0)
		else:
			estilo.bg_color = Color(0.15, 0.7, 0.3, 0.95)
			estilo.border_color = Color(0.05, 0.4, 0.15, 1.0)
			
		estilo.border_width_bottom = 4
		estilo.corner_radius_top_left = 8
		estilo.corner_radius_top_right = 8
		estilo.corner_radius_bottom_left = 8
		estilo.corner_radius_bottom_right = 8
		estilo.shadow_color = Color(0.0, 0.0, 0.0, 0.4)
		estilo.shadow_size = 6
		estilo.shadow_offset = Vector2(0, 4)
		estilo.content_margin_left = 20
		estilo.content_margin_right = 20
		estilo.content_margin_top = 12
		estilo.content_margin_bottom = 12
		
		toast_panel.add_theme_stylebox_override("panel", estilo)
		# ----------------------------------------

		# --- 2. ANIMACIÓN LATERAL (Tween) ---
		toast_panel.show()
		
		# Forzamos al panel a recalcular su tamaño basándose en el nuevo texto
		toast_panel.reset_size()
		
		# Calculamos las coordenadas exactas de la pantalla
		var ancho_pantalla := get_viewport().get_visible_rect().size.x
		var margen_derecho := 20 # Espacio entre el panel y el borde derecho de la pantalla
		
		var posicion_visible_x : float = ancho_pantalla - toast_panel.size.x - margen_derecho
		var posicion_oculta_x := ancho_pantalla + 50 # Totalmente fuera de la pantalla por la derecha
		
		# Estado inicial: Fuera de la pantalla y transparente
		toast_panel.position.x = posicion_oculta_x
		toast_panel.modulate.a = 0.0

		_tween = create_tween()
		
		# FASE 1: Entrar deslizando desde la derecha (opacidad y movimiento en paralelo)
		_tween.tween_property(toast_panel, "modulate:a", 1.0, 0.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		_tween.parallel().tween_property(toast_panel, "position:x", posicion_visible_x, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		
		# FASE 2: Mantenerse visible en pantalla
		_tween.tween_interval(3.0) 
		
		# FASE 3: Salir deslizando de vuelta hacia la derecha
		_tween.tween_property(toast_panel, "modulate:a", 0.0, 0.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		_tween.parallel().tween_property(toast_panel, "position:x", posicion_oculta_x, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		
		# FASE 4: Ocultar el nodo para no consumir recursos
		_tween.tween_callback(toast_panel.hide)
		# -----------------------------------


# --- Configuración y Preferencias ---

"""
Función principal de inicialización de la configuración.
Establece las rutas correctas (`user://` y relativas con lógica específica para Mac/Windows), 
crea los directorios si no existen, lee el JSON del disco y vuelca las configuraciones gráficas,
de audio y de progresión en las variables de memoria.
"""
func obtenerConfiguracion() -> void:
	var rutaFinal: String
	
	if OS.has_feature("editor"):
		# 1. Cuando pruebas el juego dentro de Godot
		rutaBase = ProjectSettings.globalize_path("res://")
		rutaFinal = rutaBase.path_join("Datos")
	else:
		# 2. Cuando el juego ya está exportado
		if OS.get_name() == "macOS":
			# En Mac, escapamos de la carpeta invisible "Juego.app/Contents/MacOS/"
			rutaBase = OS.get_executable_path().get_base_dir().get_base_dir().get_base_dir().get_base_dir()
		else:
			# En Windows y Linux, la base es directamente la carpeta del ejecutable
			rutaBase = OS.get_executable_path().get_base_dir()
			
		rutaFinal = rutaBase.path_join("Datos")
	
	carpetaDatos = rutaFinal
	
	if !DirAccess.dir_exists_absolute(rutaFinal):
		DirAccess.make_dir_recursive_absolute(rutaFinal)
	
	if !archivoConfiguracion:
		archivoConfiguracion = rutaFinal.path_join("Configuracion.json")
	
	if !archivoPartida:
		archivoPartida = rutaFinal.path_join("Partida.json")
	
	if FileAccess.file_exists(archivoConfiguracion):
		var json := leerConfiguracion()
		var parsed: Variant = JSON.parse_string(json) if json != "" else null
		
		if parsed != null and parsed is Dictionary:
			var configuracionActual: Dictionary = parsed
			resolucion = Vector2i(configuracionActual["resolucion_x"], configuracionActual["resolucion_y"])
			fps = configuracionActual["fps"]
			desbloqueables = configuracionActual.get("desbloqueables", 1)
			
			AudioServer.set_bus_mute(AudioServer.get_bus_index("Master"), configuracionActual["volumen_master"] <= 0.003)
			AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Master"), linear_to_db(configuracionActual["volumen_master"]))
			AudioServer.set_bus_mute(AudioServer.get_bus_index("Musica"), configuracionActual["volumen_musica"] <= 0.003)
			AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Musica"), linear_to_db(configuracionActual["volumen_musica"]))
			AudioServer.set_bus_mute(AudioServer.get_bus_index("Efectos"), configuracionActual["volumen_efectos"] <= 0.003)
			AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Efectos"), linear_to_db(configuracionActual["volumen_efectos"]))
	
	guardarConfiguracion()
	resolucionActual = resolucion
	fpsActual = fps
	aplicarConfiguracion()

"""
Cambia temporalmente la resolución en memoria al modificar un selector. 
No la aplica hasta ser confirmado.
"""
func resolucionPersonalizada(index: int) -> void:
	resolucion = RESOLUCIONES[index]
	existenCambios()

"""
Cambia temporalmente los FPS en memoria al modificar un selector. 
No se aplica hasta ser confirmado.
"""
func fpsPersonalizados(index: int) -> void:
	fps = FOTOGRAMASSEGUNDO[index]
	existenCambios()

"""
Verifica si los ajustes temporales seleccionados difieren de los aplicados actualmente.
Si hay diferencias, activa la bandera 'cambiosPendientes'.
"""
func existenCambios() -> void:
	if(resolucionActual != resolucion || fpsActual != fps):
		if(!cambiosPendientes):
			cambiosPendientes = true
	else:
		cancelarAjustesPersonalizados()

"""
Revierte los ajustes a los valores que están actualmente en uso (Cancelación).
"""
func cancelarAjustesPersonalizados() -> void:
	resolucion = resolucionActual
	fps = fpsActual
	noExistenCambios()

"""
Aplica físicamente la resolución de la ventana y el límite de FPS al motor de renderizado de Godot.
Dependiendo de la resolución, activa o desactiva el modo Pantalla Completa.
"""
func aplicarConfiguracion() -> void:
	if(resolucion != resolucionPredeterminada):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_size(resolucion)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		resolucion = resolucionPredeterminada
		
	get_viewport().size = resolucion
	Engine.max_fps = fps
	resolucionActual = resolucion
	fpsActual = fps
	
	centrarVentana()
	noExistenCambios()

"""
Extrae los valores de configuración de la memoria, los introduce en un Diccionario,
les aplica la firma de seguridad (HMAC) y los escribe directamente en disco sobre el archivo JSON.
"""
func guardarConfiguracion() -> void:
	guardandoDatos = true
	nuevoPersonaje = false
	var datos = {}
	
	if(FileAccess.file_exists(archivoConfiguracion)):
		datos = actualizarConfiguracion()
	else:
		# Valores por defecto en caso de crear el archivo desde cero
		resolucion = Vector2i(1920,1080)
		fps = 60
		datos = {
		"resolucion_x": float(resolucion.x),
		"resolucion_y": float(resolucion.y),
		"fps": float(fps),
		"volumen_master": db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Master"))),
		"volumen_musica": db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Musica"))),
		"volumen_efectos": db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Efectos"))),
		"desbloqueables": 1.0
		}
		
	if datos.is_empty():
		datos = {
		"resolucion_x": resolucion.x,
		"resolucion_y": resolucion.y,
		"fps": fps,
		"volumen_master": db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Master"))),
		"volumen_musica": db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Musica"))),
		"volumen_efectos": db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Efectos"))),
		"desbloqueables": desbloqueables
		}
		
	var archivo = FileAccess.open(archivoConfiguracion, FileAccess.WRITE)
	archivo.store_line(_firmarDatos(datos))
	archivo.close()
	
	guardandoDatos = false
	aplicarConfiguracion()

"""
Fusiona los ajustes que existen actualmente en el disco con los que han 
cambiado en memoria, manteniendo la persistencia de datos no alterados.
"""
func actualizarConfiguracion() -> Dictionary:
	var json := leerConfiguracion()
	var parsed: Variant = JSON.parse_string(json) if json != "" else null
	var contenidoJson: Dictionary = {}
	
	if parsed != null and parsed is Dictionary:
		contenidoJson = parsed
		contenidoJson.erase(_FIRMA_CAMPO)
		var nuevosDatos = {
			"resolucion_x": float(resolucion.x),
			"resolucion_y": float(resolucion.y),
			"fps": float(fps),
			"volumen_master": db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Master"))),
			"volumen_musica": db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Musica"))),
			"volumen_efectos": db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Efectos"))),
			"desbloqueables": desbloqueables
		}
		
		# Reemplaza en el diccionario principal solo aquellos valores que difieren
		for clave in nuevosDatos:
			if contenidoJson.get(clave) != nuevosDatos[clave]:
				contenidoJson[clave] = nuevosDatos[clave]
				
		resolucion = Vector2i(contenidoJson["resolucion_x"], contenidoJson["resolucion_y"])
		fps = contenidoJson["fps"]
		desbloqueables = contenidoJson.get("desbloqueables", 1)
		
	return contenidoJson

"""
Abre el JSON físico, extrae el texto y valida su firma.
Si detecta que el archivo fue modificado manualmente (corrupto), lo borra
y restablece todo a valores predeterminados de fábrica de forma punitiva.
"""
func leerConfiguracion() -> String:
	var archivoLectura = FileAccess.open(archivoConfiguracion, FileAccess.READ)
	var contenido = archivoLectura.get_as_text()
	archivoLectura.close()
	
	if not _verificarFirma(contenido):
		DirAccess.remove_absolute(archivoConfiguracion)
		contenido = ""
		mensajeToastPendiente = "ERROR: Archivo de configuración corrupto, configuración restablecida."
		
	return contenido

"""
Resetea el booleano indicador de cambios.
"""
func noExistenCambios() -> void:
	if(cambiosPendientes):
		cambiosPendientes = false


# --- Sistema de Guardado y Carga de Partida ---

"""
Inserta en la Base de Datos un usuario inicial por defecto llamado "Invitado".
"""
func insertarUsuarioPredeterminado() -> void:
	Dao.insertarJugador("Invitado")

"""
Elimina el archivo físico del guardado intermedio de una partida (.json)
si el usuario aborta o completa la run.
"""
func borrarArchivoPartida() -> void:
	if(FileAccess.file_exists(archivoPartida)):
		DirAccess.remove_absolute(archivoPartida)

"""
Escanea todo el árbol de nodos de la Partida activa y extrae la información en tiempo real
(posiciones, estadísticas, timers, listado de enemigos instanciados y su vida).
Reúne toda la información en diccionarios anidados preparándolos para ser firmados
y escritos a disco, además gestiona la lógica de desbloqueables en base a hitos de rendimiento.
"""
func _recogerDatosPartida() -> void:
	# Corremos en hilo secundario — solo acceso a datos ya calculados, sin modificar nodos
	guardandoDatos = true
	var escena := get_tree().current_scene 
	var jugador: Node = escena.get_node_or_null("Personaje")
	
	# Comprobaciones de Hit milestones para Desbloqueables
	match desbloqueables:
		1.0:
			if escena.tiempo >= 900.0 && jugador.puntuacion >= 25200:
				desbloqueables = 2.0
				nuevoPersonaje = true
		2.0:
			if escena.tiempo <= 600.0 && jugador.nivel >= 30:
				desbloqueables = 0.0
				nuevoPersonaje = true
	
	if nuevoPersonaje:
		mensajeToastPendiente = "Has desbloqueado un nuevo personaje"
		guardarConfiguracion()
	
	var datos := {}
	
	if jugador:
		# Volcado de las estadísticas del Jugador
		datos["jugador"] = {
		"posicion_x":            jugador.global_position.x,
		"posicion_y":            jugador.global_position.y,
		"vida":                  jugador.vida,
		"vidaMaxima":            jugador.vidaMaxima,
		"ataque":                jugador.ataque,
		"puntuacion":            jugador.puntuacion,
		"nivel":                 jugador.nivel,
		"experienciaActual":     jugador.experienciaActual,
		"experienciaNecesitada": jugador.experienciaNecesitada,
		"multiplicadorDanho":    jugador.multiplicadorDanho,
		"velocidad":             jugador.velocidad,
		"velocidadDisparo":      jugador.velocidadDisparo,
		"personajeUtilizado": personajeUtilizado,
		"nombreJugador": nombreJugador,
		}

		# Volcado de la lógica de Spawners y Tiempo
		datos["partida"] = {
		"tiempo":                  escena.tiempo,
		"multiplicadorVida":       escena._multiplicadorVida,
		"multiplicadorDanho":      escena._multiplicadorDanho,
		"multiplicadorVelocidad":  escena._multiplicadorVelocidad,
		"siguienteComprobacion":   escena._siguienteComprobacion,
		}

		# Serialización manual de la cuadrícula de Enemigos presentes en el mapa
		var enemigos := []
		for enemigo in get_tree().get_nodes_in_group("Enemigo"):
			var sprite: AnimatedSprite2D = _buscarSprite(enemigo)
			var animacion: String = String(sprite.animation) if sprite else ""
			var tipo: String = animacion.replace("Movimiento_", "") if animacion != "" else "Duende"
			enemigos.append({
				"posicion_x": enemigo.global_position.x,
				"posicion_y": enemigo.global_position.y,
				"vida":       enemigo._vida,
				"danho":      enemigo._danho,
				"velocidad":  enemigo._velocidad,
				"tipo":       tipo,
			})
		datos["enemigos"] = enemigos

		# Serialización manual del loot en el suelo
		var recompensas := []
		for r in get_tree().get_nodes_in_group("Recompensa"):
			recompensas.append({
				"posicion_x": r.global_position.x,
				"posicion_y": r.global_position.y,
				"tipo":       r._tipo,
			})
		datos["recompensas"] = recompensas
	
	datosPartidaGuardado = datos

"""
Función de utilidad iterativa para buscar específicamente el nodo visual 
(AnimatedSprite2D) dentro de las ramas hijas de un Enemigo, necesario 
para extraer su 'tipo' en base a la animación que reproduce.
"""
func _buscarSprite(nodo: Node) -> AnimatedSprite2D:
	var resultado: AnimatedSprite2D = null
	var i: int = 0
	
	while i < nodo.get_child_count() and resultado == null:
		if nodo.get_child(i) is AnimatedSprite2D:
			resultado = nodo.get_child(i)
		i += 1
		
	return resultado

"""
Cuando un jugador edita su nombre en el Historial a través del DAO, 
esta función busca el archivo intermedio de Partida Activa (.json) y sincroniza 
el cambio del nombre firmando de nuevo el archivo para que no se corrompa la carga cruzada.
"""
func actualizarNombreEnPartida(nombre_antiguo: String, nombre_nuevo: String) -> void:
	if FileAccess.file_exists(archivoPartida):
		var archivo := FileAccess.open(archivoPartida, FileAccess.READ)
		if archivo != null:
			var texto := archivo.get_as_text()
			archivo.close()

			if _verificarFirmaAnidada(texto):
				var datos: Variant = JSON.parse_string(texto)
				if datos is Dictionary:
					datos.erase(_FIRMA_CAMPO)
					
					# Reemplazo en profundidad y re-firma
					if datos.get("jugador", {}).get("nombreJugador", "") == nombre_antiguo:
						datos["jugador"]["nombreJugador"] = nombre_nuevo
						var archivoEscritura := FileAccess.open(archivoPartida, FileAccess.WRITE)
						if archivoEscritura != null:
							archivoEscritura.store_string(_firmarDatosAnidados(datos))
							archivoEscritura.close()


# --- Seguridad, Criptografía y Firmas Digitales ---

"""
Genera un Hash HMAC-SHA256 utilizando la clave maestra secreta de la aplicación
mezclada con la información plana (JSON string) del archivo a proteger.
"""
func _calcularFirma(contenido: String) -> String:
	var hmac := HMACContext.new()
	hmac.start(HashingContext.HASH_SHA256, _FIRMA_CLAVE.to_utf8_buffer())
	hmac.update(contenido.to_utf8_buffer())
	return hmac.finish().hex_encode()

"""
Sella diccionarios lineales. Toma los datos, elimina firmas antiguas, ordena alfabéticamente 
las claves (vital para que el stringify siempre produzca el mismo resultado), 
calcula el Hash e inyecta la firma en un nuevo campo.
"""
func _firmarDatos(datos: Dictionary) -> String:
	var copia: Dictionary = datos.duplicate()
	copia.erase(_FIRMA_CAMPO)
	
	var claves: Array = copia.keys()
	claves.sort() # El ordenado alfabético es indispensable en sistemas de hashing con JSON
	
	var ordenado: Dictionary = {}
	for clave in claves:
		ordenado[String(clave)] = copia[clave]
		
	var contenido := JSON.stringify(ordenado)
	ordenado[_FIRMA_CAMPO] = _calcularFirma(contenido)
	
	return JSON.stringify(ordenado, "\t")

"""
Comprueba la validez de un diccionario simple firmado.
Extrae la firma incrustada, recrea el archivo ordenado alfabéticamente, lo vuelve a hashear 
y comprueba si el cálculo coincide con el sello original para detectar manipulaciones (Hacks).
"""
func _verificarFirma(texto: String) -> bool:
	var datos: Variant = JSON.parse_string(texto)
	var resultado: bool = false
	
	if datos != null and datos is Dictionary:
		var dict: Dictionary = datos
		if dict.has(_FIRMA_CAMPO):
			var firmaGuardada: String = dict[_FIRMA_CAMPO]
			var copia: Dictionary = dict.duplicate()
			copia.erase(_FIRMA_CAMPO)
			
			var claves: Array = copia.keys()
			claves.sort()
			
			var ordenado: Dictionary = {}
			for clave in claves:
				ordenado[String(clave)] = copia[clave]
				
			var contenido := JSON.stringify(ordenado)
			resultado = _calcularFirma(contenido) == firmaGuardada
			
	return resultado

"""
Variante del firmador para Diccionarios Complejos (Multinivel/Anidados), como los de 
la Partida Activa. Usa duplicados profundos (`duplicate(true)`) y manipulación de strings 
directa sobre el final del JSON para inyectar la firma sin corromper la jerarquía.
"""
func _firmarDatosAnidados(datos: Dictionary) -> String:
	var copia := datos.duplicate(true)
	copia.erase(_FIRMA_CAMPO)
	
	var contenido := JSON.stringify(copia, "\t")
	var firma := _calcularFirma(contenido)
	
	# Busca el corchete de cierre principal e inserta la firma justo antes
	var pos := contenido.rfind("\n}")
	return contenido.left(pos) + ",\n\t\"" + _FIRMA_CAMPO + "\": \"" + firma + "\"\n}"

"""
Verificador especializado en diccionarios complejos.
Recorta manualmente la cadena final del string firmado, extrae el hash inyectado
y recalcula el resto para comprobar su integridad.
"""
func _verificarFirmaAnidada(texto: String) -> bool:
	var datos: Variant = JSON.parse_string(texto)
	var resultado: bool = false
	
	if datos != null and datos is Dictionary and datos.has(_FIRMA_CAMPO):
		var firmaGuardada: String  = datos[_FIRMA_CAMPO]
		
		# Recrea el fragmento de texto exacto a extirpar
		var firma_entry := ",\n\t\"" + _FIRMA_CAMPO + "\": \"" + firmaGuardada + "\""
		var contenido   := texto.replace(firma_entry, "")
		
		resultado = _calcularFirma(contenido) == firmaGuardada
		
	return resultado

"""
Transforma la const _DB_CLAVE en un búfer de 32 bytes (256 bits) compatible 
con el algoritmo criptográfico AES de Godot.
"""
func _claveDB() -> PackedByteArray:
	return _DB_CLAVE.sha256_buffer()

"""
Motor de cifrado asimétrico completo para Base de Datos SQLite.
Genera un vector de inicialización aleatorio (IV), aplica Padding PKCS7 a los datos crudos, 
encripta todo usando AES-CBC y sella el archivo final empaquetando cabecera de tamaño, 
el IV, el blob encriptado y una firma HMAC-SHA256 final en la cola para su autenticación.
"""
func _cifrarDB(data: PackedByteArray) -> PackedByteArray:
	var iv := Crypto.new().generate_random_bytes(16)
	var padded := _pkcs7_pad(data)
	
	var aes := AESContext.new()
	aes.start(AESContext.MODE_CBC_ENCRYPT, _claveDB(), iv)
	var cifrado: PackedByteArray = aes.update(padded)
	aes.finish()

	var resultado := PackedByteArray()
	# Preparamos la cabecera (4 bytes para tamaño exacto pre-padding)
	resultado.resize(4)
	resultado.encode_s32(0, data.size())
	
	# Inyectamos vector e información
	resultado.append_array(iv)
	resultado.append_array(cifrado)
	
	# Sello criptográfico final
	var hmac := HMACContext.new()
	hmac.start(HashingContext.HASH_SHA256, _FIRMA_CLAVE.to_utf8_buffer())
	hmac.update(resultado)
	var firma := hmac.finish()
	
	resultado.append_array(firma)
	
	return resultado

"""
Proceso inverso: Extrae el sello HMAC del final del blob binario, valida su autenticidad.
Si pasa, desgrana la cabecera, extrae el IV, decodifica AES-CBC, y recorta el Padding
para devolver el formato SQLite funcional. Borra todo si la firma es falsa.
"""
func _descifrarDB(raw: PackedByteArray) -> PackedByteArray:
	var descifrado := PackedByteArray()

	# Un archivo válido siempre tendrá como mínimo la cabecera, el IV y el Hash (4+16+32 bytes = 52)
	if raw.size() >= 52:
		var limite_datos := raw.size() - 32
		var datos_cifrados := raw.slice(0, limite_datos)
		var firma_guardada := raw.slice(limite_datos)

		var hmac := HMACContext.new()
		hmac.start(HashingContext.HASH_SHA256, _FIRMA_CLAVE.to_utf8_buffer())
		hmac.update(datos_cifrados)
		var firma_calculada := hmac.finish()

		if firma_calculada == firma_guardada:
			var tam_original := datos_cifrados.decode_s32(0)
			var iv := datos_cifrados.slice(4, 20)
			var cifrado := datos_cifrados.slice(20)
			
			var aes := AESContext.new()
			aes.start(AESContext.MODE_CBC_DECRYPT, _claveDB(), iv)
			var resultado: PackedByteArray = aes.update(cifrado)
			aes.finish()
			
			descifrado = resultado.slice(0, tam_original)
		else:
			mensajeToastPendiente = "ERROR: Base de datos corrupta, se han restablecido todos los datos."
			
	return descifrado

"""
Aplica relleno (Padding PKCS#7) a la información plana para hacerla múltiplo de 16 bytes,
requisito matemático estricto del algoritmo de bloque AES.
"""
func _pkcs7_pad(data: PackedByteArray) -> PackedByteArray:
	var pad_len := 16 - (data.size() % 16)
	var padded := data.duplicate()
	for i in pad_len:
		padded.append(pad_len)
	return padded


# --- Gestión SQLite de Base de Datos ---

"""
Construye y administra el ciclo de vida de la Base de Datos Historial en el motor de SQLite.
Comprueba en disco si existe el fichero binario encriptado (.bin), lo desencripta y vuelca
su información sobre un archivo .tmp para poder ser modificado rápidamente en RAM/SSD.
Configura el modo de escritura secuencial (WAL) para maximizar el rendimiento.
"""
func configurarBaseDeDatos() -> void:
	db = SQLite.new()
	db.path            = "user://Historial.tmp"
	db.verbosity_level = SQLite.QUIET
	
	var ruta_cifrada   := carpetaDatos.path_join(_DB_RUTA_CIFRADA)
	var es_db_valida   := false

	# Busca si el contenedor encriptado existe
	if FileAccess.file_exists(ruta_cifrada):
		var archivo := FileAccess.open(ruta_cifrada, FileAccess.READ)
		var raw     := archivo.get_buffer(archivo.get_length())
		archivo.close()

		# Desencriptación e intento de lectura
		var buffer: PackedByteArray = _descifrarDB(raw)
		
		if buffer.size() >= 16:
			var cabecera = buffer.slice(0, 16).get_string_from_ascii()
			
			# Comprueba los Magic Bytes de SQLite para confirmar que la DB no se ha corrompido
			if cabecera.begins_with("SQLite format 3"):
				es_db_valida = true
				
				# Es válida, así que la volcamos al temporal
				_limpiarTmp()
				var tmp := FileAccess.open("user://Historial.tmp", FileAccess.WRITE)
				if tmp != null:
					tmp.store_buffer(buffer)
					tmp.close()

	# --- GESTIÓN DE APERTURA ---
	if es_db_valida:
		db.open_db()
	else:
		# Si llegamos aquí, o no existía, o el hacker la rompió. Hacemos limpieza total (destrucción).
		if FileAccess.file_exists(ruta_cifrada):
			DirAccess.remove_absolute(ruta_cifrada)
		
		_limpiarTmp()
		db.open_db()
		_crearEsquema()

	# --- CONFIGURACIÓN DE RENDIMIENTO ---
	# Permite usar Constraints y Foreign Keys
	db.query("PRAGMA foreign_keys = ON")
	# El Journal mode WAL y sync NORMAL aumentan brutalmente la velocidad y evitan corrupción por cortes de luz
	db.query("PRAGMA journal_mode = WAL")
	db.query("PRAGMA synchronous = NORMAL")

	# Le pasamos la conexión abierta al DAO (Data Access Object)
	Dao.inicializar(db)

"""
Proceso inverso del setup: Vuelca el archivo en memoria (temporal) hacia un archivo cifrado en disco.
Trunca el WAL (fusiona logs de base de datos) para un archivo limpio, lee los bytes, 
comprueba doblemente la integridad para no pisar una base sana con una corrupta, 
reaplica criptografía AES y sella el archivo.
"""
func guardarDB() -> void:
	guardandoDatos = true
	var db_integra := true
	var ruta := carpetaDatos.path_join(_DB_RUTA_CIFRADA)

	# Safety Check: ¿El archivo base sigue siendo íntegro antes de reescribirlo?
	if FileAccess.file_exists(ruta):
		var archivo_lectura := FileAccess.open(ruta, FileAccess.READ)
		if archivo_lectura != null:
			var raw_actual := archivo_lectura.get_buffer(archivo_lectura.get_length())
			archivo_lectura.close()

			var comprobacion := _descifrarDB(raw_actual)
			if comprobacion.is_empty():
				db_integra = false
	
	if db_integra:
		# Fuerza a SQLite a fusionar los archivos shm y wal en el tmp principal
		db.query("PRAGMA wal_checkpoint(TRUNCATE);")

		var raw_file := FileAccess.open("user://Historial.tmp", FileAccess.READ)
		if raw_file != null:
			var raw: PackedByteArray = raw_file.get_buffer(raw_file.get_length())
			raw_file.close()

			if not raw.is_empty():
				var cifrado := _cifrarDB(raw)
				var archivo_escritura := FileAccess.open(ruta, FileAccess.WRITE)
				
				if archivo_escritura != null:
					archivo_escritura.store_buffer(cifrado)
					archivo_escritura.close()
	else:
		# Bloque Punitivo: El archivo original de disco falló la auditoría (fue alterado externamente)
		mostrarMensajeTemporal("ERROR: Base de datos corrupta, se han restablecido todos los datos.", true)
		DirAccess.remove_absolute(ruta)
		
		# 1. PRIMERO cerramos la conexión para quitar el candado del sistema operativo
		db.close_db() 
		
		# 2. AHORA SÍ destruimos los archivos temporales de forma definitiva
		_limpiarTmp() 
		
		# 3. Volvemos a abrir para generar un archivo .tmp totalmente virgen
		db.open_db()
		
		# 4. Reconstruimos las tablas
		_crearEsquema()
		
		# 5. Volvemos a inyectar al jugador Invitado para no romper el juego
		insertarUsuarioPredeterminado()
		
	guardandoDatos = false

"""
Itera borrando los archivos auxiliares que SQLite crea en el disco al funcionar.
Si el motor está corriendo, usa sufijos (-shm y -wal), y todos deben limpiarse 
para asegurar reseteos limpios.
"""
func _limpiarTmp() -> void:
	var base := OS.get_user_data_dir()
	for sufijo in ["", "-shm", "-wal"]:
		var ruta := base.path_join("Historial.tmp" + sufijo)
		if FileAccess.file_exists(ruta):
			DirAccess.remove_absolute(ruta)

"""
Inyecta el esquema de tablas (DDL) si no existe. 
Relaciones 1 a N de Jugador (clave Foránea) hacia Historial, protegidas con 'CASCADE'.
"""
func _crearEsquema() -> void:
	db.query("""
		CREATE TABLE IF NOT EXISTS Jugador (
			idJugador INTEGER PRIMARY KEY AUTOINCREMENT,
			nombre TEXT NOT NULL UNIQUE
		)
	""")
	
	db.query("""
		CREATE TABLE IF NOT EXISTS Historial (
			idHistorial INTEGER PRIMARY KEY AUTOINCREMENT,
			nombreJugador TEXT NOT NULL,
			personajeUtilizado TEXT,
			puntuacion INTEGER,
			duracion TEXT,
			fecha TEXT,
			FOREIGN KEY (nombreJugador) REFERENCES Jugador(nombre)
				ON DELETE CASCADE ON UPDATE CASCADE
		)
	""")
	
	guardarDB()

"""
Rutina de simulación y testing diseñada para poner a prueba tu sistema criptográfico.
Hace una copia local del TMP, emula inyecciones SQL maliciosas, empaqueta AES-CBC correctamente 
pero con una firma de Hash errónea, y lo inyecta como si el usuario hubiera manipulado 
el Save para testear el sistema anticheat (`_descifrarDB`).
"""
func _simular_hackeo_inteligente() -> void:
	var hackeo_completado := false
	
	# 1. Verificamos que la BD temporal exista para poder copiarla
	if FileAccess.file_exists("user://Historial.tmp"):
		DirAccess.copy_absolute("user://Historial.tmp", "user://Hacked.tmp")
		
		# 2. El hacker modifica la BD a su antojo
		var db_hacker := SQLite.new()
		db_hacker.path = "user://Hacked.tmp"
		db_hacker.open_db()
		
		# Simulamos inyectar un usuario con puntuación imposible
		db_hacker.query("INSERT INTO Historial (nombreJugador, puntuacion) VALUES ('HackerMan', 999999);")
		db_hacker.close_db()
		
		# 3. El hacker lee su BD modificada
		var archivo_hack := FileAccess.open("user://Hacked.tmp", FileAccess.READ)
		if archivo_hack != null:
			var raw_hack := archivo_hack.get_buffer(archivo_hack.get_length())
			archivo_hack.close()
			
			# 4. El hacker cifra los datos exactamente igual que tú (tiene tu _DB_CLAVE)
			var iv := Crypto.new().generate_random_bytes(16)
			var padded := _pkcs7_pad(raw_hack)
			
			var aes := AESContext.new()
			aes.start(AESContext.MODE_CBC_ENCRYPT, _claveDB(), iv)
			var cifrado := aes.update(padded)
			aes.finish()
			
			var archivo_hacker_final := PackedByteArray()
			archivo_hacker_final.resize(4)
			archivo_hacker_final.encode_s32(0, raw_hack.size())
			archivo_hacker_final.append_array(iv)
			archivo_hacker_final.append_array(cifrado)
			
			# 5. EL PROBLEMA DEL HACKER: No sabe generar tu firma secreta, inventa una de 32 bytes al azar
			var firma_falsa := "12345678901234567890123456789012".to_utf8_buffer()
			archivo_hacker_final.append_array(firma_falsa)
			
			# 6. Sobrescribe tu .bin original con su archivo hackeado
			var ruta_cifrada := carpetaDatos.path_join(_DB_RUTA_CIFRADA)
			var file_out := FileAccess.open(ruta_cifrada, FileAccess.WRITE)
			
			if file_out != null:
				file_out.store_buffer(archivo_hacker_final)
				file_out.close()
				hackeo_completado = true
		
		# Limpiamos el rastro del "hacker"
		if FileAccess.file_exists("user://Hacked.tmp"):
			DirAccess.remove_absolute("user://Hacked.tmp")
			
	if hackeo_completado:
		mostrarMensajeTemporal("¡Hackeo completado! DB modificada y recifrada con firma falsa.", false)
	else:
		mostrarMensajeTemporal("ERROR: Fallo al simular el hackeo. Asegúrate de que la DB existe primero.", true)
