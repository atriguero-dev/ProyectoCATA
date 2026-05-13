extends Control

# --- Variables y Nodos ---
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


# --- Ciclo de Vida ---

"""
Esta función se ejecuta nada más instanciar la pantalla de carga.
Configura el modo de proceso para que nunca se pause (vital para que la barra se mueva)
y decide si debe reproducir el vídeo de introducción de la compañía o saltar directo a cargar.
"""
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	finalizado = false
	
	if(Acciones.juegoIniciado):
		iniciarCarga()
	else:
		videoInicio.play()

"""
Esta función se ejecuta cada frame.
Se encarga exclusivamente de comprobar el estado del hilo de carga en segundo plano (ResourceLoader)
y de mover visualmente la barra de progreso de forma suave (lerp) hasta alcanzar el 100%.
Solo finaliza si todas las tareas (carga, guardado, etc.) han reportado que han terminado.
"""
func _process(delta: float) -> void:
	if(Acciones.juegoIniciado && espera):
		# Consulta el estado del hilo y guarda el porcentaje real en el array 'progreso'
		var estado = ResourceLoader.load_threaded_get_status(ruta, progreso)
		var objetivo = 100.0 if estado == ResourceLoader.THREAD_LOAD_LOADED else (progreso[0] * 100.0 if progreso else 0.0)
		
		# lerp (interpolación lineal) suaviza el avance visual para que la barra no dé saltos bruscos
		visual = lerp(visual, objetivo, 1.0 * delta)
		barra.value = visual
		
		# Espera a que termine la carga visual Y todos los procesos en segundo plano (hilos de guardado/carga)
		if(estado == ResourceLoader.THREAD_LOAD_LOADED && visual >= 99.0 && guardadoFinalizado && cargaFinalizada):
			finalizar()


# --- Interacciones y Video ---

"""
Se llama automáticamente (mediante una señal del nodo de video) cuando el vídeo de 
introducción de la compañía termina de reproducirse de forma natural.
"""
func videoInicioFinalizado() -> void:
	Acciones.juegoIniciado = true
	iniciarCarga()

"""
Permite saltar el video introductorio haciendo clic en la pantalla.
Captura el evento del ratón y, si el juego no había iniciado ya, detiene el vídeo
y arranca el proceso de carga inmediatamente.
"""
func inicioTerminado(event: InputEvent) -> void:
	if(!Acciones.juegoIniciado):
		if(event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed):
			videoInicio.stop()
			Acciones.juegoIniciado = true
			iniciarCarga()


# --- Gestión de Carga y Guardado ---

"""
Función principal del controlador de carga.
Organiza la interfaz (oculta el video de intro y muestra la barra), determina qué escena 
hay que cargar y lanza los procesos asíncronos (guardar/cargar en hilos secundarios) 
mientras delega la carga del mapa al ResourceLoader.
"""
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
					
				# call_deferred asegura que el hilo se cierre limpiamente sincronizándose con el frame principal
				call_deferred("_terminarHiloGuardado", hiloGuardado)
			)
		elif(Acciones.cargarPartida):
			# Cargamos el archivo de golpe. Adiós a los problemas de memoria fantasma.
			_leerArchivoPartida()
			cargaFinalizada = true

		# 3. Iniciar carga del mapa y visuales en segundo plano usando la API de Godot 4
		ResourceLoader.load_threaded_request(ruta)
		
		if (videoCarga): 
			videoCarga.play()
		
		# Detiene temporalmente _process para darle un segundo de respiro al motor antes de comprobar el progreso
		set_process(false)
		await get_tree().create_timer(1.0).timeout
		set_process(true)

"""
Abre el archivo de guardado físico, lee su contenido en crudo y verifica la firma de seguridad.
Si el archivo está corrupto o modificado, lo elimina de forma segura.
Si es válido, lo convierte de JSON a un Diccionario y lo almacena para su posterior inyección.
"""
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
				Acciones.mensajeToastPendiente = "ERROR: Partida corrupta, el archivo ha sido eliminado."
			else:
				var datos = JSON.parse_string(texto)
				if datos is Dictionary:
					datos.erase(Acciones._FIRMA_CAMPO)
					Acciones.datosPartidaCargado = datos

