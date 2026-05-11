extends Node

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

func _ready() -> void:
	_iniciarSpawnerEnemigos()
	_iniciarSpawnerRecompensas()
	_inicializar()

func _process(delta: float) -> void:
	tiempo += delta
	horas = int(tiempo / 3600)
	minutos = int(tiempo / 60) % 60
	segundos = int(tiempo) % 60
	$Interfaz/Panel/Temporizador.text = "%02d:%02d:%02d" % [horas, minutos, segundos]
	
	_actualizarDificultad()

	var segundosTotales: int = int(tiempo)
	
	# Comprobamos que el tiempo sea mayor a 0, que sea múltiplo del intervalo (ej: 5, 10, 15)
	# y que no hayamos dado ya la exp en este mismo segundo.
	if segundosTotales > 0 and segundosTotales % intervaloExpPasiva == 0 and segundosTotales != _ultimoSegundoCobrado:
		_ultimoSegundoCobrado = segundosTotales # Guardamos el segundo actual
		
		# Llamamos a la función del personaje para darle la experiencia
		if has_node("Personaje"):
			$Personaje.recibirExperiencia(cantidadExpPasiva)

func _actualizarDificultad() -> void:
	if tiempo >= _siguienteComprobacion:
		_multiplicadorVida      += INCREMENTO_VIDA
		_multiplicadorDanho     += INCREMENTO_DANHO
		_multiplicadorVelocidad += INCREMENTO_VELOCIDAD
		_multiplicadorRecompensa += INCREMENTO_RECOMPENSA
		_siguienteComprobacion  += 60.0
		maxEnemigos += 50
		cantidadExpPasiva += 20

func _inicializar() -> void:
	_obtenerLimiteMapa()
	_timerRecompensas.start(3.0)
	_timerEnemigos.start(3.0)

func _obtenerLimiteMapa() -> void:
	limiteMapa = Rect2(
		$LimiteIzquierda/CollisionShape2D.global_position.x,
		$LimiteArriba/CollisionShape2D.global_position.y,
		$LimiteDerecha/CollisionShape2D.global_position.x - $LimiteIzquierda/CollisionShape2D.global_position.x,
		$LimiteAbajo/CollisionShape2D.global_position.y - $LimiteArriba/CollisionShape2D.global_position.y
	)

func _iniciarSpawnerRecompensas() -> void:
	_rng.randomize()
	_timerRecompensas = Timer.new()
	_timerRecompensas.one_shot = true
	add_child(_timerRecompensas)
	_timerRecompensas.timeout.connect(_spawnCoins)

func _iniciarSpawnerEnemigos() -> void:
	_rng.randomize()
	_timerEnemigos = Timer.new()
	_timerEnemigos.one_shot = true
	add_child(_timerEnemigos)
	_timerEnemigos.timeout.connect(_spawnEnemy)

func _scheduleNextEnemigo() -> void:
	_timerEnemigos.start(_rng.randf_range(0.1, 0.5))

func _scheduleNextRecompensa() -> void:
	_timerRecompensas.start(_rng.randf_range(0.1, 0.25))

func _spawnCoins() -> void:
	if get_tree().get_nodes_in_group("Recompensa").size() < maxRecompensas:
		var recompensa := Recompensa.new()
		recompensa.aumentoRecompensa = _multiplicadorRecompensa
		# Usamos tu misma lógica para que aparezcan en el mapa pero fuera de la visión inmediata
		recompensa.global_position = _spawn_fuera_area() 
		add_child(recompensa)
	_scheduleNextRecompensa()

func _spawnEnemy() -> void:
	if get_tree().get_nodes_in_group("Enemigo").size() < maxEnemigos:
		var enemy := Enemigo.new()
		enemy.global_position = _spawn_fuera_area()
		enemy.multiplicadorVida      = _multiplicadorVida
		enemy.multiplicadorDanho     = _multiplicadorDanho
		enemy.multiplicadorVelocidad = _multiplicadorVelocidad
		add_child(enemy)
	_scheduleNextEnemigo()

func _spawn_fuera_area() -> Vector2:
	var zonaProhibida := Rect2(
		$Personaje.global_position - $Personaje.get_node("SpawnArea").get_child(0).shape.size / 2.0 - Vector2(margen, margen),
		$Personaje.get_node("SpawnArea").get_child(0).shape.size + Vector2(margen, margen) * 2.0
	)
	var zonaSpawn := zonaProhibida.grow(500.0).intersection(limiteMapa)
	if !zonaSpawn.has_area():
		return $Personaje.global_position
	var punto := Vector2.ZERO
	while zonaProhibida.has_point(punto) or punto == Vector2.ZERO:
		punto = Vector2(
			_rng.randf_range(zonaSpawn.position.x, zonaSpawn.end.x),
			_rng.randf_range(zonaSpawn.position.y, zonaSpawn.end.y)
		)
	return punto
