extends Node

# --- Variables Globales ---
var db


# --- Configuración e Inicialización ---

"""
Recibe la instancia activa de la conexión a la base de datos (creada generalmente 
en el Singleton principal o autoload) y la guarda localmente para que todas 
las funciones de este script puedan ejecutar consultas.
"""
func inicializar(instancia_db) -> void:
	db = instancia_db


# --- Gestión de Jugadores (CRUD) ---

"""
Inserta un nuevo jugador en la base de datos de forma segura.
Utiliza "INSERT OR IGNORE" para evitar cuelgues o errores si se intenta registrar
un nombre que ya existe (clave primaria o restricción UNIQUE).
"""
func insertarJugador(nombre: String) -> void:
	if db:
		# Bloquea el cierre del juego mientras se guardan datos
		Acciones.guardandoDatos = true
		
		# Inicia una transacción: si algo falla a medias, no se corrompe la base de datos
		db.query("BEGIN TRANSACTION;")
		
		var sql = "INSERT OR IGNORE INTO Jugador (nombre) VALUES ('%s');" % nombre
		
		if db.query(sql):
			db.query("COMMIT;") # Aplica los cambios definitivamente
			Acciones.guardarDB()
		else:
			db.query("ROLLBACK;") # Deshace los cambios si hubo un error crítico
			
		Acciones.guardandoDatos = false

"""
Comprueba en la base de datos si un nombre de jugador ya está registrado.
Utiliza "COLLATE NOCASE" para que la búsqueda no distinga entre mayúsculas y minúsculas 
(ej: 'Pepe' y 'pepe' se consideran el mismo nombre).
Devuelve true si existe, false si no.
"""
func existeJugador(nombre: String) -> bool:
	var existe = false
	
	if db:
		db.query("SELECT nombre FROM Jugador WHERE nombre = '%s' COLLATE NOCASE;" % nombre)
		if db.query_result.size() > 0:
			existe = true
			
	return existe

"""
Devuelve una lista completa con todos los nombres de los jugadores registrados, 
ordenada alfabéticamente de la A a la Z. Utilizada para rellenar menús desplegables.
"""
func obtenerNombres() -> Array:
	var query = "SELECT nombre FROM Jugador ORDER BY nombre ASC;"
	db.query(query)
	return db.query_result

"""
Recupera una porción específica de los jugadores registrados usando paginación.
Es ideal para mostrar listas largas en la interfaz sin sobrecargar la memoria.
Devuelve un Array con los resultados procesados.
"""
func obtenerJugadores(orden: String, limite: int, offset: int) -> Array:
	# LIMIT indica cuántos cargar de golpe (ej: 10). OFFSET indica desde dónde empezar (ej: la página 2 empieza en el 10).
	# TRIM limpia espacios en blanco accidentales y COLLATE NOCASE ignora mayúsculas al ordenar alfabéticamente.
	var sql = "SELECT nombre FROM Jugador ORDER BY TRIM(nombre) COLLATE NOCASE %s LIMIT %d OFFSET %d;" % [
		orden, 
		limite, 
		offset
	]
	
	db.query(sql)
	return db.query_result

"""
Modifica el nombre de un jugador existente en la base de datos.
Se ejecuta bajo una transacción segura y además se encarga de notificar al Singleton 
'Acciones' para que sincronice el cambio en el archivo físico de guardado (si procede).
Devuelve true si el cambio fue exitoso.
"""
func actualizarNombreJugador(nombre_nuevo: String, nombre_antiguo: String) -> bool:
	var exito = false
	
	if db:
		Acciones.guardandoDatos = true
		db.query("BEGIN TRANSACTION;")
		
		var sql = "UPDATE Jugador SET nombre = '%s' WHERE nombre = '%s';" % [nombre_nuevo, nombre_antiguo]
		
		if db.query(sql):
			db.query("COMMIT;")
			
			# Notificamos al sistema para que el cambio de nombre se refleje también en el archivo .json de la partida actual
			Acciones.actualizarNombreEnPartida(nombre_antiguo, nombre_nuevo)
			Acciones.guardarDB()
			
			exito = true
		else:
			db.query("ROLLBACK;")
			
		Acciones.guardandoDatos = false
		
	return exito

