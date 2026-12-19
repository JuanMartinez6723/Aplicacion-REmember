# REmember

**Recordatorios de entregas universitarias.**

Aplicación para que un estudiante universitario registre sus materias y entregas, vea qué
tiene pendiente y para cuándo, y no se le pasen los plazos del campus virtual.

Proyecto final de **Desarrollo de Software II** (Universidad del Valle, 2026-2).
Repositorio: <https://github.com/JuanMartinez6723/Aplicacion-REmember>

> **Versión actual: 2.0.0** (etiqueta `v2.0-entrega`).
>
> **Nota sobre el alcance.** La versión 1 (etiqueta `v1.0-entrega`) fue el **MVP**: el
> recorrido principal con sus reglas, pruebas, CI y contenedor. La segunda fase añadió
> usabilidad (barra lateral, calendario, materias, ayuda) y el **alcance comprometido en el
> correo a la profesora**: horario de clases, horas estimadas, niveles de recordatorio
> (suave, normal, intensivo), bloques de estudio sugeridos y avisos en la aplicación y en el
> navegador. Lo que sigue fuera de alcance está en [`docs/backlog.md`](docs/backlog.md).

## Qué necesidad atiende

Hay estudiantes que olvidan revisar las entregas publicadas en el campus virtual o las
recuerdan tarde. Esta aplicación concentra sus entregas en un solo lugar, las ordena por
fecha límite y muestra cuánto falta ("Vence hoy", "Vence mañana", "Vence en N días",
"Vencida").

## Recorrido principal

1. Registrar una materia.
2. Registrar una entrega de esa materia con su fecha límite.
3. Consultar las entregas pendientes, de la más cercana a la más lejana.
4. Abrir una entrega para ver su detalle (materia, plazo, fecha, importancia y descripción) y desde allí editarla, completarla o eliminarla (solo si está pendiente).
5. Buscar y filtrar desde la barra lateral (por texto, materia, importancia y plazo) ver las fechas límite en el calendario mensual y revisar en "Completadas" lo que se hizo en los últimos 7 días.
6. Gestionar las materias (crear, renombrar, eliminar) y consultar "Acerca de / Ayuda", ambas desde la barra lateral.
7. Registrar el **horario de clases** de cada materia (día y hora) y ver, editar y generar los **bloques de estudio** (uno o varios por entrega, o compartidos entre varias entregas) desde la barra lateral.
8. Al registrar una entrega, indicar las **horas estimadas** y el **nivel de recordatorio**
   (suave, normal o intensivo). Los avisos aparecen en el panel "Recordatorios" y, si la
   persona lo activa, como notificación del navegador.
9. En el detalle de la entrega, pedir **bloques de estudio sugeridos** en los huecos libres
   antes de la fecha límite (empezando por la entrega más cercana) o agregar uno a mano.
10. Cerrar y volver a abrir la aplicación: la información sigue guardada (Supabase).

Cada entrega puede llevar una descripción opcional (hasta 500 caracteres) y un nivel de
importancia (baja, media o alta; por defecto media). La barra lateral se despliega y se recoge con
el mismo botón de menú (abierta de entrada en pantallas anchas, cerrada en el celular); arriba
tiene la búsqueda en tiempo real y, al tocarla, se despliegan las opciones de filtrado.

### Niveles de recordatorio

| Nivel | Cuándo avisa |
|---|---|
| Suave | 3 días y 1 día antes de la fecha límite. |
| Normal (por defecto) | 7, 3 y 1 día y 3 horas antes. |
| Intensivo | Un aviso diario (8:00) en la última semana y uno cada 3 horas el último día, **sin avisar en horas de descanso (22:00 a 7:00)**. |

El panel "Recordatorios" muestra las entregas pendientes cuyo aviso ya llegó. La notificación
del navegador usa la *Notification API*: solo funciona en la versión web, con permiso de la
persona y con la pestaña abierta; en las demás plataformas el aviso se ve dentro de la app.

### Bloques de estudio

"Sugerir bloques" recorre el tiempo entre ahora y la fecha límite, esquiva las clases, los
bloques ya guardados y las horas de descanso, y reparte las horas estimadas en bloques de
30 minutos a 2 horas. Con varias entregas se agenda primero la de fecha límite más cercana.

