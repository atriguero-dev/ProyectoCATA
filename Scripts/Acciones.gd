# Imports
extends Node

# --- Constantes ---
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
	"MusicaPartida" : "res://Sonidos/Musica/MusicaInicio.mp3"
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
var desbloqueables: int = 1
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

var _tween: Tween

# --- Funciones ---

# Inicialización del Singleton: Configura audio, carga ajustes y centra la ventana
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS # El singleton no se pausa nunca
	
	generarReproductor()
	obtenerConfiguracion()
	configurarBaseDeDatos()
	
	insertarUsuarioPredeterminado()
	
	centrarVentana()

func insertarUsuarioPredeterminado() -> void:
	
	Dao.insertarJugador("Invitado")

# Instancia una nueva escena y reemplaza la actual en el árbol de nodos
func cambiarEscena(escena) -> void:
	# DETECTAR SI VAMOS A LA PANTALLA DE CARGA:
	# Si la escena destino es la pantalla de carga, paramos la música.
	if (escena == ESCENAS.get("PantallaDeCarga")):
		pararMusica()

	# Cambio de música si se entra a la fase de juego (tu lógica original)
	if (get_tree().current_scene.scene_file_path == ESCENAS.get("Partida") && escena != ESCENAS.get("PantallaDeCarga") && escena != ESCENAS.get("Configuracion")):
		aplicarMusica(MUSICAS.get("MusicaPartida"))
		reproducirMusica()
	
	root = get_tree().root
	escenaAnterior = get_tree().current_scene
	root.remove_child(escenaAnterior)
	
	var nuevaEscena = load(escena).instantiate()
	root.add_child(nuevaEscena)
	get_tree().current_scene = nuevaEscena

func configurarBaseDeDatos() -> void:
	db = SQLite.new()
	db.path = carpetaDatos.path_join("Historial.db")
	
	if(db.open_db()):
		# Activa algunas funciones de sesion
		db.query("PRAGMA foreign_keys = ON")
		db.query("PRAGMA journal_mode = WAL")
		db.query("PRAGMA synchronous = NORMAL")
		
		Dao.inicializar(db)
		
		# Tabla Jugador
		var sqlJugador = """
			CREATE TABLE IF NOT EXISTS Jugador (
			idJugador INTEGER PRIMARY KEY AUTOINCREMENT,
			nombre TEXT NOT NULL UNIQUE
			)
			"""
		db.query(sqlJugador)

		# Tabla Historial
		var sqlHistorial = """
			CREATE TABLE IF NOT EXISTS Historial (
			idHistorial INTEGER PRIMARY KEY AUTOINCREMENT,
			nombreJugador TEXT NOT NULL,
			personajeUtilizado TEXT,
			puntuacion INTEGER,
			duracion TEXT,
			fecha TEXT,
			FOREIGN KEY (nombreJugador) REFERENCES Jugador(nombre) ON DELETE CASCADE ON UPDATE CASCADE
			)
			"""
		db.query(sqlHistorial)

# Gestiona el flujo hacia atrás o hacia la pantalla de carga desde la partida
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
			else:
				volverEscenaAnterior()
		else:
			volverEscenaAnterior()
	else:
		# Si salimos de partida, se prepara la vuelta al menú vía pantalla de carga
		proximaEscenaCarga = "" 
		cambiarEscena(ESCENAS.get("PantallaDeCarga"))

# Libera la escena actual y restaura la que estaba previamente en el root
func volverEscenaAnterior() -> void:
	if(escenaAnterior):
		
		if(escenaAnterior.scene_file_path == ESCENAS.get("ContinuarPartida")):
			escenaAnterior.queue_free()
			escenaAnterior = MENUPRINCIPAL.instantiate()
		
		root = get_tree().root
		get_tree().current_scene.queue_free()
		root.add_child(escenaAnterior)
		get_tree().current_scene = escenaAnterior
		escenaAnterior = null

# Limpia estados y carga el menú principal directamente
func volverMenuPrincipal() -> void:
	proximaEscenaCarga = ""
	get_tree().change_scene_to_packed(MENUPRINCIPAL)
	reproducirMusica()
	get_tree().paused = false # Asegura que el juego no quede pausado en el menú
	
	await get_tree().process_frame
	
	if mensajeToastPendiente != "":
		mostrarMensajeTemporal(mensajeToastPendiente)
		mensajeToastPendiente = ""

# Propaga el cierre de la ventana hacia el sistema de notificaciones
func salir() -> void:
	get_tree().root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST)

# Maneja eventos de sistema como la solicitud de cerrar el juego
func _notification(what: int) -> void:
	if(what == NOTIFICATION_WM_CLOSE_REQUEST):
		guardarConfiguracion() # Guarda antes de salir
		if(!db.query("PRAGMA get_autocommit;")):
			db.query("COMMIT;")
		db.close_db()
		get_tree().quit()

