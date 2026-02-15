extends HSlider

@export var sonidoGeneral: String = "Master"
@export var sonidoMusica: String = "Musica"
@export var sonidoEfectos: String = "Efectos"

func valorGeneralCambiado(value: float) -> void:
	Acciones.cambiarSonido(sonidoGeneral, value)

func valorMusicaCambiado(value: float) -> void:
	Acciones.cambiarSonido(sonidoMusica, value)

func valorEfectosCambiado(value: float) -> void:
	Acciones.cambiarSonido(sonidoEfectos, value)