"""
Accede a los datos actuales de la partida en el Singleton, los sella con una firma 
de seguridad (para evitar manipulación de archivos) y los escribe en disco.
"""
func _guardarPartida() -> void:
	Acciones.guardandoDatos = true
	var archivo := FileAccess.open(Acciones.archivoPartida, FileAccess.WRITE)
	if archivo:
		archivo.store_string(Acciones._firmarDatosAnidados(Acciones.datosPartidaGuardado))
		archivo.close()
		
	Acciones.guardandoDatos = false

"""
Función de limpieza de concurrencia.
Obliga al hilo principal a esperar a que el subproceso de guardado haya finalizado 
completamente sus tareas antes de destruirlo, evitando así corrupción de datos.
"""
func _terminarHiloGuardado(hilo: Thread):
	hilo.wait_to_finish()
	Acciones.guardarPartida = false
	guardadoFinalizado = true


# --- Reconstrucción de Partida ---

"""
Toma el mapa que se ha cargado en segundo plano, lo instancia y lo añade a la jerarquía activa.
Además, inicia la música correspondiente, pausa un frame para estabilizar el árbol de nodos
e invoca a la función inyectora de datos antes de eliminar la pantalla de carga.
"""
func _cargarEscenaPartida() -> void:
	var escenaAnterior = get_tree().current_scene
	
	if Acciones.datosPartidaCargado.has("jugador"):
		Acciones.personajeUtilizado = Acciones.datosPartidaCargado["jugador"]["personajeUtilizado"]
	
	# Extrae la escena ya procesada por el hilo secundario y crea el nodo raíz de la misma
	var escena = ResourceLoader.load_threaded_get(ruta).instantiate()
	
	get_tree().root.add_child(escena)
	get_tree().current_scene = escena
	
	# Encender la música al cargar partida de forma fluida
	Acciones.aplicarMusica(Acciones.MUSICAS.get("MusicaPartida"))
	Acciones.reproductorMusica.stream_paused = false
	Acciones.reproducirMusica()
	
	# Se requiere esperar un frame interno para que todos los hijos de la escena ejecuten sus _ready()
	await get_tree().process_frame
	
	_aplicarDatosEnEscena(escena)
	Acciones.escenaAnterior = null
	
	escenaAnterior.queue_free()

"""
Inyecta masivamente todos los datos del archivo JSON en los nodos de la nueva escena.
Reconstruye las estadísticas globales, posiciona al jugador, recrea uno a uno los enemigos
y objetos en el suelo con sus respectivas propiedades.
"""
func _aplicarDatosEnEscena(escena: Node) -> void:
	var datos: Dictionary = Acciones.datosPartidaCargado
	
	if !datos.is_empty():
	
		# Apagamos los motores de spawn temporalmente para evitar que generen ruido durante la reconstrucción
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
				
				# Cast a enteros/flotantes riguroso para proteger el tipado estricto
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
		# Limpiamos los enemigos base que pudieran haberse generado por el mapa al instanciarse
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
		# Limpiamos objetos base del mapa
		for r in get_tree().get_nodes_in_group("Recompensa"):
			r.queue_free()

		if datos.has("recompensas"):
			for d in datos["recompensas"]:
				var r := Recompensa.new()
				if d.has("tipo"):
					r._tipo = str(d["tipo"])
				escena.add_child(r)
				r.global_position = Vector2(float(d["posicion_x"]), float(d["posicion_y"]))
		
		# --- Volvemos a encender los motores del spawner ---
		escena._scheduleNextEnemigo()
		escena._scheduleNextRecompensa()
		
		# Limpieza de variables globales para liberar memoria de la partida cargada
		Acciones.cargarPartida = false
		Acciones.datosPartidaCargado = {}


# --- Finalización ---

"""
Cierra formalmente el estado de carga.
Rellena la barra al máximo, restablece variables globales de transición
y decide el siguiente paso lógico de enrutamiento (Cargar datos inyectados, 
ir a una escena nueva, o regresar al menú de inicio por defecto).
"""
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
			# Si se está cargando una partida de cero, llama a la función asíncrona inyectora
			await _cargarEscenaPartida()
		else:
			# Transición estándar de cambio de escenas
			Acciones.cambiarEscena(ruta)