# Detecta la tecla ESC (ui_cancel) para pausar o retroceder
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if(!ventanaConfirmacion):
			if(get_tree().current_scene.scene_file_path != ESCENAS.get("Partida")):
				comprobarEscenaAnterior()
			else:
				if !personajeMuerto:
					pausarPartida()

# Muestra/Oculta el menú de pausa dentro de la partida
func pausarPartida() -> void:
	if(get_tree().current_scene.scene_file_path == ESCENAS.get("Partida")):
		var menuPausa = get_tree().current_scene.get_node_or_null("MenuPausa")
		if(menuPausa.visible):
			menuPausa.hide()
			juegoPausado()
		else:
			juegoPausado()
			menuPausa.show()

# Alterna el estado de pausa del motor (SceneTree)
func juegoPausado() -> void:
	if(get_tree().current_scene && get_tree().current_scene.scene_file_path == ESCENAS.get("Partida")):
		get_tree().paused = !get_tree().paused
	else:
		get_tree().paused = false

# --- Funciones de configuración y sonido ---

# Lee el JSON de ajustes y asigna los valores a las variables del sistema
func obtenerConfiguracion() -> void:
	if OS.has_feature("editor"):
		rutaBase = ProjectSettings.globalize_path("res://")
	else:
		rutaBase = OS.get_executable_path().get_base_dir()

	var rutaFinal: String
	if OS.has_feature("editor"):
		rutaFinal = ProjectSettings.globalize_path("res://").path_join("Datos")
	else:
		rutaFinal = OS.get_executable_path().get_base_dir().path_join("Datos")
	
	carpetaDatos = rutaFinal
	
	if !DirAccess.dir_exists_absolute(rutaFinal):
		DirAccess.make_dir_recursive_absolute(rutaFinal)
	
	if !archivoConfiguracion:
		archivoConfiguracion = rutaFinal.path_join("Configuracion.json")
	
	if !archivoPartida:
		archivoPartida = rutaFinal.path_join("Partida.json")
	
	if FileAccess.file_exists(archivoConfiguracion):
		var configuracionActual = JSON.parse_string(leerConfiguracion())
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

# Cambia temporalmente la resolución elegida
func resolucionPersonalizada(index: int) -> void:
	resolucion = RESOLUCIONES[index]
	existenCambios()

# Cambia temporalmente los FPS elegidos
func fpsPersonalizados(index: int) -> void:
	fps = FOTOGRAMASSEGUNDO[index]
	existenCambios()

# Verifica si los ajustes seleccionados difieren de los aplicados actualmente
func existenCambios() -> void:
	if(resolucionActual != resolucion || fpsActual != fps):
		if(!cambiosPendientes):
			cambiosPendientes = true
	else:
		cancelarAjustesPersonalizados()

# Revierte los ajustes a los valores que están actualmente en uso
func cancelarAjustesPersonalizados() -> void:
	resolucion = resolucionActual
	fps = fpsActual
	noExistenCambios()

# Aplica físicamente la resolución y los FPS al motor de Godot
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
	noExistenCambios()

# Coloca la ventana en el centro de la pantalla
func centrarVentana() -> void:
	DisplayServer.window_set_position(Vector2i((Vector2(resolucionPredeterminada - resolucion) / 2.0) + Vector2(DisplayServer.screen_get_position())))

# Escribe los ajustes actuales en el archivo JSON
func guardarConfiguracion() -> void:
	nuevoPersonaje = false
	var datos = {}
	if(FileAccess.file_exists(archivoConfiguracion)):
		datos = actualizarConfiguracion()
	else:
		# Valores por defecto si el archivo no existe
		resolucion = Vector2i(1920,1080)
		fps = 60
		datos = {
		"resolucion_x": resolucion.x,
		"resolucion_y": resolucion.y,
		"fps": fps,
		"volumen_master": db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Master"))),
		"volumen_musica": db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Musica"))),
		"volumen_efectos": db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Efectos"))),
		"desbloqueables": 1
		}
	var JsonString = JSON.stringify(datos, "\t")
	var archivo = FileAccess.open(archivoConfiguracion, FileAccess.WRITE)
	archivo.store_line(JsonString)
	archivo.close()
	aplicarConfiguracion()

