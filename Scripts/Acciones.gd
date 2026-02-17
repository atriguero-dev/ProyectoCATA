"""
Este Script es una clase autoload para las diferentes escenas.
Si se quiere tocar algo, unicamente agregar constantes tal cual se definen pero cambiando la ruta por la escena en cuestión.
"""
# Imports
extends Node

# Constantes
"""
Esta constante guarda todas las escenas con su respectiva ruta para su facil acceso al momento de necesitar alguna de estas.
De este modo se tienen todas las escenas en un mismo lugar las cuales se pueden acceder a su enlace mediante su valor igual al nombre de la escena.
"""
const MenuPrincipal = preload("res://Escenas/MenuPrincipal.tscn")

const escenas = {
	"Partida" : "res://Escenas/Partida.tscn",
	"PrepararPartida" : "res://Escenas/PrepararPartida.tscn",
	"Configuracion" : "res://Escenas/Configuracion.tscn",
	"Historial" : "res://Escenas/Historial.tscn"
}

const musicas = {
	"MusicaInicio" : "res://Sonidos/Musica/MusicaPrueba.mp3",
	"MusicaPartida" : "res://Sonidos/Musica/MusicaPrueba.mp3"
}

const resoluciones = {
	0: Vector2i(1280, 720),
	1: Vector2i(1920, 1080),
	2: Vector2i(2560, 1440)
}

const fotogramasSegundo = {
	0: 60,
	1: 120,
	2: 180,
	3: 240,
	4: 0
}

# Variables
"""
Estas variables son para aplicar y guardar posteriormente los datos relacionados con la pantalla y fps aplicables al juego.
"""
var resolucionPredeterminada = DisplayServer.screen_get_size(DisplayServer.window_get_current_screen())

var resolucion
var fps
var resolucionAnterior
var fpsAnterior

# Esta variable es para crear el reproductor de sonidos global para la musica
var reproductorMusica = AudioStreamPlayer.new()
var escenaAnterior: Node
var root
var cambiosPendientes = false

"""
AL iniciar el juego se ejecutará antes que nada esta función para aplicar las diferentes configuraciones establecidas por el usuario anteriormente
"""
func _ready() -> void:
	generarReproductor()
	obtenerConfiguracion()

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

func comprobarEscenaAnterior() -> void:
	if (!get_tree().current_scene.scene_file_path == escenas.get("Partida")):
		if(cambiosPendientes):
			get_tree().current_scene.get_node("ConfirmarAjustes").show()
		else:
			volverEscenaAnterior()
	else:
		# Aqui deberia de guardar el estado de la partida
		volverMenuPrincipal()

func volverEscenaAnterior() -> void:
	root  = get_tree().root
	
	get_tree().current_scene.queue_free()
	root.add_child(escenaAnterior)
	get_tree().current_scene = escenaAnterior

func volverMenuPrincipal() -> void:
	get_tree().change_scene_to_packed(MenuPrincipal)
	aplicarMusica(musicas.get("MusicaInicio"))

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
		get_tree().quit()

"""
Función para obtener las resoluciones guardadas en el archivo JSON de la configuración
"""
func obtenerConfiguracion() -> void:
	# La resolucion hay que obtenerla del json al iniciar el juego, cambiar mas adelante
	resolucion = Vector2i(1920,1080)
	fps = 120
	aplicarConfiguracion()

func resolucionPersonalizada(index: int) -> void:
	resolucionAnterior = resolucion
	resolucion = resoluciones[index]
	existenCambios()

func fpsPersonalizados(index: int) -> void:
	fpsAnterior = fps
	fps = fotogramasSegundo[index]
	existenCambios()

func existenCambios() -> void:
	if(!cambiosPendientes):
		cambiosPendientes = true

func cancelarAjustesPersonalizados() -> void:
	if(resolucionAnterior != null):
		resolucion = resolucionAnterior
	if(fpsAnterior != null):
		fps = fpsAnterior
	noExistenCambios()

"""
Método que aplica las resoluciones al iniciar el juego -> Cambiar en el futuro para que también aplique los fps
"""
func aplicarConfiguracion() -> void:
	# Si el juego no esta en pantalla completa y la resolucion establecida es diferente a la predeterminada aplica la resolución en ventana
	if(resolucion != resolucionPredeterminada):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_size(resolucion)
		DisplayServer.window_set_position(Vector2i((Vector2(resolucionPredeterminada - resolucion) / 2.0) + Vector2(DisplayServer.screen_get_position())))
	# Si no aplica la resolución en pantalla completa
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		resolucion = resolucionPredeterminada
	get_viewport().size = resolucion
	Engine.max_fps = fps
	noExistenCambios()
	
	# Una vez aplicada la resolucion guardar en json para solucionar algún posible descuadre para solucionarlo, seria bueno comprobar antes si 
	# los valores del json son diferentes a los que se van a guardar para evitar guardados innecesarios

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
	aplicarMusica(musicas.get("MusicaInicio"))

"""
Función para aplicar diferentes musicas desde cualquier escena simplemente accediendo al mapa de musicas
"""
func aplicarMusica(musica) -> void:
	reproductorMusica.stream = load(musica)
	reproducirSonido()

"""
Función para reproducir el sonido guardado en el reproductor global
"""
func reproducirSonido() -> void:
	reproductorMusica.play()

"""
Función para detener el sonido del reproductor global
"""
# Si esta funcion no se llega a usar para el final del juego borrarla
func pararSonido() -> void:
	reproductorMusica.stop()

"""
Función para aplicar el volúmen modificado por el usuario por cada uno de los deslizadores
"""
func cambiarSonido(canalVolumen: String, nuevoValor: float) -> void:
	AudioServer.set_bus_mute(AudioServer.get_bus_index(canalVolumen), nuevoValor <= 0.003)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(canalVolumen), linear_to_db(nuevoValor))