"""
Elimina por completo a un jugador de la base de datos utilizando su nombre exacto.
Aplica protección de transacciones por si ocurre un fallo eléctrico durante el borrado.
Devuelve true si la operación se completó correctamente.
"""
func eliminarJugador(nombre: String) -> bool:
	var exito = false
	
	if db:
		Acciones.guardandoDatos = true
		db.query("BEGIN TRANSACTION;")
		
		var sql = "DELETE FROM Jugador WHERE nombre = '%s';" % nombre
		
		if db.query(sql):
			db.query("COMMIT;")
			Acciones.guardarDB()
			exito = true
		else:
			db.query("ROLLBACK;")
			
		Acciones.guardandoDatos = false
		
	return exito


# --- Gestión del Historial (Partidas Finalizadas) ---

"""
Guarda el registro inmutable de una partida una vez que el jugador ha muerto.
Obtiene automáticamente la fecha del sistema operativo y ejecuta la inserción 
de todos los datos de puntuación de forma transaccional.
"""
func insertarPartidaFinalizada(nombre: String, personaje: String, puntuacion: int, duracion: String) -> void:
	if db:
		Acciones.guardandoDatos = true
		db.query("BEGIN TRANSACTION;")
		
		# Obtiene la fecha actual en formato string (YYYY-MM-DD)
		var fecha := Time.get_date_string_from_system()
		
		var sql := """
			INSERT INTO Historial (nombreJugador, personajeUtilizado, puntuacion, duracion, fecha)
			VALUES ('%s', '%s', %d, '%s', '%s')
		""" % [nombre, personaje, puntuacion, duracion, fecha]
		
		if db.query(sql):
			db.query("COMMIT")
			Acciones.guardarDB()
		else:
			db.query("ROLLBACK;")
			
		Acciones.guardandoDatos = false

"""
Recupera los registros del historial de partidas aplicando filtros, ordenaciones dinámicas y paginación.
Incluye una regla de desempate lógica: si se ordena por algo que no sea la fecha (ej: Puntuación), 
se utiliza la fecha más reciente como criterio secundario para desempatar.
"""
func obtenerHistorial(filtro: String, columna: String, orden: String, limite: int, offset: int) -> Array:
	var orden_secundario = ""
	
	# Añade la fecha como criterio de desempate secundario para ordenaciones por personaje o puntos
	if columna != "fecha":
		orden_secundario = ", fecha DESC"
	
	var sql = "SELECT nombreJugador, personajeUtilizado, puntuacion, duracion, fecha \
			   FROM Historial %s \
			   ORDER BY %s COLLATE NOCASE %s%s \
			   LIMIT %d OFFSET %d;" % [
		filtro, 
		columna, 
		orden, 
		orden_secundario, 
		limite, 
		offset
	]
	
	db.query(sql)
	return db.query_result


# --- Funciones de Utilidad ---

"""
Función global y polimórfica que permite contar la cantidad total de filas en cualquier tabla.
Es esencial para calcular cuántas páginas necesita tener la interfaz (ej: si hay 50 registros y 
mostramos 10 por página, necesitamos 5 páginas).
Acepta un filtro opcional (WHERE) para contar solo resultados específicos.
"""
func contarRegistros(tabla: String, filtro: String = "") -> int:
	var total = 0
	
	if db:
		# Ejecuta una consulta agregada que devuelve un único valor ('total')
		var sql = "SELECT COUNT(*) as total FROM %s %s;" % [tabla, filtro]
		db.query(sql)
		
		var res = db.query_result
		if res and res.size() > 0:
			total = int(res[0]["total"])
			
	return total