Datos relacionados: **materias**, **entregas**, **horarios de clase** y **bloques de estudio**
(una materia tiene muchas entregas y clases; una entrega tiene muchos bloques y un bloque puede
compartirse entre varias entregas, repartiendo su duración en partes iguales; ver D16).

## Reglas de negocio

| Regla | Qué exige | Mensaje al usuario |
|---|---|---|
| **R1** | La fecha límite debe ser posterior al momento actual. Una fecha igual a "ahora" se rechaza. | "La fecha límite ya pasó; elige una fecha futura." |
| **R2** | No se repite una entrega con el mismo título en la misma materia (sin distinguir mayúsculas ni espacios sobrantes). | "Ya existe una entrega llamada "…" en esta materia." |
| **R3** | Una entrega completada no se puede completar de nuevo ni editar. | "Esta entrega ya fue marcada como completada." / "No se puede editar una entrega que ya fue completada." |
| **R4** | Solo se pueden eliminar entregas pendientes; las completadas se conservan. | "No se puede eliminar una entrega que ya fue completada." |
| **R5** | Una materia con entregas pendientes no se puede eliminar; si solo tiene completadas, se elimina con ellas. | "No se puede eliminar "X" porque tiene N entregas pendientes. Complétalas o elimínalas primero." |
| **R6** | Un bloque de estudio no puede cruzarse con una clase ni con otro bloque. Puede empezar justo cuando termina otra cosa (10:00 después de una clase de 8:00 a 10:00). | "Este bloque se cruza con tu clase de 8:00 a 10:00" |

> **Equivalencia con el correo enviado a la profesora:** su "Regla 1" (bloques que no se
> cruzan) es **R6** en el código, y su "Regla 2" (fecha límite futura) es **R1**.

