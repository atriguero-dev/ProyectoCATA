extends Control

@onready var barra: ProgressBar = $"../ProgressBar"
@onready var videoCarga: VideoStreamPlayer = $"../VideoCarga"
@onready var videoInicio: VideoStreamPlayer = $"../VideoInicio"

var ruta: String
var progreso: Array = []
var visual: float = 0.0
var guardadoFinalizado: bool = true
var cargaFinalizada: bool = true
var espera: bool = false

var finalizado = false

func _ready() -> void:
	finalizado = false
	if(Acciones.juegoIniciado):
		iniciarCarga()
	else:
		videoInicio.play()

func videoInicioFinalizado() -> void:
	Acciones.juegoIniciado = true
	iniciarCarga()

# Permite saltar el video al iniciar el juego haciendo clic
func inicioTerminado(event: InputEvent) -> void:
	if(!Acciones.juegoIniciado):
		if(event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed):
			videoInicio.stop()
			Acciones.juegoIniciado = true
			iniciarCarga()

func iniciarCarga() -> void:
	videoInicio.hide()
	videoCarga.show()
	barra.show()
	espera = true
	# 1. Determinar ruta (Simplificado con ternario)
	var proxima = Acciones.proximaEscenaCarga
	ruta = Acciones.ESCENAS.get(proxima) if proxima && proxima != "" else Acciones.MENUPRINCIPAL.resource_path
	
	# 2. Iniciar Guardado si procede
	if(Acciones.guardarPartida):
		guardadoFinalizado = false
		var hiloGuardado = Thread.new()
		hiloGuardado.start(func():
			if Acciones.personajeMuerto:
				pass
			else:
				pass
			"""Aquí tu 
			lógica de 
			guardado real: 
				Acciones.guardar
				si el personaje ha muerto
				que haga el guardado 
				en la base de datos()"""
			call_deferred("_terminarHiloGuardado", hiloGuardado)
		)
	elif(Acciones.cargarPartida):
		cargaFinalizada = false
		var hiloCarga = Thread.new()
		hiloCarga.start(func():
			"""Aquí tu 
			lógica de 
			carga real: 
				Acciones.cargar
				...()"""
			call_deferred("_terminarHiloCarga", hiloCarga)
		)

	# 3. Iniciar carga y visuales
	ResourceLoader.load_threaded_request(ruta)
	if (videoCarga): 
		videoCarga.play()
	
	set_process(false)
	await get_tree().create_timer(1.0).timeout
	set_process(true)

func _terminarHiloGuardado(hilo: Thread):
	hilo.wait_to_finish()
	Acciones.guardarPartida = false
	if Acciones.personajeMuerto:
		Acciones.personajeMuerto = false
		Acciones.borrarArchivoPartida()
	guardadoFinalizado = true

func _terminarHiloCarga(hilo: Thread):
	hilo.wait_to_finish()
	cargaFinalizada = true

func _process(delta: float) -> void:
	if(Acciones.juegoIniciado && espera):
		var estado = ResourceLoader.load_threaded_get_status(ruta, progreso)
		var objetivo = 100.0 if estado == ResourceLoader.THREAD_LOAD_LOADED else (progreso[0] * 100.0 if progreso else 0.0)
		
		visual = lerp(visual, objetivo, 1.0 * delta)
		barra.value = visual
		
		if(estado == ResourceLoader.THREAD_LOAD_LOADED && visual >= 99.0 && (guardadoFinalizado || cargaFinalizada)):
			finalizar()

func finalizar() -> void:
	if !finalizado:
		finalizado = true
		set_process(false)
		barra.value = 100
		if Acciones.guardarPartida:
			Acciones.guardarPartida = false
		if Acciones.cargarPartida:
			Acciones.cargarPartida = false
		if !Acciones.proximaEscenaCarga || Acciones.proximaEscenaCarga == "":
			Acciones.volverMenuPrincipal()
		else:
			Acciones.cambiarEscena(ruta)
