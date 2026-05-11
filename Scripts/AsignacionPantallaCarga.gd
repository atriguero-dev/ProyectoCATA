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
	process_mode = Node.PROCESS_MODE_ALWAYS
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
	if !Acciones.cargandoEscena:
		Acciones.cargandoEscena = true
		videoInicio.hide()
		videoCarga.show()
		barra.show()
		espera = true
		
		var proxima = Acciones.proximaEscenaCarga
		ruta = Acciones.ESCENAS.get(proxima) if proxima && proxima != "" else Acciones.MENUPRINCIPAL.resource_path
		
		# 2. Guardado en Hilo (Seguro), Carga directa en Hilo Principal
		if(Acciones.guardarPartida):
			guardadoFinalizado = false
			var hiloGuardado = Thread.new()
			hiloGuardado.start(func():
				if !Acciones.personajeMuerto:
					_guardarPartida()
				call_deferred("_terminarHiloGuardado", hiloGuardado)
			)
		elif(Acciones.cargarPartida):
			# Cargamos el archivo de golpe. Adiós a los problemas de memoria fantasma.
			_leerArchivoPartida()
			cargaFinalizada = true

		# 3. Iniciar carga del mapa y visuales
		ResourceLoader.load_threaded_request(ruta)
		if (videoCarga): 
			videoCarga.play()
		
		set_process(false)
		await get_tree().create_timer(1.0).timeout
		set_process(true)

func _leerArchivoPartida() -> void:
	if FileAccess.file_exists(Acciones.archivoPartida):
		var archivo := FileAccess.open(Acciones.archivoPartida, FileAccess.READ)
		if archivo:
			var texto = archivo.get_as_text()
			archivo.close()
			if not Acciones._verificarFirmaAnidada(texto):
				DirAccess.remove_absolute(Acciones.archivoPartida)
				Acciones.cargarPartida = false
				Acciones.proximaEscenaCarga = ""
				Acciones.mensajeToastPendiente = "Partida corrupta, el archivo ha sido eliminado."
			else:
				var datos = JSON.parse_string(texto)
				if datos is Dictionary:
					datos.erase(Acciones._FIRMA_CAMPO)
					Acciones.datosPartidaCargado = datos

func _guardarPartida() -> void:
	Acciones.guardandoDatos = true
	var archivo := FileAccess.open(Acciones.archivoPartida, FileAccess.WRITE)
	if archivo:
		archivo.store_string(Acciones._firmarDatosAnidados(Acciones.datosPartidaGuardado))
		archivo.close()
	Acciones.guardandoDatos = false

func _cargarEscenaPartida() -> void:
	var escenaAnterior = get_tree().current_scene
	
	if Acciones.datosPartidaCargado.has("jugador"):
		Acciones.personajeUtilizado = Acciones.datosPartidaCargado["jugador"]["personajeUtilizado"]
	
	var escena = ResourceLoader.load_threaded_get(ruta).instantiate()
	
	get_tree().root.add_child(escena)
	get_tree().current_scene = escena
	
	Acciones.aplicarMusica(Acciones.MUSICAS.get("MusicaPartida"))
	Acciones.reproductorMusica.stream_paused = false
	Acciones.reproducirMusica()
	
	await get_tree().process_frame
	
	_aplicarDatosEnEscena(escena)
	Acciones.escenaAnterior = null
	
	escenaAnterior.queue_free()
	
