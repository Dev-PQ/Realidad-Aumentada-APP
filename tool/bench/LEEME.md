# Medición de desempeño del aplicativo (Capítulo IV de la tesis)

Esta carpeta contiene todo lo necesario para repetir las mediciones con un
procedimiento controlado y reproducible. El protocolo completo está descrito
en el Anexo B.3 de la tesis.

| Archivo | Para qué sirve |
|---|---|
| `../../lib/core/bench/bench.dart` | Registrador de la app: escribe cada medición en `bench.csv` dentro del teléfono |
| `backend_k6.js` | Tiempo de respuesta de la API medido desde la PC con k6 |
| `medir_catalogo.ps1` | Carga del catálogo: primera ejecución y con copia guardada |
| `arranques_en_frio.ps1` | Repite N arranques en frío (catálogo y arranque de Android) |
| `estabilidad_monkey.ps1` | Prueba de estabilidad automatizada (cierres, ANR) |
| `obtener_csv.ps1` | Copia `bench.csv` del teléfono a `resultados\` |
| `bench_stats.dart` | Calcula los estadísticos y genera las tablas LaTeX |

Todos los comandos se ejecutan en **PowerShell** desde la carpeta `D:\Tesis RA\Codigo`.

## 0. Preparación (una sola vez por sesión de pruebas)

1. Teléfono Android físico con depuración USB activada y conectado por cable.
   Anote marca, modelo y versión de Android (los scripts los muestran).
2. Desactive el ahorro de batería, cierre las demás apps y mantenga el brillo fijo.
3. Teléfono y PC con la misma conexión WiFi a internet. El servicio está en
   Azure: ábralo una vez antes de medir para evitar el arranque en frío.
4. Instale la versión de medición (modo **release**, nunca debug):

   ```powershell
   flutter run --release --dart-define=BENCH=true --dart-define=BENCH_AUTO=true
   ```

   - `BENCH=true` activa el registro en `bench.csv`.
   - `BENCH_AUTO=true` hace que la bienvenida pase sola (solo para pruebas).
   - Si la URL del API no es la de `assets/config/app_config.json`, agregue
     `--dart-define=API_BASE_URL=http://IP:PUERTO`.
5. Empiece con el registro vacío:

   ```powershell
   .\tool\bench\obtener_csv.ps1 -Borrar
   ```

## 1. Backend desde la PC (k6)

```powershell
cd tool\bench
k6 run -e BASE_URL=https://app-danzas-ctc0hpdwavb3hrau.brazilsouth-01.azurewebsites.net --out csv=resultados/backend_k6.csv backend_k6.js
cd ..\..
```

Hace 5 solicitudes de calentamiento (excluidas) y 100 medidas por operación.

## 2. Carga del catálogo (n = 35 por condición)

```powershell
.\tool\bench\medir_catalogo.ps1 -Repeticiones 3     # prueba corta
.\tool\bench\medir_catalogo.ps1 -Repeticiones 35    # medición definitiva
```

**Borra los datos de la app** en el teléfono. Registra en `catalogo_datos`:

| Registro | Qué mide | ¿Lo espera el usuario? |
|---|---|---|
| `precarga_bloqueante` | Primera ejecución: catálogo y primera imagen de cada danza | Sí |
| `remoto` | Primera ejecución: solo las 5 consultas del catálogo (parte de la anterior) | Sí |
| `disco` | Apertura con el catálogo ya guardado | Sí |
| `remoto_segundo_plano` | Actualización posterior | No: no reportarlo como espera |

Los modelos 3D se descargan del servicio: antes de medir el visor (paso 3),
deje la app abierta con WiFi hasta que termine la descarga en segundo plano.

El tiempo de arranque de Android se mide aparte con
`.\tool\bench\arranques_en_frio.ps1 -Repeticiones 35 -EsperaSeg 12`.

## 3. Visor 3D / Realidad Aumentada (manual, 6 danzas)

Para **cada una de las seis danzas**:

1. Cierre la app: `adb shell am force-stop com.unsaac.danzas_cusco_ar`
   (o desde Ajustes > Apps > Forzar detención) y ábrala.
2. Abra el visor 3D de la danza y espere a ver el modelo (medición `primera`).
3. Regrese y vuelva a abrir la misma danza 4 veces más (mediciones `repetida`).
4. Repita los pasos 1 a 3 cinco veces.

Resultado: 30 mediciones `primera` y 120 `repetida` en total (5 y 20 por danza).

## 4. Geolocalización (al aire libre, siempre en el mismo lugar)

- **Primera ubicación (mapa)**: 30 veces → cerrar la app, abrir, entrar al mapa,
  esperar la posición.
- **Primera ubicación e intervalos (escáner)**: 30 aperturas del escáner; en
  al menos 5 de ellas camine 3 minutos para registrar intervalos.
- Opcional (latencia real del receptor, sin filtro de 5 m): reinstale con
  `--dart-define=BENCH_GPS_FILTRO=0` y repita el escáner sin caminar.

## 5. Estabilidad

```powershell
.\tool\bench\estabilidad_monkey.ps1 -Eventos 2000 -Corridas 10
```

Envía 20 000 eventos aleatorios reproducibles (semilla fija) y cuenta los
cierres inesperados (CRASH), las ANR y los fallos nativos. El resumen queda en
`resultados\estabilidad_<fecha>.txt`.

## 6. Copiar los datos y calcular los estadísticos

```powershell
.\tool\bench\obtener_csv.ps1
dart tool\bench\bench_stats.dart --latex=tool\bench\resultados\tablas.tex --resumen=tool\bench\resultados\resumen.csv "tool\bench\resultados\*.csv"
```

- Muestra en consola n, media, mediana, desviación estándar, mínimo, máximo,
  percentil 95 e intervalo de confianza al 95 % por indicador y condición.
- Ignora automáticamente las filas medidas en modo debug y las filas repetidas
  (el `bench.csv` del teléfono es acumulativo).
- `tablas.tex` se copia a la tesis (`\input{...}`) para reemplazar las tablas
  del Capítulo IV; `resumen.csv` se abre en Excel.
- Avisa si algún grupo tiene n < 30.

## Notas

- **No mezcle** mediciones de distintos teléfonos o de distintas versiones del
  backend en una misma serie; si cambia algo, empiece de nuevo con `-Borrar`.
- Los archivos de `resultados\` son la evidencia de la ficha de registro
  (Anexo B): consérvelos.
- La versión que se publique **no** debe compilarse con `BENCH` ni `BENCH_AUTO`.
