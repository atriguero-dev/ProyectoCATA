extends Node

# --- Variables ---
var maxEnemigos = 150
const maxRecompensas = 1000

const INCREMENTO_VIDA: float = 0.2
const INCREMENTO_DANHO: float = 0.15
const INCREMENTO_VELOCIDAD: float = 0.1
const INCREMENTO_RECOMPENSA: float = 0.25

var _timerEnemigos: Timer
var _timerRecompensas: Timer

var _rng := RandomNumberGenerator.new()
var margen: float = 64.0
var limiteMapa: Rect2

var tiempo: float = 0.0
var horas: int
var minutos: int
var segundos: int

var intervaloExpPasiva: int = 15  # Cada cuántos segundos de la partida dar exp
var cantidadExpPasiva: int = 10   # Cuánta exp dar
var _ultimoSegundoCobrado: int = 0 # Evita que se dé experiencia varias veces en el mismo segundo

var _multiplicadorVida: float = 1.0
var _multiplicadorDanho: float = 1.0
var _multiplicadorVelocidad: float = 1.0
var _multiplicadorRecompensa: float = 1.0
var _siguienteComprobacion: float = 60.0


# --- Ciclo de Vida ---

"""
Esta función se ejecuta una única vez cuando el nodo y sus hijos entran en el árbol de escenas.
Es ideal para inicializar variables, conectar señales y arrancar los sistemas básicos de la partida,
como la preparación del mapa y los temporizadores de generación.
"""
func _ready() -> void:
	_iniciarSpawnerEnemigos()
	_iniciarSpawnerRecompensas()
	_inicializar()

"""
Esta función se ejecuta cada frame.
Se encarga de llevar el control del tiempo transcurrido, actualizar la interfaz del temporizador,
comprobar si la dificultad debe aumentar y otorgar experiencia pasiva al jugador en intervalos regulares.

El parámetro (delta) representa el tiempo en segundos que ha pasado desde el último frame,
asegurando que el conteo del tiempo sea constante independientemente de los FPS.
"""
func _process(delta: float) -> void:
	tiempo += delta
	
	# Formateo del tiempo en horas, minutos y segundos para el reloj de la interfaz
	horas = int(tiempo / 3600)
	minutos = int(tiempo / 60) % 60
	segundos = int(tiempo) % 60
	$Interfaz/Panel/Temporizador.text = "%02d:%02d:%02d" % [horas, minutos, segundos]
	
	_actualizarDificultad()

	var segundosTotales: int = int(tiempo)
	
	# Comprobamos que el tiempo sea mayor a 0, que sea múltiplo del intervalo (ej: 15, 30, 45)
	# y que no hayamos dado ya la exp en este mismo segundo.
	if segundosTotales > 0 and segundosTotales % intervaloExpPasiva == 0 and segundosTotales != _ultimoSegundoCobrado:
		_ultimoSegundoCobrado = segundosTotales # Guardamos el segundo actual para no repetir el cobro
		
		# Llamamos a la función del personaje para darle la experiencia pasiva
		if has_node("Personaje"):
			$Personaje.recibirExperiencia(cantidadExpPasiva)


# --- Inicialización y Configuración ---

"""
Función de apoyo para arrancar el entorno de la partida.
Calcula los límites físicos del mapa y pone en marcha los temporizadores de generación
por primera vez con un retraso inicial fijo.
"""
func _inicializar() -> void:
	_obtenerLimiteMapa()
	_timerRecompensas.start(3.0)
	_timerEnemigos.start(3.0)

"""
Calcula y guarda el área jugable total del mapa.
Utiliza las coordenadas de los cuatro nodos delimitadores ubicados en la escena para
construir un rectángulo (Rect2) que representará los bordes del mundo.
"""
func _obtenerLimiteMapa() -> void:
	# Construye el Rect2 indicando la posición inicial (X, Y) y calculando su Ancho y Alto
	limiteMapa = Rect2(
		$LimiteIzquierda/CollisionShape2D.global_position.x,
		$LimiteArriba/CollisionShape2D.global_position.y,
		$LimiteDerecha/CollisionShape2D.global_position.x - $LimiteIzquierda/CollisionShape2D.global_position.x,
		$LimiteAbajo/CollisionShape2D.global_position.y - $LimiteArriba/CollisionShape2D.global_position.y
	)

"""
Prepara el sistema subyacente para generar recompensas.
Crea dinámicamente un nodo Timer, asegura que se ejecute solo una vez por ciclo (one_shot),
y vincula su señal de finalización a la lógica de aparición de recompensas.
"""
func _iniciarSpawnerRecompensas() -> void:
	_rng.randomize()
	_timerRecompensas = Timer.new()
	_timerRecompensas.one_shot = true
	add_child(_timerRecompensas)
	_timerRecompensas.timeout.connect(_spawnCoins)