func _aplicarDatosEnEscena(escena: Node) -> void:
	var datos: Dictionary = Acciones.datosPartidaCargado
	
	if !datos.is_empty():
	
		escena._timerEnemigos.stop()
		escena._timerRecompensas.stop()

		# ── Partida ──
		if datos.has("partida"):
			var d: Dictionary = datos["partida"]
			escena.tiempo                  = float(d["tiempo"])
			escena._multiplicadorVida      = float(d["multiplicadorVida"])
			escena._multiplicadorDanho     = float(d["multiplicadorDanho"])
			escena._multiplicadorVelocidad = float(d["multiplicadorVelocidad"])
			escena._siguienteComprobacion  = float(d["siguienteComprobacion"])

		# ── Jugador ──
		if datos.has("jugador"):
			var d: Dictionary = datos["jugador"]
			var jugador := escena.get_node_or_null("Personaje")
			if jugador:
				jugador.global_position = Vector2(float(d["posicion_x"]), float(d["posicion_y"]))
				
				# Cast a enteros para proteger el tipado estricto
				jugador.vida                  = int(d["vida"])
				jugador.vidaMaxima            = int(d["vidaMaxima"])
				jugador.ataque                = int(d["ataque"])
				jugador.puntuacion            = int(d["puntuacion"])
				jugador.nivel                 = int(d["nivel"])
				jugador.experienciaActual     = int(d["experienciaActual"])
				jugador.experienciaNecesitada = int(d["experienciaNecesitada"])
				jugador.velocidad = float(d["velocidad"])
				jugador.velocidadDisparo = float(d["velocidadDisparo"])
				jugador.multiplicadorDanho = float(d["multiplicadorDanho"])
				Acciones.nombreJugador = String(d["nombreJugador"])
				
				if jugador.barraVida != null:
					jugador.barraVida.max_value = jugador.vidaMaxima
					jugador.barraVida.value = jugador.vida
				
				if jugador.barraExperiencia != null:
					jugador.barraExperiencia.max_value = jugador.experienciaNecesitada
					jugador.barraExperiencia.value = jugador.experienciaActual
					
				var uiPuntuacion = escena.get_node_or_null("Interfaz/Puntuacion")
				if uiPuntuacion: uiPuntuacion.text = "%d puntos" % jugador.puntuacion
				
				var uiNivel = escena.get_node_or_null("Interfaz/Nivel")
				if uiNivel: uiNivel.text = "Lv. %d" % jugador.nivel

		# ── Enemigos ──
		for enemigo in get_tree().get_nodes_in_group("Enemigo"):
			enemigo.queue_free()

		if datos.has("enemigos"):
			for d in datos["enemigos"]:
				var enemigo := Enemigo.new()
				enemigo.multiplicadorVida      = float(escena._multiplicadorVida)
				enemigo.multiplicadorDanho     = float(escena._multiplicadorDanho)
				enemigo.multiplicadorVelocidad = float(escena._multiplicadorVelocidad)
				
				if d.has("tipo"):
					enemigo.tipo = str(d["tipo"])
				
				escena.add_child(enemigo)
				enemigo.global_position = Vector2(float(d["posicion_x"]), float(d["posicion_y"]))
				
				enemigo._vida      = int(d["vida"])
				enemigo._danho     = int(d["danho"])
				enemigo._velocidad = float(d["velocidad"])

		# ── Recompensas ──
		for r in get_tree().get_nodes_in_group("Recompensa"):
			r.queue_free()

		if datos.has("recompensas"):
			for d in datos["recompensas"]:
				var r := Recompensa.new()
				if d.has("tipo"):
					r._tipo = str(d["tipo"])
				escena.add_child(r)
				r.global_position = Vector2(float(d["posicion_x"]), float(d["posicion_y"]))
		
		escena._scheduleNextEnemigo()
		escena._scheduleNextRecompensa()
		
		Acciones.cargarPartida = false
		Acciones.datosPartidaCargado = {}

func _terminarHiloGuardado(hilo: Thread):
	hilo.wait_to_finish()
	Acciones.guardarPartida = false
	guardadoFinalizado = true

func _process(delta: float) -> void:
	if(Acciones.juegoIniciado && espera):
		var estado = ResourceLoader.load_threaded_get_status(ruta, progreso)
		var objetivo = 100.0 if estado == ResourceLoader.THREAD_LOAD_LOADED else (progreso[0] * 100.0 if progreso else 0.0)
		
		visual = lerp(visual, objetivo, 1.0 * delta)
		barra.value = visual
		
		# Espera a que termine la carga visual Y los hilos
		if(estado == ResourceLoader.THREAD_LOAD_LOADED && visual >= 99.0 && guardadoFinalizado && cargaFinalizada):
			finalizar()

func finalizar() -> void:
	if !finalizado:
		finalizado = true
		Acciones.cargandoEscena = false
		Acciones.personajeMuerto = false
		set_process(false)
		barra.value = 100
		if !Acciones.proximaEscenaCarga || Acciones.proximaEscenaCarga == "":
			Acciones.volverMenuPrincipal()
		elif Acciones.cargarPartida:
			await _cargarEscenaPartida()
		else:
			Acciones.cambiarEscena(ruta)
