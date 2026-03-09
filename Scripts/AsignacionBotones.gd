"""
Este Script está destinado a recoger todas las funciones para cnectarlas con los diferentes botones
de modo que todos los botones accedan a la función establecida para su funcionamiento aquí mismo.
"""
# Imports
extends Button

@export var scriptHistorial: AsignacionHistorial
var aplicarConf: bool = true

"""
Funciones en las que se cambia de escena, cada función es un botón diferente
y cada botón realiza una acción diferente, obteniendo del Script 'AccionBotones'
las constantes y llamando al metodo 'cambiarEscena' enviando como parámetro dicha escena.
"""
func salirDelJuego() -> void:
	Acciones.salir()

func prepararPartida() -> void:
	if(!FileAccess.file_exists(Acciones.archivoPartida)):
		Acciones.cambiarEscena(Acciones.ESCENAS.get("PrepararPartida"))
	else:
		Acciones.cambiarEscena(Acciones.ESCENAS.get("ContinuarPartida"))

func comenzarPartida() -> void:
	Acciones.proximaEscenaCarga = "Partida"
	#Acciones.pararSonido()
	Acciones.cambiarEscena(Acciones.ESCENAS.get("PantallaDeCarga"))

func modificarConfiguracion() -> void:
	Acciones.cambiarEscena(Acciones.ESCENAS.get("Configuracion"))

func mostrarHistorial() -> void:
	Acciones.cambiarEscena(Acciones.ESCENAS.get("Historial"))

func aplicarConfiguracion() -> void:
	if(Acciones.cambiosPendientes):
		Acciones.guardarConfiguracion()
		Acciones.centrarVentana()
		Acciones.mostrarMensajeTemporal("Configuración aplicada correctamente")
	else:
		Acciones.mostrarMensajeTemporal("No hay cambios que aplicar")

"""
Función que comprueba la accion a realizar antes de volver a una escena anterior exceptuando salir guardando que 
llevará directamente al menú principal guardando el estado de la partida.
"""
func escenaAnterior() -> void:
	Acciones.comprobarEscenaAnterior()

func salirGuardando() -> void:
	if(!Acciones.guardarPartida):
		Acciones.guardarPartida = true
	#Acciones.pararSonido()
	escenaAnterior()

"""
Esta función únicamente será usada para salir sin guardar ya que llama directamente a la función dedicada para ello
"""
func salirSinGuardar() -> void:
	if(Acciones.guardarPartida):
		Acciones.guardarPartida = false
	#Acciones.pararSonido()
	Acciones.comprobarEscenaAnterior()

func confirmarAplicarAjustes() -> void:
	if(!aplicarConf):
		aplicarConf = true
	
	Acciones.guardarConfiguracion()
	Acciones.centrarVentana()
	cambioRealizado()

func rechazarAplicarAjustes() -> void:
	if(aplicarConf):
		aplicarConf = false
	
	Acciones.cancelarAjustesPersonalizados()
	cambioRealizado()

func cambioRealizado() -> void:
	var mensaje
	
	if(aplicarConf):
		mensaje = "Configuración aplicada correctamente"
	else:
		mensaje = "No se han aplicado los cambios"
	
	Acciones.ventanaConfirmacion = false
	get_tree().current_scene.get_node("ConfirmarAjustes").hide()
	Acciones.comprobarEscenaAnterior()
	Acciones.mostrarMensajeTemporal(mensaje)

func pausarPartida() -> void:
	Acciones.pausarPartida()

func cambiarTablaHistorial() -> void:
	scriptHistorial.cambiarTabla()

func avanzarPagina() -> void:
	if scriptHistorial.tablaActual == "HISTORIAL":
		scriptHistorial.paginaSiguiente()

func retrocederPagina() -> void:
	scriptHistorial.paginaAnterior()

func aceptarCambioNombre() -> void:
	scriptHistorial.aplicarNombre()

func cancelarCambioNombre() -> void:
	scriptHistorial.cancelarCambioNombre()

func aceptarBorrarJugador() -> void:
	scriptHistorial.aceptarBorrado()

func cancelarBorrarJugador() -> void:
	scriptHistorial.cancelarBorrado()

func cancelarContinuarPartida() -> void:
	Acciones.borrarArchivoPartida()
	Acciones.cambiarEscena(Acciones.ESCENAS.get("PrepararPartida"))

func continuarPartida()-> void:
	Acciones.cargarPartida = true
	comenzarPartida()