# Fusiona los ajustes nuevos con los existentes en el archivo
func actualizarConfiguracion() -> Dictionary:
	var contenidoJson = JSON.parse_string(leerConfiguracion())
	var nuevosDatos = {
		"resolucion_x": resolucion.x,
		"resolucion_y": resolucion.y,
		"fps": fps,
		"volumen_master": db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Master"))),
		"volumen_musica": db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Musica"))),
		"volumen_efectos": db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Efectos"))),
		"desbloqueables": desbloqueables
	}
	for clave in nuevosDatos:
		if contenidoJson.get(clave) != nuevosDatos[clave]:
			contenidoJson[clave] = nuevosDatos[clave]
	resolucion = Vector2i(contenidoJson["resolucion_x"], contenidoJson["resolucion_y"])
	fps = contenidoJson["fps"]
	desbloqueables = contenidoJson.get("desbloqueables", 1)
	return contenidoJson

# Recupera el texto plano del archivo JSON
func leerConfiguracion() -> String:
	var archivoLectura = FileAccess.open(archivoConfiguracion, FileAccess.READ)
	var contenido = archivoLectura.get_as_text()
	archivoLectura.close()
	return contenido

# Resetea el flag de cambios pendientes
func noExistenCambios() -> void:
	if(cambiosPendientes):
		cambiosPendientes = false

# Prepara el nodo de audio y carga la música inicial
func generarReproductor() -> void:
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

# Carga un archivo de sonido en el reproductor
func aplicarMusica(musica) -> void:
	reproductorMusica.stream = load(musica)

func aplicarEfecto(sonido) -> void:
	var i := 0
	while i < reproductorEfectos.size() and reproductorEfectos[i].playing:
		i += 1
	if i < reproductorEfectos.size():
		reproductorEfectos[i].stream = load(sonido)
		reproductorEfectos[i].play()

# Inicia la reproducción del audio cargado
func reproducirMusica() -> void:
	reproductorMusica.play()

# Detiene el audio
func pararMusica() -> void:
	reproductorMusica.stop()

# Ajusta el volumen de un bus (Master, Musica, Efectos) y guarda en el archivo
func cambiarSonido(canalVolumen: String, nuevoValor: float) -> void:
	# Mutea si el volumen es casi cero para ahorrar recursos
	AudioServer.set_bus_mute(AudioServer.get_bus_index(canalVolumen), nuevoValor <= 0.003)
	# Convierte el valor a decibelios
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(canalVolumen), linear_to_db(nuevoValor))
	guardarConfiguracion()

func mostrarMensajeTemporal(mensaje: String) -> void:
	var mensajeTemporal = get_tree().current_scene.get_node("ToastLabel")

	if _tween and _tween.is_running():
		_tween.kill()

	mensajeTemporal.text = mensaje
	mensajeTemporal.modulate.a = 0
	mensajeTemporal.show()

	_tween = create_tween()
	_tween.tween_property(mensajeTemporal, "modulate:a", 1.0, 0.2)
	_tween.tween_interval(1.25)
	_tween.tween_property(mensajeTemporal, "modulate:a", 0.0, 0.5)
	_tween.tween_callback(mensajeTemporal.hide)

func borrarArchivoPartida() -> void:
	if(FileAccess.file_exists(archivoPartida)):
		DirAccess.remove_absolute(archivoPartida)

func _recogerDatosPartida() -> void:
	# Corremos en hilo secundario — solo acceso a datos ya calculados, sin nodos
	var escena := get_tree().current_scene  # lectura segura, no modifica árbol
	var jugador: Node = escena.get_node_or_null("Personaje")
	
	match desbloqueables:
		1:
			if escena.tiempo >= 900.0 && jugador.puntuacion >= 13500:
				desbloqueables = 2
				nuevoPersonaje = true
		2:
			if escena.tiempo <= 600.0 && jugador.nivel >= 30:
				desbloqueables = 0
				nuevoPersonaje = true
	
	if nuevoPersonaje:
		mensajeToastPendiente = "Has desbloqueado un nuevo personaje"
		guardarConfiguracion()
	
	var datos := {}
	
	if jugador:
		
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

		datos["partida"] = {
		"tiempo":                  escena.tiempo,
		"multiplicadorVida":       escena._multiplicadorVida,
		"multiplicadorDanho":      escena._multiplicadorDanho,
		"multiplicadorVelocidad":  escena._multiplicadorVelocidad,
		"siguienteComprobacion":   escena._siguienteComprobacion,
		}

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

		var recompensas := []
		for r in get_tree().get_nodes_in_group("Recompensa"):
			recompensas.append({
				"posicion_x": r.global_position.x,
				"posicion_y": r.global_position.y,
				"tipo":       r._tipo,
			})
		datos["recompensas"] = recompensas
	
	datosPartidaGuardado = datos

func _buscarSprite(nodo: Node) -> AnimatedSprite2D:
	var resultado: AnimatedSprite2D = null
	var i: int = 0
	while i < nodo.get_child_count() and resultado == null:
		if nodo.get_child(i) is AnimatedSprite2D:
			resultado = nodo.get_child(i)
		i += 1
	return resultado
