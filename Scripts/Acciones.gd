"""
Este Script es una clase autoload para las diferentes escenas.
Si se quiere tocar algo, unicamente agregar constantes tal cual se definen pero cambiando la ruta por la escena en cuestión.
"""
# Imports
extends Node

# Constantes
"""
Esta constante precarga el menú principal para evitar lecturas innecesarias de disco.
"""
const MenuPrincipal = preload("res://Escenas/MenuPrincipal.tscn")

const ArchivoConfiguracion = "res://Datos/Configuracion.json"

"""
Esta constante guarda todas las escenas con su respectiva ruta para su facil acceso al momento de necesitar alguna de estas.
De este modo se tienen todas las escenas en un mismo lugar las cuales se pueden acceder a su enlace mediante su clave igual al nombre de la escena.
"""
const escenas: Dictionary = {
	"Partida" : "res://Escenas/Partida.tscn",
	"PrepararPartida" : "res://Escenas/PrepararPartida.tscn",
	"Configuracion" : "res://Escenas/Configuracion.tscn",
	"Historial" : "res://Escenas/Historial.tscn",
	"PantallaDeCarga": "res://Escenas/PantallaDeCarga.tscn"
}

"""
Esta constante guarda todas las músicas con su respectiva ruta para su facil acceso al momento de necesitar alguna de estas.
De este modo se tienen todas las musicas en un mismo lugar las cuales se pueden acceder a su enlace mediante su clave igual al nombre de la música.
"""
const musicas: Dictionary = {
	"MusicaInicio" : "res://Sonidos/Musica/MusicaPrueba.mp3",
	"MusicaPartida" : "res://Sonidos/Musica/MusicaPrueba.mp3"
}

"""
Constante que guarda los valores de las resoluciones que se pueden aplicar.
"""
const resoluciones: Dictionary = {
	0 : Vector2i(1280, 720),
	1 : Vector2i(1920, 1080),
	2 : Vector2i(2560, 1440)
}

"""
Constante que guarda los valores de los fotogramas por segundo que se pueden aplicar.
"""
const fotogramasSegundo: Dictionary = {
	0 : 60,
	1 : 120,
	2 : 180,
	3 : 240,
	4 : 0
}

# Variables
"""
Estas variables son para aplicar y guardar posteriormente los datos relacionados con la pantalla y fps aplicables al juego entre otros.
"""
var resolucionPredeterminada = DisplayServer.screen_get_size(DisplayServer.window_get_current_screen())

var resolucion: Vector2i
var fps: int
var resolucionActual: Vector2i
var fpsActual: int

# Esta variable es para crear el reproductor de sonidos global para la musica
var reproductorMusica: Node = AudioStreamPlayer.new()
var escenaAnterior: Node
var root: Window
var cambiosPendientes: bool = false
var proximaEscenaCarga: String = ""
var guardarPartida: bool = false

"""
AL iniciar el juego se ejecutará antes que nada esta función para aplicar las diferentes configuraciones establecidas por el usuario anteriormente
"""
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	generarReproductor()
	obtenerConfiguracion()
	centrarVentana()

"""
Método que cambia de escena recibiendo la escena a la que se va a cambiar
"""
func cambiarEscena(escena) -> void:
	if (get_tree().current_scene.scene_file_path == escenas.get("PrepararPartida")):
		aplicarMusica(musicas.get("MusicaPartida"))
	
	root = get_tree().root
	
	escenaAnterior = get_tree().current_scene
	root.remove_child(escenaAnterior)
	
	var nuevaEscena = load(escena).instantiate()
	root.add_child(nuevaEscena)
	get_tree().current_scene = nuevaEscena

"""
Si es la partida vuelve al menu principal directamente guardando los datos de la partida, en caso de que sea la configuración comprueba si existen cambios.
En caso de existir cambios si aplicar, obtiene el pop-up de la confirmación de los ajustes, si dicha confirmación no se ha mostrado, lo muestra y en caso de que ya esté mostrada
significa que se ha pulsado la tecla Esc y se tomará como que quiere cancelar la aplicación de los ajustes volviendo a la escena anterior.
En caso de no haber cambios pendientes vuelve a la escena anterior directamente.
"""
func comprobarEscenaAnterior() -> void:
	if (!get_tree().current_scene.scene_file_path == escenas.get("Partida")):
		if(get_tree().current_scene.scene_file_path == escenas.get("Configuracion")):
			if(cambiosPendientes):
				var confirmarAjustes = get_tree().current_scene.get_node("ConfirmarAjustes")
				if(confirmarAjustes.visible):
					cancelarAjustesPersonalizados()
					confirmarAjustes.hide()
					volverEscenaAnterior()
				else:
					confirmarAjustes.show()
			else:
				volverEscenaAnterior()
		else:
			volverEscenaAnterior()
	else:
		cambiarEscena(escenas.get("PantallaDeCarga"))