"""
Prepara el sistema subyacente para generar enemigos.
Crea dinámicamente un nodo Timer, asegura que se ejecute solo una vez por ciclo (one_shot),
y vincula su señal de finalización a la lógica de aparición de enemigos.
"""
func _iniciarSpawnerEnemigos() -> void:
	_rng.randomize()
	_timerEnemigos = Timer.new()
	_timerEnemigos.one_shot = true
	add_child(_timerEnemigos)
	_timerEnemigos.timeout.connect(_spawnEnemy)


# --- Lógica de Juego y Dificultad ---

"""
Verifica periódicamente el tiempo de la partida.
Si se ha alcanzado la marca de la siguiente comprobación, aumenta drásticamente
las estadísticas de los enemigos, los límites de spawn y la experiencia pasiva otorgada.
"""
func _actualizarDificultad() -> void:
	
	if tiempo >= _siguienteComprobacion:
		# Se aplican los incrementos constantes a los multiplicadores globales
		_multiplicadorVida      += INCREMENTO_VIDA
		_multiplicadorDanho     += INCREMENTO_DANHO
		_multiplicadorVelocidad += INCREMENTO_VELOCIDAD
		_multiplicadorRecompensa += INCREMENTO_RECOMPENSA
		
		# Se prepara el cronómetro para el próximo pico de dificultad (dentro de 60 segundos)
		_siguienteComprobacion  += 60.0
		
		maxEnemigos += 50
		cantidadExpPasiva += 20


# --- Sistema de Generación (Spawners) ---

"""
Programa en el Timer el tiempo exacto que tardará en aparecer el siguiente enemigo.
Utiliza un valor aleatorio flotante para hacer que la aparición sea impredecible.
"""
func _scheduleNextEnemigo() -> void:
	
	_timerEnemigos.start(_rng.randf_range(0.1, 0.5))

"""
Programa en el Timer el tiempo exacto que tardará en aparecer la siguiente recompensa.
Utiliza un valor aleatorio flotante para generar flujo constante de botín.
"""
func _scheduleNextRecompensa() -> void:
	
	_timerRecompensas.start(_rng.randf_range(0.1, 0.25))

"""
Instancia una nueva recompensa en el mapa si no se ha alcanzado el límite máximo.
Hereda los multiplicadores de recompensa actuales y se coloca fuera de la vista del jugador.
"""
func _spawnCoins() -> void:
	
	# Comprueba si aún hay margen para generar más recompensas en la escena
	if get_tree().get_nodes_in_group("Recompensa").size() < maxRecompensas:
		var recompensa := Recompensa.new()
		recompensa.aumentoRecompensa = _multiplicadorRecompensa
		
		# Usamos tu misma lógica para que aparezcan en el mapa pero fuera de la visión inmediata
		recompensa.global_position = _spawn_fuera_area() 
		add_child(recompensa)
		
	_scheduleNextRecompensa()

"""
Instancia un nuevo enemigo en el mapa si no se ha superado el tope máximo de entidades.
Le asigna las estadísticas de dificultad correspondientes a los minutos actuales de juego
y lo coloca en una zona invisible para el jugador.
"""
func _spawnEnemy() -> void:
	
	# Comprueba si aún hay margen para generar más enemigos en la escena
	if get_tree().get_nodes_in_group("Enemigo").size() < maxEnemigos:
		var enemy := Enemigo.new()
		enemy.global_position = _spawn_fuera_area()
		
		# Traspasa la dificultad actual generada por el tiempo de partida a la entidad
		enemy.multiplicadorVida      = _multiplicadorVida
		enemy.multiplicadorDanho     = _multiplicadorDanho
		enemy.multiplicadorVelocidad = _multiplicadorVelocidad
		
		add_child(enemy)
		
	_scheduleNextEnemigo()

"""
Calcula unas coordenadas aleatorias (X, Y) válidas dentro de los límites del mapa,
excluyendo activamente el campo de visión o área de 'spawn' del jugador para evitar
que los objetos o enemigos aparezcan de golpe frente a la cámara.
Devuelve la posición calculada.
"""
func _spawn_fuera_area() -> Vector2:
	
	# Se define la caja imaginaria que representa la cámara o visión inmediata del jugador
	var zonaProhibida := Rect2(
		$Personaje.global_position - $Personaje.get_node("SpawnArea").get_child(0).shape.size / 2.0 - Vector2(margen, margen),
		$Personaje.get_node("SpawnArea").get_child(0).shape.size + Vector2(margen, margen) * 2.0
	)
	
	# Se expande la zona para buscar coordenadas válidas y se limita para que no salgan del mapa
	var zonaSpawn := zonaProhibida.grow(500.0).intersection(limiteMapa)
	
	if !zonaSpawn.has_area():
		return $Personaje.global_position
		
	var punto := Vector2.ZERO
	
	# Bucle para recalcular puntos aleatorios si por mala suerte caen dentro de la zona prohibida
	while zonaProhibida.has_point(punto) or punto == Vector2.ZERO:
		punto = Vector2(
			_rng.randf_range(zonaSpawn.position.x, zonaSpawn.end.x),
			_rng.randf_range(zonaSpawn.position.y, zonaSpawn.end.y)
		)
		
	return punto
