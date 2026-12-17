# Captura de datos de geolocalización

**Para qué:** respaldar la tabla de geolocalización del objetivo específico 3 (Anexo B.3) con datos tomados en un equipo de prueba.

**Enfoques considerados**

1. Agregar latitud y longitud a `bench.csv`: cambio mínimo, pero exige PC y cable.
2. **Elegido:** archivo propio `Download/DanzasRA/geolocalizacion.csv`, legible desde el teléfono.
3. Pantalla con botón de capturas seguidas: descartado, el GPS ya activo falsea los tiempos de primera ubicación.

**Diseño**

- Se activa solo con `--dart-define=BENCH=true`.
- Una fila por cada posición: primera ubicación del mapa, primera del escáner e intervalos.
- Columnas: `fecha_hora,sesion,so,escenario,condicion,latitud,longitud,precision_m,velocidad_m_s,tiempo_ms`.
- Si no se puede escribir en Descargas (archivo de una instalación anterior, Android antiguo), usa otro nombre en la misma carpeta y, en último caso, la carpeta de la app.

**Fuera de alcance:** cambiar las tablas de la tesis; `bench.csv` sigue igual.