"""
Función para volver a la escena anterior.
Comprueba si existe alguna escena sobre la que poder volver, si existe, obtiene la ruta padre, limpia la escena actual y agrega la escena anterior como hijo y la muestra.
Posteriormente la escena anerior se pone a null para evitar pantallas en blanco en algunos casos y vueltas a menús no deseados.
"""
func volverEscenaAnterior() -> void:
	if(escenaAnterior):
		root  = get_tree().root
	
		get_tree().current_scene.queue_free()
		root.add_child(escenaAnterior)
		get_tree().current_scene = escenaAnterior
		
		escenaAnterior = null

"""
Función para volver directamente al menú principal, esta función únicamente la usa de forma directa el botón para salir sin guardar.
El botón de guardar y salir también usa esta función pero antes guarda los datos en un archivo.
"""
func volverMenuPrincipal() -> void:
	if(get_tree().current_scene.scene_file_path == escenas.get("Partida")):
		aplicarMusica(musicas.get("MusicaInicio"))
	get_tree().change_scene_to_packed(MenuPrincipal)
	juegoPausado()

"""
Método para notificar que se va a salir del juego
"""
func salir() -> void:
	get_tree().root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST)

"""
La notificación recibida la compara con la notificación de salida, si son iguales sale del juego
"""
func _notification(what: int) -> void:
	if(what == NOTIFICATION_WM_CLOSE_REQUEST):
		guardarConfiguracion()
		get_tree().quit()

"""
Si se pulsa la tecla Esc comprueba si la escena es la partida para mostrar o esconder el menú de pausa o volver a la escena anterior.
"""
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if(!get_tree().current_scene.scene_file_path == escenas.get("Partida")):
			comprobarEscenaAnterior()
		else:
			pausarPartida()

"""
En caso de que la escena sea la de la partida, obtendrá el nodo del menú de pausa para mostrarlo y pausar el juego.
Al volver a comprobar, si el menú de pausa ya estaba visible, lo esconde y reanuda el juego.
"""
func pausarPartida() -> void:
	if(get_tree().current_scene.scene_file_path == escenas.get("Partida")):
		var menuPausa = get_tree().current_scene.get_node_or_null("MenuPausa")
		if(menuPausa.visible):
			menuPausa.hide()
			juegoPausado()
		else:
			juegoPausado()
			menuPausa.show()

"""
Pausa el juego si no lo está y viceversa.
"""
func juegoPausado() -> void:
	if(get_tree().current_scene && get_tree().current_scene.scene_file_path == escenas.get("Partida")):
		if(get_tree().paused):
			get_tree().paused = false
		else:
			get_tree().paused = true
	else:
		get_tree().paused = false

"""
Función para obtener las resoluciones guardadas en el archivo JSON de la configuración.
"""
func obtenerConfiguracion() -> void:
	# La resolucion hay que obtenerla del json al iniciar el juego, cambiar mas adelante
	
	if(FileAccess.file_exists(ArchivoConfiguracion)):
		var configuracionActual = JSON.parse_string(leerConfiguracion())
		resolucion = Vector2i(configuracionActual["resolucion_x"], configuracionActual["resolucion_y"])
		fps = configuracionActual["fps"]
		cambiarSonido("Master", configuracionActual["volumen_master"])
		cambiarSonido("Musica", configuracionActual["volumen_musica"])
		cambiarSonido("Efectos", configuracionActual["volumen_efectos"])
	else:
		guardarConfiguracion()
	
	resolucionActual = resolucion
	fpsActual = fps
	aplicarConfiguracion()

func resolucionPersonalizada(index: int) -> void:
	resolucion = resoluciones[index]
	existenCambios()

"""
Guarda los fps actuales en una variable para, en caso de cancelar, poder recuperar el valor, guarda en la variable usada para aplicar la configuración el nuevo valor
y cambia el valor de la existencia de cambios.
"""
func fpsPersonalizados(index: int) -> void:
	fps = fotogramasSegundo[index]
	existenCambios()

"""
Comprueba si no hay cambios para cambiarlo.
"""
func existenCambios() -> void:
	if(resolucionActual != resolucion || fpsActual != fps):
		if(!cambiosPendientes):
			cambiosPendientes = true
	else:
		cancelarAjustesPersonalizados()

