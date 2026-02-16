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
const escenas = {
	"MenuPrincipal" : "res://Escenas/MenuPrincipal.tscn",
	"Partida" : "res://Escenas/IniciarPartida.tscn",
	"IniciarPartida" : "res://Escenas/Partida.tscn",
	"Configuracion" : "res://Escenas/Configuracion.tscn",
	"Historial" : "res://Escenas/Historial.tscn"
}
# Variables
"""
Estas variables son para aplicar y guardar posteriormente los datos relacionados con la pantalla y fps aplicables al juego.
"""
var resolucionPredeterminada = DisplayServer.screen_get_size(DisplayServer.window_get_current_screen())
var resolucion
var pantallaCompleta
var fps

var reproductorMusica = AudioStreamPlayer.new()

"""
AL iniciar el juego se ejecutará antes que nada esta función para aplicar las diferentes configuraciones establecidas por el usuario anteriormente
"""
func _ready() -> void:
	generarReproductor()
	obtenerResolucionesGuardadas()

"""
Método que cambia de escena recibiendo la escena a la que se va a cambiar
"""
func cambiarEscena(escena) -> void:
	get_tree().change_scene_to_file(escena)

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
func obtenerResolucionesGuardadas() -> void:
	# La resolucion hay que obtenerla del json, cambiar mas adelante
	resolucion = Vector2i(1920,1080)
	# Cambiar el valor de pantallaCompleta por el valor recibido del json, cambiar mas adelante, de momento manual
	pantallaCompleta = 0
	fps = 120
	aplicarResoluciones()

"""
Método que aplica las resoluciones al iniciar el juego -> Cambiar en el futuro para que también aplique los fps
"""
func aplicarResoluciones() -> void:
	# Si el juego no esta en pantalla completa y la resolucion establecida es diferente a la predeterminada aplica la resolución en ventana
	if(pantallaCompleta != DisplayServer.WINDOW_MODE_FULLSCREEN  && resolucion != resolucionPredeterminada):
		DisplayServer.window_set_size(resolucion)
		DisplayServer.window_set_position(Vector2i((Vector2(resolucionPredeterminada - resolucion) / 2.0) + Vector2(DisplayServer.screen_get_position())))
	# Si no aplica la resolución en pantalla completa
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		resolucion = resolucionPredeterminada
	get_viewport().size = resolucion
	Engine.max_fps = fps
	
	# Una vez aplicada la resolucion guardar en json para solucionar algún posible descuadre para solucionarlo, seria bueno comprobar antes si 
	# los valores del json son diferentes a los que se van a guardar para evitar guardados innecesarios

"""
Función para generar un reproductor de sonido global para todas las escenas. Si no se genera el reproductor de esta forma con cada cambio de escena
el sonido se corta y deja de reproducirse
"""
func generarReproductor() -> void:
	add_child(reproductorMusica)
	reproductorMusica.bus = "Musica"
	reproductorMusica.stream = load("res://Sonidos/Musica/MusicaPrueba.mp3")
	reproducirSonido()

"""
Función para reproducir el sonido guardado en el reproductor global
"""
func reproducirSonido() -> void:
	reproductorMusica.play()

"""
Función para pausar el sonido del reproductor global
"""
func pararSonido() -> void:
	reproductorMusica.stop()

"""
Función para aplicar el volúmen modificado por el usuario por cada uno de los deslizadores
"""
func cambiarSonido(canalVolumen: String, nuevoValor: float) -> void:
	AudioServer.set_bus_mute(AudioServer.get_bus_index(canalVolumen), nuevoValor <= 0.003)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(canalVolumen), linear_to_db(nuevoValor))