Ejemplos y casos límite: [`docs/decisiones.md`](docs/decisiones.md).
Si el servicio de datos no responde, la pantalla lo explica ("No se pudo conectar con el
servidor. Revisa tu conexión a internet e inténtalo de nuevo.") y ofrece **Reintentar**.

## Estado del proyecto

- [x] Reglas de negocio con pruebas automáticas (`lib/domain`, `test/domain`).
- [x] Guardado permanente con Supabase.
- [x] Pantallas del recorrido principal.
- [x] Integración continua (GitHub Actions) con control de calidad y artefacto.
- [x] Contenedor Docker, indicador de salud (`/health`) y registros.
- [x] Flujo de entrega continua documentado (ver [Entrega continua](#entrega-continua-cd)).
- [x] Segunda fase: barra lateral, calendario, materias, ayuda y logo.
- [x] Alcance del correo: horario de clases, horas estimadas, niveles de recordatorio, bloques de estudio sugeridos (R6) y avisos en la app y en el navegador.
- [x] Revisión técnica de un compañero en los Pull Requests: 11 comentarios atendidos (ver [Revisión técnica](#revisión-técnica)).

## Requisitos

- [Flutter](https://docs.flutter.dev/install) 3.50.3 (canal stable) y Chrome.
- Git.
- Docker (solo para ejecutar el contenedor).
- Un proyecto gratuito de [Supabase](https://supabase.com).

## Cómo ejecutar

### 1. Preparar la base de datos

En Supabase abre **SQL Editor > New query**, pega el contenido de
[`supabase/schema.sql`](supabase/schema.sql) y pulsa **Run**. Crea las tablas `materias` y
`entregas`, los índices únicos y las políticas de acceso. Se puede volver a ejecutar.

### 2. Configurar las claves (sin subirlas al repositorio)

1. Copia `env.example.json` como `env.json`.
2. Completa `SUPABASE_URL` y `SUPABASE_ANON_KEY` con la URL y la clave **publicable**
   (anon / publishable) de tu proyecto. Nunca uses la clave `service_role` ni la secreta.

`env.json` está en `.gitignore`: **no se sube al repositorio**.

### 3. Ejecutar las pruebas

```
flutter pub get
flutter test --dart-define-from-file=env.json
```

Sin `env.json`, `flutter test` omite las 14 pruebas que usan el Supabase real;
con `env.json` corren las 240.

### 4. Ejecutar la aplicación

```
flutter run -d chrome --dart-define-from-file=env.json
```

### 5. Ejecutar con Docker

La imagen no compila Flutter: empaqueta la carpeta `build/web` (la misma que produce el CI).

```
flutter build web --release --dart-define-from-file=env.json
docker build -t recordatorios-web .
docker run --rm -d -p 8080:8080 --name recordatorios recordatorios-web
```

- Aplicación: <http://localhost:8080>
- Estado: <http://localhost:8080/health> (responde `200` con `{"estado":"ok"}`)
- Salud del contenedor: `docker ps` muestra `(healthy)`
- Registros del servidor: `docker logs recordatorios`
- Detener: `docker stop recordatorios`

## Estructura

```
lib/domain/   Modelos, reglas de negocio, reloj inyectable, interfaz del repositorio, registros
lib/data/     Repositorios (memoria para pruebas; Supabase), configuración, registro en consola
lib/app/      Pantallas y controlador
test/         Pruebas automáticas (domain, app, integration)
supabase/     Script SQL de la base de datos
docs/         Decisiones y riesgos, backlog, plantilla de PR, evidencias (capturas)
.github/      Flujo de integración continua
Dockerfile, nginx.conf, .dockerignore   Contenedor
```

## Pruebas

| Grupo | Archivo | Riesgo que cubre | Cómo se identifica un fallo |
|---|---|---|---|
| Reglas R1 a R5 (caso válido, rechazo y borde) | `test/domain/servicio_entregas_test.dart` | **R-1**: errores en reglas que dependen de fecha y hora, y en las reglas de negocio | El paso "Control de calidad R-1" del CI se pone en rojo y el log nombra la prueba, p. ej. "R1 … borde: rechaza una fecha exactamente igual a ahora (failed)" |
| Datos incompletos, consulta de pendientes, descripción, importancia y fecha de completado | mismo archivo | Entradas vacías o inexistentes; orden de pendientes; límites de la descripción | Igual que arriba |
| Calendario: cuadrícula del mes (meses de 4, 5 y 6 semanas, año bisiesto, cruce de año) y agrupación de entregas por día | `test/domain/calendario_test.dart` | Días mal ubicados en el calendario (primer día, cambio de mes, 23:59 contra 00:00) | Falla "Pruebas completas" |
| Completadas de los últimos 7 días (bordes: 6 días, exactamente 7 días, un minuto antes) | mismo archivo | Que el historial cuente los días con el reloj inyectado | Igual que arriba |
| Búsqueda y filtros (texto sin tildes, materia, importancia, rango de plazo y sus bordes) | `test/domain/filtro_entregas_test.dart` | Resultados equivocados al buscar o filtrar | Falla "Pruebas completas" |
| Etiquetas de plazo ("Vence hoy", "Vencida") y de completado ("Completada hoy") con reloj fijo | `test/app/formato_test.dart` (incluye la detección de si la fecha cambió al editar) | Textos que dependen de la hora actual | Igual que arriba |
| Recordatorios por nivel (suave, normal, intensivo), horas de descanso y aviso vigente | `test/domain/recordatorios_test.dart` | Avisos en momentos equivocados o en horas de descanso | Falla "Pruebas completas" |
| Bloques de estudio: cruces con clases y bloques (bordes que se tocan), sugerencia de bloques | `test/domain/bloques_test.dart` | Bloques que se pisan con clases o con otros bloques | Igual que arriba |
| Horario de clases, R6 (mensaje del correo), horas estimadas y nivel, sugerencia por fecha límite más cercana | `test/domain/horario_y_bloques_test.dart` | Reglas del alcance acordado en el correo | Igual que arriba |
| Pantallas del alcance del correo: formulario, detalle con bloques, panel de recordatorios, notificaciones y horario | `test/app/alcance_correo_test.dart` | Que lo que promete el correo se pueda usar desde la interfaz | Igual que arriba |
| **Interacción de componentes**: servicio + repositorio Supabase real (guarda, consulta, edita, completa, elimina, persistencia, R2, R4 y R5 en la base) | `test/integration/repositorio_supabase_test.dart` | Que las reglas y la base de datos se comporten igual; que los datos persistan | Falla "Pruebas completas" del CI (usa los secretos del repositorio) |
| **Interacción de componentes**: pantalla + controlador + servicio + repositorio (lista, detalle, eliminar, barra lateral, calendario, gestión de materias, ayuda, búsqueda y filtros, completadas, servicio caído y reintento) | `test/app/pantalla_inicio_test.dart` | Que el recorrido funcione de punta a punta en la interfaz | Falla "Pruebas completas" |
| Registros sin datos sensibles | `test/domain/registro_test.dart` y `test/integration/registro_servicio_no_disponible_test.dart` | Fuga de títulos, descripciones, nombres de materias o claves en los registros | Falla "Pruebas completas" |

Total: 240 pruebas con `env.json` (sin él se omiten las 14 de integración con Supabase).

## Integración continua (CI)

Archivo: [`.github/workflows/ci.yml`](.github/workflows/ci.yml). Se ejecuta en cada
**Pull Request** y en cada **push a `main`**. Pasos, en orden:

1. Obtener el código: el commit exacto que se va a registrar (en un PR, el último commit de
   la rama de origen; para un PR desde un fork, el repositorio del fork).
2. Instalar Flutter 3.50.3.
3. Instalar dependencias.
4. **Análisis estático** (`flutter analyze --no-fatal-infos`): las advertencias y errores
   detienen el flujo; los avisos informativos no.
5. **Control de calidad R-1**: ejecuta primero las pruebas de la lógica de fechas y reglas
   (`test/domain/servicio_entregas_test.dart`). Está atado al riesgo prioritario R-1 y
   aparece como paso propio para que su fallo se vea de inmediato.
6. **Verificar si corren las pruebas con Supabase**: si hay secretos, el resumen de la
   ejecución dice "Validación completa". Si no los hay (por ejemplo, un PR desde un fork,
   donde GitHub no entrega secretos), deja una advertencia y un resumen "Validación PARCIAL";
   en un push a `main` la falta de secretos hace fallar el flujo.
7. **Pruebas completas**, con las claves de Supabase tomadas de los *secrets* del repositorio.
8. **Construir la versión web** (`flutter build web --release`).
9. **Registrar la versión del código**: escribe `build/web/version.txt` con el resultado de
   `git rev-parse HEAD` y falla si no coincide con el commit esperado.
10. **Publicar el artefacto** `recordatorios-web-<SHA>` (carpeta `build/web`).

Si un paso falla, los siguientes se omiten, el flujo queda en rojo y **no se publica
artefacto**. Ninguna prueba está deshabilitada ni se salta en el CI.

### Artefacto y su relación con el código

- **Dónde está:** GitHub > pestaña **Actions** > la ejecución > sección **Artifacts**.
- **Cómo se identifica:** el nombre lleva el SHA completo del commit, y dentro hay un
  `version.txt` con el mismo SHA. En un Pull Request se usa el SHA de la rama del PR
  (`github.event.pull_request.head.sha`), no el commit temporal de fusión que GitHub crea
  para probarlo. En la primera ejecución el artefacto salió con ese SHA temporal, que no
  existe en `git log`; se corrigió. Tras un comentario de revisión se reforzó: el flujo
  compila exactamente ese commit, `version.txt` guarda lo que devuelve `git rev-parse HEAD`
  y el paso falla si no coincide con el SHA esperado.
- **Comprobación hecha sobre `main`** (commit `877b03a…`, "Merge pull request #7"):

| Nombre del artefacto | `version.txt` | `git log -1 --format=%H` |
|---|---|---|
| ![artefacto](docs/evidencias/artifact-sha.png) | ![version.txt](docs/evidencias/version-txt.png) | ![git log](docs/evidencias/git-log-sha.png) |

Los tres valores son `877b03a92b312002748012bb067bf54a46416c51`.

### Ejecuciones exitosas

![CI en verde](docs/evidencias/ci-verde.png)

Otras ejecuciones en verde: [Docker](docs/evidencias/docker-verde.png) y
[estado y registros](docs/evidencias/estado-registro-verde.png). Cada una produjo su artefacto.

### Demostración de fallos del CI

Se probó con una rama descartable (`prueba/fallo-ci`, Pull Request #5 "NO MERGEAR", cerrado
sin fusionar y rama borrada). Se provocaron dos fallos distintos:

1. **Código inalcanzable en R1** (`if (false) {`): el **análisis estático** lo detecta
   (`warning • Dead code … servicio_entregas.dart:147:16`), el flujo se detiene allí y no se
   ejecutan pruebas, construcción ni artefacto.
   [Pasos](docs/evidencias/fallo-ci-analisis-pasos.png) ·
   [Detalle](docs/evidencias/fallo-ci-analisis-detalle.png)
2. **Cambio sutil en R1** (`isBefore` en lugar de `!isAfter`: acepta una fecha igual a
   "ahora"): el análisis estático pasa, pero el **control de calidad R-1** falla con
   "27 tests passed, 2 failed" (borde y mensaje), se omiten los pasos siguientes y no hay
   artefacto.
   [Error](docs/evidencias/fallo-ci-r1-error.png) ·
   [Pasos](docs/evidencias/fallo-ci-r1-pasos.png) ·
   [Sin artefacto](docs/evidencias/fallo-ci-r1-sin_artefacto.png)

![Fallo del control R-1](docs/evidencias/fallo-ci-r1-error.png)

## Configuración y secretos

- **No hay secretos en el repositorio.** `env.json` está en `.gitignore`; solo se versiona
  `env.example.json` con valores de ejemplo.
- En el CI, la URL y la clave se leen de los *secrets* del repositorio de GitHub
  (`SUPABASE_URL`, `SUPABASE_ANON_KEY`).
- Se usa únicamente la clave **publicable** (anon) de Supabase, que por diseño es pública. Al
  compilar la versión web se incrusta en el JavaScript y cualquiera puede extraerla; nunca se
  guarda como archivo en el repositorio ni en la imagen. Mantenerla fuera del repositorio
  evita atarla al código, pero **no es lo que protege los datos**: esa protección debe venir
  de las políticas RLS. En esta versión esas políticas son abiertas para el rol `anon`
  (decisión D4, sin inicio de sesión), de modo que quien tenga la clave podría leer o
  modificar datos; la mejora prevista es el inicio de sesión con políticas por usuario
  (ver `docs/backlog.md`).
- `.dockerignore` deja fuera `env.json` y el código fuente: la imagen solo recibe `build/web`
  y `nginx.conf`. El contenedor corre sin privilegios de administrador (imagen
  `nginx-unprivileged`).

## Entrega continua (CD)

Este proyecto **no despliega automáticamente** a un servidor: el flujo llega hasta tener un
artefacto verificable y una imagen que se puede ejecutar. Lo que es automático y lo que
requiere decisión humana:

| Etapa | Automático | Requiere decisión | Control que la protege |
|---|---|---|---|
| Abrir un PR | El CI corre al instante | Quién lo abre y qué incluye | Plantilla de PR (problema, cambios, cómo comprobarlo, qué revisar) |
| Verificación | Análisis estático, control R-1, verificación de secretos, pruebas completas, construcción | — | Si algo falla el flujo se detiene y no hay artefacto |
| Revisión | — | Una persona revisa el PR y deja observaciones | Por convención no se fusiona con el CI en rojo; la revisión se pide en el PR (ver Flujo de trabajo). La protección de rama de GitHub no está activada: es una mejora pendiente |
| Integración a `main` | El CI vuelve a correr y publica el artefacto de ese commit | Fusionar el PR (con "Create a merge commit") | El historial conserva las ramas, los commits y los PR |
| Trazabilidad | El artefacto lleva el SHA en el nombre y en `version.txt` (con `git rev-parse HEAD`; falla si no coincide) | — | Se puede comprobar con `git log` que el artefacto corresponde al código |
| Contenedor | — | Construir y ejecutar la imagen a partir de `build/web` | `.dockerignore`, usuario sin privilegios, `HEALTHCHECK` |
| Publicación en un servidor | No automatizada | Elegir el servidor y las claves de producción | Solo la clave publicable; las demás no existen en el proyecto |
| Marcha atrás | — | Volver al artefacto o commit anterior (cada uno queda identificado por su SHA) | Artefactos por SHA; `main` solo avanza mediante PR |

Costo de esta decisión: la imagen y la publicación son manuales, pero cada paso queda
identificado por un SHA y se evita que una prueba en rojo llegue a `main` sin que alguien lo
decida a conciencia.

## Estado y registros (observabilidad)

### Indicador de salud

- `GET /health` (servido por nginx) responde `200` con `{"estado":"ok"}`.
- El `HEALTHCHECK` de Docker lo consulta cada 30 s; `docker ps` muestra `(healthy)` o
  `(unhealthy)`.
- Solo confirma que el servidor web responde; **no consulta Supabase** (decisión consciente:
  evita que una caída del servicio externo reinicie el contenedor; la falla de Supabase se ve
  en la pantalla y en los registros de la aplicación).

![Salud](docs/evidencias/docker-health.png)
![docker ps](docs/evidencias/docker-ps-healthy.png)
![Aplicación en Docker](docs/evidencias/docker-app-8080.png)

### Registros útiles sin datos sensibles

La aplicación escribe eventos en la consola del navegador, con fecha UTC, nivel y código:

| Evento | Nivel | Datos que incluye |
|---|---|---|
| `aplicacion_iniciada`, `configuracion_incompleta` | INFO / ERROR | — |
| `materia_registrada`, `materia_renombrada`, `materia_eliminada`, `entrega_registrada`, `entrega_editada`, `entrega_completada`, `entrega_eliminada` | INFO | Solo el identificador (`entregaId` o `materiaId`) |
| `regla_rechazada` | ADVERTENCIA | `regla=R1/R2/R3/R4/R5/R6` (y la operación en R3 y R5) |
| `duplicado_rechazado_por_base_de_datos` | ADVERTENCIA | — |
| `servicio_no_disponible` | ERROR | `tipo=conexion/tiempo_agotado/postgrest` y código |

**Nunca** se registran títulos, nombres de materias, claves, la URL del servidor ni el texto
de las excepciones. Una prueba automática lo verifica
(`los registros nunca contienen títulos ni nombres de materias`).

![Registros en funcionamiento normal](docs/evidencias/registro-sano.png)

El contenedor solo registra peticiones de archivos estáticos:

![Registros del contenedor](docs/evidencias/docker-logs.png)

### Escenario de falla demostrado

Se ejecutó la aplicación con una dirección de Supabase inexistente. La persona ve un mensaje
comprensible con opción de reintentar, y la consola registra
`ERROR servicio_no_disponible tipo=conexion` sin la dirección ni el texto del error. (Las
líneas `Failed to load resource … ERR_NAME_NOT_RESOLVED` las escribe el propio navegador, no
la aplicación.)

![Falla de servicio](docs/evidencias/fallo_servicio-pantalla-consola.png)

## Decisiones y riesgos

Detalle completo, con beneficio y costo de cada decisión, en
[`docs/decisiones.md`](docs/decisiones.md):

- D1 Flutter + Supabase · D2 reloj inyectable · D3 repositorio como interfaz · D4 sin inicio de
  sesión (RLS) · D5 qué pasa si Supabase no responde · D6 imagen Docker con nginx · D7 CI con
  control de calidad y artefacto por SHA · D8 registros sin datos sensibles.
- Riesgos R-1 a R-4. **Prioritario: R-1** (reglas que dependen de fecha y hora), atendido con
  D2, pruebas con casos límite y el control de calidad R-1 en el CI.

## Flujo de trabajo

- Ramas por tema: `feature/…`, `docs/…`, `fix/…`; nunca se trabaja directo en `main`.
- Commits pequeños y con mensaje descriptivo.
- Todo cambio entra por Pull Request con la plantilla
  [`docs/pull_request_template.md`](docs/pull_request_template.md): problema, cambios, cómo
  comprobarlo y qué debe revisar la persona que revisa. Se fusiona con "Create a merge
  commit" para conservar el historial.
- Pull Requests destacados: #4 (integración continua), #5 (prueba de fallo del CI, cerrado
  sin fusionar a propósito), #7 (estado y registros), #8 (documentación de la entrega) y #9
  (ajustes de revisión); ver la pestaña *Pull requests*.
- **Revisión técnica:** el proyecto lo desarrolla una sola persona y la revisión la hizo un
  compañero externo. Para no frenar el avance, algunos PR se fusionaron con la revisión
  todavía pendiente (con esa nota en el PR y con el CI en verde). Las observaciones se
  respondieron en cada hilo y los ajustes se hicieron en ramas nuevas a partir de `main`
  actualizada, no sobre ramas ya fusionadas (ver la sección siguiente).

## Revisión técnica

El compañero revisor dejó 11 comentarios en tres Pull Requests. Todos resultaron
pertinentes: uno señalaba un error de comportamiento real, y los demás, robustez, claridad o
pruebas incompletas. Cada uno se respondió en su hilo con el commit que lo resuelve. Los 3 de
reglas de negocio se corrigieron antes, en `95f31cd`; los otros 8 se integraron en el PR #9
(rama `fix/ajustes-de-revision`).

| PR revisado | Comentario | Decisión | Commit |
|---|---|---|---|
| Reglas de negocio | El mensaje de R1 decía "ya pasó" aunque también se rechaza una fecha igual a "ahora" | Mensaje corregido en su momento; en la segunda fase se volvió a "La fecha límite ya pasó; elige una fecha futura." para coincidir con el correo enviado a la profesora (una fecha igual a "ahora" cuenta como ya pasada) | `95f31cd` |
| Reglas de negocio | Probar que R2 permite el mismo título en otra materia | Prueba nueva | `95f31cd` |
| Reglas de negocio | Probar que R3 rechaza editar solo la fecha de una entrega completada | Pruebas nuevas | `95f31cd` |
| Persistencia | `actualizarEntrega` con `.single()` confundía "no existe" con "servicio no disponible" | Código: ahora lanza "La entrega indicada no existe." y se probó con Supabase real | `3c581fd` |
| Persistencia | La clave queda incorporada en la app compilada | Documentación: es pública; la protección depende de RLS, hoy abiertas (D4) | `a54305a` |
| Persistencia | La prueba de persistencia solo verificaba el identificador | Prueba reforzada: título, fecha, materia y estado `completada` | `3c581fd` |
| Pantallas | Volver a elegir la fecha original cuenta como cambio y R1 rechaza | Código: `cambioLaFecha` compara hasta el minuto; pruebas nuevas | `2e52b80` |
| Pantallas | Se podía pedir "completar" varias veces | Código: se ignora la petición repetida y el botón se deshabilita; prueba nueva | `d248c21` |
| Pantallas | La prueba de "Reintentar" no verificaba la recuperación | Prueba nueva con servicio que cae y se recupera | `d248c21` |
| CI | PR desde fork: sin secretos las pruebas con Supabase se omiten sin aviso | Paso que marca "Validación PARCIAL"; en `main` los secretos son obligatorios | `05cc7f6` |
| CI | ¿El SHA registrado corresponde al código compilado? | Checkout del commit exacto y `version.txt` con `git rev-parse HEAD` | `05cc7f6` |

Un dato del proceso: la primera versión del arreglo del comentario de persistencia usaba
`maybeSingle()` y la prueba nueva falló, porque con la versión de Supabase del proyecto no
devolvía `null` en una actualización. Se cambió por pedir la lista de filas actualizadas.

## Limitaciones conocidas

- Sin inicio de sesión (D4): quien tenga la clave publicable podría leer o modificar datos.
- No hay modo sin conexión: sin Supabase no se consulta ni se registra.
- El plan gratuito de Supabase pausa los proyectos inactivos (R-3).
- El camino del tiempo de espera de 10 s no tiene prueba automática (solo el rechazo de
  conexión).
- `flutter analyze` reporta 25 avisos informativos (22 por el cambio de
  `package:flutter/material.dart` a `material_ui` y 3 de estilo en el código de registros);
  no afectan el funcionamiento ni detienen el CI.
- GitHub avisa que las acciones del CI usan Node.js 20 (en desuso); no afecta el resultado.
- La publicación en un servidor no está automatizada (ver Entrega continua).
- En un PR desde un fork no hay secretos: el CI omite las pruebas con Supabase y lo marca como
  validación parcial. Esa rama del flujo no se probó con un fork real.

## Evidencias

Todas las capturas están en [`docs/evidencias/`](docs/evidencias/):

| Qué demuestran | Archivos |
|---|---|
| CI en verde con artefacto | `ci-verde`, `docker-verde`, `estado-registro-verde` |
| Artefacto ↔ commit | `artifact-sha`, `version-txt`, `git-log-sha` |
| Fallo del análisis estático | `fallo-ci-analisis-pasos`, `fallo-ci-analisis-detalle` |
| Fallo del control R-1 | `fallo-ci-r1-error`, `fallo-ci-r1-pasos`, `fallo-ci-r1-sin_artefacto` |
| Contenedor sano | `docker-health`, `docker-ps-healthy`, `docker-app-8080`, `docker-logs` |
| Registros y escenario de falla | `registro-sano`, `fallo_servicio-pantalla-consola` |

## Mejoras futuras

Ver [`docs/backlog.md`](docs/backlog.md): pantalla de detalle de la entrega, eliminar entregas,
búsqueda y filtros, nivel de importancia, recordatorios en el celular, inicio de sesión, entre
otras.