"""
Cancela la aplicación de la nueva configuración y guarda el valor antiguo en las variables actuales para evitar errores de muestreo y aplicación futura.
"""
func cancelarAjustesPersonalizados() -> void:
	resolucion = resolucionActual
	fps = fpsActual
	noExistenCambios()

"""
Función para aplicar la configuración tanto editada por el usuario como recogida del archivo de configuración.
"""
func aplicarConfiguracion() -> void:
	# Si el juego no esta en pantalla completa y la resolucion establecida es diferente a la predeterminada aplica la resolución en ventana
	if(resolucion != resolucionPredeterminada):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_size(resolucion)
	# Si no aplica la resolución en pantalla completa
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		resolucion = resolucionPredeterminada
	get_viewport().size = resolucion
	Engine.max_fps = fps
	resolucionActual = resolucion
	fpsActual = fps
	noExistenCambios()

func centrarVentana() -> void:
	DisplayServer.window_set_position(Vector2i((Vector2(resolucionPredeterminada - resolucion) / 2.0) + Vector2(DisplayServer.screen_get_position())))

func guardarConfiguracion() -> void:
	var datos = {}
	
	if(FileAccess.file_exists(ArchivoConfiguracion)):
		datos = actualizarConfiguracion()
	else:
		resolucion = Vector2i(1920,1080)
		fps = 60
		datos = {
		"resolucion_x": resolucion.x,
		"resolucion_y": resolucion.y,
		"fps": fps,
		"volumen_master": db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Master"))),
		"volumen_musica": db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Musica"))),
		"volumen_efectos": db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Efectos")))
		}
	
	var JsonString = JSON.stringify(datos, "\t")
	var archivo = FileAccess.open(ArchivoConfiguracion, FileAccess.WRITE)
	archivo.store_line(JsonString)
	archivo.close()
	aplicarConfiguracion()

func actualizarConfiguracion() -> Dictionary:
	var contenidoJson = JSON.parse_string(leerConfiguracion())
	
	var nuevosDatos = {
		"resolucion_x": resolucion.x,
		"resolucion_y": resolucion.y,
		"fps": fps,
		"volumen_master": db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Master"))),
		"volumen_musica": db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Musica"))),
		"volumen_efectos": db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Efectos")))
	}
	
	for clave in nuevosDatos:
		if(contenidoJson[clave] != nuevosDatos[clave]):
			contenidoJson[clave] = nuevosDatos[clave]
	
	resolucion = Vector2i(contenidoJson["resolucion_x"], contenidoJson["resolucion_y"])
	fps = contenidoJson["fps"]
	
	return contenidoJson

func leerConfiguracion() -> String:
	if(!FileAccess.file_exists(ArchivoConfiguracion)):
		guardarConfiguracion()
	
	var archivoLectura = FileAccess.open(ArchivoConfiguracion, FileAccess.READ)
	var contenido = archivoLectura.get_as_text()
	archivoLectura.close()
	return contenido

"""
Comprueba si no hay cambios para cambiarlo.
"""
func noExistenCambios() -> void:
	if(cambiosPendientes):
		cambiosPendientes = false

"""
Función para generar un reproductor de sonido global para todas las escenas. Si no se genera el reproductor de esta forma con cada cambio de escena
el sonido se corta y deja de reproducirse
"""
func generarReproductor() -> void:
	add_child(reproductorMusica)
	reproductorMusica.bus = "Musica"
	reproductorMusica.process_mode = Node.PROCESS_MODE_ALWAYS
	aplicarMusica(musicas.get("MusicaInicio"))

"""
Función para aplicar diferentes musicas desde cualquier escena simplemente accediendo al mapa de musicas
"""
func aplicarMusica(musica) -> void:
	reproductorMusica.stream = load(musica)
	reproducirSonido()

"""
Función para reproducir el sonido guardado en el reproductor global. No es necesario una función para parar la música porque va a estar sonando en bucle
y cada vez que se aplica una musica nueva se para automaticamente la anterior dando paso a la siguiente.
"""
func reproducirSonido() -> void:
	reproductorMusica.play()

"""
Función para aplicar el volúmen modificado por el usuario por cada uno de los deslizadores
"""
func cambiarSonido(canalVolumen: String, nuevoValor: float) -> void:
	AudioServer.set_bus_mute(AudioServer.get_bus_index(canalVolumen), nuevoValor <= 0.003)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(canalVolumen), linear_to_db(nuevoValor))
	guardarConfiguracion()
