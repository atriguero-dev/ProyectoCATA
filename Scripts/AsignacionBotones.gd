"""
Este Script está destinado a recoger todas las funciones para cnectarlas con los diferentes botones
de modo que todos los botones accedan a la función establecida para su funcionamiento aquí mismo.
"""
# Imports
extends Button

"""
Métodos en los que se cambia de escena, cada función es un botón diferente
y cada botón realiza una acción diferente, obteniendo del Script 'AccionBotones'
las constantes y llamando al metodo 'cambiarEscena' enviando como parámetro dicha escena.
"""
func salirDelJuego() -> void:
	Acciones.salir()

func prepararPartida() -> void:
	Acciones.cambiarEscena(Acciones.escenas.get("IniciarPartida"))

func comenzarPartida() -> void:
	Acciones.cambiarEscena(Acciones.escenas.get("Partida"))

func volverMenuPrincipal() -> void:
	Acciones.cambiarEscena(Acciones.escenas.get("MenuPrincipal"))

func modificarConfiguracion() -> void:
	Acciones.cambiarEscena(Acciones.escenas.get("Configuracion"))

func mostrarHistorial() -> void:
	Acciones.cambiarEscena(Acciones.escenas.get("Historial"))
