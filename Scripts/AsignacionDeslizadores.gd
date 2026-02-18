extends HSlider

@export var sonidoGeneral: String = "Master"
@export var sonidoMusica: String = "Musica"
@export var sonidoEfectos: String = "Efectos"

func _ready() -> void:
	$"../SonidoEfectos".value = db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(sonidoEfectos)))
	$"../SonidoMusica".value = db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(sonidoMusica)))
	$"../SonidoGeneral".value = db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(sonidoGeneral)))

"""
Funciones para aplicar el cambio de volumen en los diferentes Buses de sonido, el valor recibido en cada función es el valor del volumen del sonido para cada
deslizador. Con la modificación de cada deslizador de volumen se enviará el nombre del Bus de sonido junto al valor recibido.
"""
func valorGeneralCambiado(valor: float) -> void:
	Acciones.cambiarSonido(sonidoGeneral, valor)

func valorMusicaCambiado(valor: float) -> void:
	Acciones.cambiarSonido(sonidoMusica, valor)

func valorEfectosCambiado(valor: float) -> void:
	Acciones.cambiarSonido(sonidoEfectos, valor)
