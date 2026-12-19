# Decisiones y riesgos

Proyecto: **Recordatorios de entregas universitarias** (Desarrollo de Software II).

## Problema y usuario

Estudiante universitario que olvida revisar las entregas publicadas en el campus virtual
y las recuerda tarde. Necesita registrar sus materias y entregas en un solo lugar y ver
con claridad qué tiene pendiente y para cuándo.

## Recorrido principal (primera versión)

1. Registrar una materia.
2. Registrar una entrega de esa materia con su fecha límite.
3. Consultar las entregas pendientes, de la más cercana a la más lejana.
4. Editar una entrega o marcarla como completada.
5. Cerrar y volver a abrir la aplicación: la información sigue ahí.

Fuera de esta versión (incrementos posteriores): niveles de recordatorio, bloques de
estudio sugeridos, notificaciones del navegador o del celular, importación del campus.

## Reglas de negocio

| Regla | Ejemplo | Mensaje al usuario |
|---|---|---|
| **R1.** La fecha límite debe ser posterior al momento actual. | Con "ahora" = 6 dic 3:00 p. m.: 6 dic 1:00 p. m. se rechaza; 8 dic 11:59 p. m. se acepta. **Borde:** una fecha exactamente igual a "ahora" se rechaza; un minuto después se acepta. | "La fecha límite ya pasó; elige una fecha futura." |
| **R2.** No se repite una entrega con el mismo título en la misma materia (sin distinguir mayúsculas ni espacios sobrantes). | "Taller 1" y " taller 1 " en la misma materia: se rechaza. En otra materia: se acepta. | "Ya existe una entrega llamada "Taller 1" en esta materia." |
| **R3.** Una entrega completada no se puede completar de nuevo ni editar. | Completar dos veces: se rechaza. Editar tras completar: se rechaza. | "Esta entrega ya fue marcada como completada." / "No se puede editar una entrega que ya fue completada." |
| **R4.** Solo se pueden eliminar entregas pendientes. Las completadas se conservan. | Eliminar una pendiente (incluso vencida): se acepta y desaparece. Eliminar una completada: se rechaza. Al eliminar una entrega, su título se puede volver a usar (R2). | "No se puede eliminar una entrega que ya fue completada." |
| **R5.** Una materia con entregas pendientes no se puede eliminar. | Con una o más pendientes: se rechaza y el mensaje dice cuántas. Solo con completadas, o sin entregas: se elimina (con su historial). Al eliminarla, su nombre se puede volver a usar. | "No se puede eliminar "X" porque tiene N entregas pendientes. Complétalas o elimínalas primero." |
| **R6.** Un bloque de estudio no puede cruzarse con una clase ni con otro bloque. | Clase de 8:00 a 10:00: un bloque de 9:00 a 11:00 se rechaza; uno de 10:00 a 11:00 se acepta (puede empezar justo cuando termina la clase). **Borde:** dos bloques pegados (10:00-11:00 y 11:00-12:00) se aceptan. | "Este bloque se cruza con tu clase de 8:00 a 10:00" |

En el correo a la profesora estas reglas se llamaron "Regla 1" (bloques, aquí R6) y "Regla 2"
(fecha futura, aquí R1); en el código conservan su numeración original.

Decisión sobre un caso límite: **sí se permite completar una entrega ya vencida**, porque
registrar una entrega tardía es mejor que dejarla pendiente para siempre.

## Decisiones técnicas

### D1. Stack: Flutter + Supabase

- **Problema que resuelve:** la aplicación es un recordatorio personal; se usa sobre todo
  desde el celular.
- **Beneficio:** una sola base de código para celular y web; Supabase da base de datos
  persistente sin escribir un servidor propio.
- **Costo / limitación:** no hay servidor propio donde poner un endpoint de estado, y el plan
  gratuito de Supabase pausa los proyectos con poca actividad durante 7 días. Para el
  contenedor se compila la versión web de Flutter y se sirve con nginx (alternativa a
  acordar con la docente).

### D2. Reloj inyectable (atiende el riesgo priorizado R-1)

- **Problema:** las reglas dependen de la fecha y hora actuales; si el código llama
  directamente a `DateTime.now()`, las pruebas dan resultados distintos según el momento.
- **Decisión:** la lógica recibe un `Reloj` como dependencia (`RelojSistema` en la app,
  `RelojFijo` en las pruebas).
- **Beneficio:** las pruebas de R1 y de las etiquetas de plazo son repetibles.
- **Costo:** una dependencia más que pasar al servicio.

### D3. Repositorio como interfaz

- **Problema:** probar las reglas sin depender de internet ni de Supabase.
- **Decisión:** el servicio usa la interfaz `RepositorioEntregas`; hay una implementación en
  memoria (pruebas) y otra con Supabase (aplicación).
- **Costo:** un archivo extra y mantener dos implementaciones.

### D4. Sin inicio de sesión en la primera versión

- **Problema:** hay que guardar datos de forma permanente sin construir un sistema de
  cuentas en el tiempo disponible.
- **Decisión:** la aplicación usa la clave pública de Supabase con RLS activado y políticas
  explícitas para el rol `anon` sobre las dos tablas (`supabase/schema.sql`).
- **Beneficio:** funciona sin registro, y el acceso queda declarado y revisable en el script.
- **Costo / limitación:** quien tenga la clave pública podría leer y modificar los datos. La
  clave no se sube al repositorio, pero viaja dentro de la aplicación. Mejora posterior:
  inicio de sesión y políticas por usuario.

### D5. Supabase es un servicio externo: qué pasa si no responde

- **Problema:** la aplicación depende de un servicio que puede fallar, estar pausado (plan
  gratuito) o no tener conexión.
- **Decisión:** `RepositorioSupabase` traduce los fallos de red, el tiempo agotado (10 s) y los
  errores del servidor en `ServicioNoDisponibleException`, con un mensaje comprensible que la
  interfaz puede mostrar. Además, índices únicos en la base protegen R2 y las materias
  repetidas si dos registros llegan a la vez.
- **Beneficio:** la persona entiende qué pasó y puede reintentar; las reglas siguen
  protegidas aunque se salte el servicio.
- **Costo / limitación:** no hay modo sin conexión; sin servicio no se puede consultar ni
  registrar.

### D6. La imagen Docker empaqueta la versión web ya compilada, servida con nginx

- **Problema:** hay que ejecutar la aplicación en un contenedor, y el proyecto no tiene un
  servidor propio donde publicar un endpoint de estado.
- **Decisión:** la imagen (`nginxinc/nginx-unprivileged`) copia `build/web`, la misma carpeta
  que produce el CI, y nginx sirve la aplicación y el endpoint `/health`. No se compila
  Flutter dentro de Docker. `.dockerignore` deja fuera `env.json` y el código fuente.
- **Beneficio:** imagen pequeña, sin el SDK de Flutter ni claves como archivo; el contenedor y
  el artefacto del CI contienen exactamente lo mismo; corre sin privilegios de administrador.
- **Costo / limitación:** antes de construir la imagen hay que compilar la versión web
  (`flutter build web`). `/health` solo confirma que nginx responde: no consulta Supabase a
  propósito, para que una caída del servicio externo no reinicie el contenedor.

### D7. CI con un control de calidad atado a R-1 y artefacto identificado por SHA

- **Problema:** una regla de fechas rota podía llegar a `main`, y un artefacto que no se pueda
  relacionar con un commit no sirve como evidencia.
- **Decisión:** el flujo ejecuta primero el análisis estático y luego las pruebas de reglas
  como paso propio ("Control de calidad R-1"); solo si todo pasa construye y publica el
  artefacto `recordatorios-web-<SHA>`, con un `version.txt` que repite el SHA. En un PR se
  compila y se registra el commit de la rama de origen (no el commit temporal de fusión que
  GitHub crea): `version.txt` guarda `git rev-parse HEAD` y el paso falla si no coincide con
  el SHA esperado. Un paso previo marca "Validación PARCIAL" si faltan los secretos (PR desde
  un fork) y en `main` los exige.
- **Beneficio:** el fallo de R-1 se ve por nombre de paso y de prueba, no hay artefacto de
  código roto, y el SHA permite comprobar con `git log` de dónde salió.
- **Costo / limitación:** cada ejecución tarda cerca de 2 minutos; las pruebas con Supabase
  real dependen de los *secrets* del repositorio; un PR ya no se prueba fusionado con `main`
  (lo cubre la ejecución del push a `main`). Se demostraron dos fallos (análisis estático y
  R-1) en una rama descartable.

### D8. Registros con eventos y códigos, sin datos de la persona

- **Problema:** hace falta saber qué pasó cuando algo falla, sin filtrar títulos, nombres de
  materias ni claves.
- **Decisión:** una interfaz `Registro` (INFO / ADVERTENCIA / ERROR) con eventos de nombre fijo;
  solo se escriben identificadores, el código de la regla (R1/R2/R3) y el tipo de falla del
  servicio. Por defecto no escribe nada (pruebas); en la aplicación escribe en la consola.
- **Beneficio:** se puede reconstruir un fallo sin exponer información de la persona; una
  prueba automática verifica que los registros no contengan títulos ni nombres de materias.
- **Costo / limitación:** los registros quedan en la consola del navegador (no hay un sistema
  central) y un identificador solo se entiende consultando la base de datos.

### D9. Segunda fase: descripción, importancia y fecha de completado

- **Qué se decidió:** cada entrega puede llevar una descripción opcional (hasta 500 caracteres), un nivel de importancia (`baja`, `media`, `alta`; por defecto `media`) y, una vez completada, el momento en que se completó (`completada_en`).
- **Por qué `completada_en`:** la vista "Completadas" de la segunda fase mostrará lo hecho en los últimos 7 días; sin saber cuándo se completó cada entrega no se puede calcular. El momento sale del reloj inyectable (D2), así que se prueba sin esperar una semana.
- **Migración compatible:** las columnas nuevas tienen valor por defecto o aceptan vacío, y `supabase/schema.sql` sigue siendo idempotente. La versión anterior de la aplicación funciona con la misma base mientras se despliega la nueva. Las entregas que ya estaban completadas reciben como fecha de completado el momento de la migración.
- **Doble defensa:** el límite de 500 caracteres y los tres niveles de importancia se validan en el servicio y también con restricciones `check` en la base de datos (igual que R2).
- **Privacidad en los registros:** la descripción, igual que el título, nunca se escribe en los registros (D8); hay una prueba que lo comprueba.
- **Orden de la lista:** sigue siendo por fecha límite. La importancia se muestra como etiqueta y se usará para filtrar.

### D10. Eliminar entregas (borrado real) y pantalla de detalle

- **Qué se decidió:** una entrega pendiente se puede eliminar y desaparece de forma permanente
  (borrado real, no oculto). Las completadas no se pueden eliminar (regla **R4**): son el
  registro de lo que la persona ya hizo y alimentarán la vista "Completadas".
- **Por qué borrado real:** un borrado lógico (marcar como eliminada) obligaría a filtrar en
  cada consulta y mantendría el título ocupado para R2. Se compensa con una confirmación
  antes de borrar ("se borrará para siempre").
- **Doble defensa de R4:** el servicio rechaza eliminar una completada y, además, la política de
  la base de datos (`entregas_eliminar_pendientes`, en `supabase/schema.sql`) solo permite
  borrar filas con `completada = false`. Una prueba de integración borra con la clave pública,
  saltándose el servicio, y comprueba que la completada sigue ahí.
- **Detalle de la entrega:** tocar una tarjeta abre una pantalla con toda la información
  (materia, plazo, fecha, importancia, descripción) y las acciones Completar, Editar y Eliminar.
  El botón Completar salió de las tarjetas (era fácil de tocar por error y no se entendía) y
  ahora tiene texto y mayor contraste.
- **Limitación:** sin inicio de sesión (D4), cualquiera con la clave pública puede crear,
  editar y borrar entregas pendientes; solo las completadas quedan protegidas. Borrar una
  materia sigue borrando sus entregas en cascada, pero la aplicación no ofrece esa acción.

### D11. Barra lateral, búsqueda, filtros y vista de Completadas

- **Qué se decidió:** una barra lateral con la navegación (Pendientes y Completadas), la
  búsqueda, los filtros y el cambio de tema. Es un panel desplegable: el mismo botón de menú
  lo abre y lo cierra. En pantallas de 900 px o más empieza abierto y empuja el contenido; en
  pantallas angostas (celular) empieza cerrado y se abre sobre el contenido (tocar fuera lo
  cierra). Así la versión web y la del celular comparten la misma interfaz.
- **Búsqueda arriba, filtros bajo demanda:** la búsqueda es lo primero del panel y filtra en
  tiempo real, con cada letra. Las opciones de filtrado (materia, importancia, plazo) aparecen
  al tocar la búsqueda y se pueden ocultar; si hay filtros activos al abrir el panel, se muestran.
- **Filtros fuera de la barra:** la búsqueda y los filtros viven en la barra, pero lo activo se
  muestra en la lista (etiquetas que se quitan de a una, "Mostrando N de M" y "Limpiar filtros")
  y un contador sobre el botón de menú. Si no, la persona no notaría que la lista está filtrada.
  Se guardan en el controlador, así que cerrar la barra no los borra.
- **Lógica de filtrado en el dominio:** `FiltroEntregas` es un valor inmutable con su propia
  prueba (sin tildes ni mayúsculas, bordes de cada rango de plazo). Los rangos son "Hoy",
  "Próximos 7 días" y "Vencidas" y se calculan con el reloj inyectado (D2). El rango de plazo
  solo se aplica a las pendientes; la búsqueda, la materia y la importancia valen para ambas vistas.
- **Completadas = últimos 7 días:** `completadasRecientes()` usa `completada_en` (D9) y el reloj
  inyectado; incluye lo completado hace exactamente 7 días y deja fuera un minuto más. Es un
  registro temporal: lo anterior sigue en la base pero no se muestra. Cada tarjeta se despliega
  en el mismo lugar y no tiene acciones (R3 y R4).
- **Pantalla principal:** saludo de bienvenida ("Estas son tus tareas más cercanas") y todas las
  pendientes ordenadas por fecha límite. No hay nombre de la persona porque no hay inicio de
  sesión (D4).
- **Costo / limitación:** la lista se filtra en memoria después de leer todas las entregas, lo
  cual es suficiente para el volumen de una persona estudiante. Si crece, el filtrado
  pasaría a la consulta en Supabase.

### D12. Gestionar materias y pantalla de ayuda

- **Qué se decidió:** una pantalla "Gestionar materias" (crear, renombrar y eliminar), y una
  pantalla "Acerca de / Ayuda" (versión, autor, enlace al repositorio, cómo usarla y las reglas
  en lenguaje simple). Ambas se abren desde la barra lateral.
- **Eliminar una materia (R5):** se bloquea si tiene entregas pendientes, para no perder trabajo
  sin querer; el mensaje dice cuántas son. Si solo tiene completadas, se elimina con ellas y la
  confirmación lo avisa. Se descartaron "borrar todo con aviso" (un clic de más pierde trabajo
  activo) y "nunca eliminar" (una materia creada por error no tendría arreglo).
- **Renombrar:** mismo criterio que al crear (sin repetir nombre, sin distinguir mayúsculas ni
  espacios), ignorando la propia materia: cambiar solo las mayúsculas se permite.
- **Doble defensa de R5:** el servicio la aplica y la base de datos también: la política
  `materias_eliminar_sin_pendientes` (en `supabase/schema.sql`) solo deja borrar una materia sin
  entregas pendientes. Hay una prueba de integración que intenta el borrado directo con la clave
  pública. Las entregas completadas que se van con la materia lo hacen por `on delete cascade`,
  que no pasa por la política de R4: es intencional y es la limitación ya documentada en D10.
- **Versión mostrada:** es una constante de la aplicación; una prueba comprueba que coincida con
  `pubspec.yaml` para que no se desactualice. Se actualizará al cerrar la segunda fase.
- **Nombre y logo:** el proyecto se llama **REmember**. El logo es un widget (cuadro con un
  reloj de alarma y el nombre con "RE" resaltado), sin archivos de imagen; arriba a la izquierda,
  junto al botón de menú, y reducido al ícono en pantallas de menos de 600 px. También es el
  título de la pestaña del navegador (`web/index.html` y `web/manifest.json`).
- **Registros:** `materia_renombrada` y `materia_eliminada` solo llevan el identificador, y R5
  rechazada se registra como `regla_rechazada` con `regla=R5`.

### D13. Calendario mensual

- **Qué se decidió:** una tercera vista en la barra lateral, "Calendario", con el mes completo
  (semanas de lunes a domingo). Cada día con entregas pendientes lleva un punto por entrega
  (hasta tres, y un "+" si hay más) del color de su importancia; al tocar un día se listan sus
  entregas debajo y al tocar una se abre su detalle. Hay flechas de mes y un botón "Hoy".
- **Solo pendientes:** el calendario muestra las fechas límite de lo pendiente (incluidas las
  vencidas, en su día del pasado). Lo completado ya tiene su vista, "Completadas".
- **Misma búsqueda y filtros:** la búsqueda, la materia y la importancia de la barra también
  filtran el calendario; el rango de plazo no, porque el calendario ya es una vista por fechas.
- **Lógica en el dominio:** `lib/domain/calendario.dart` calcula la cuadrícula y agrupa por día
  con fechas locales y el constructor de fecha (no sumando 24 horas), para que un cambio de hora
  no corra los días. Tiene pruebas de borde: meses de 4, 5 y 6 semanas, febrero bisiesto, cambio
  de año y 23:59 contra 00:00.
- **Sin paquetes nuevos:** la cuadrícula es propia, sin dependencias. Los nombres de meses y días
  están en español en el código, así que no hace falta inicializar `intl`.
- **Limitación:** no hay vista de semana ni de día, ni se arrastran entregas para cambiar su
  fecha. Registrar una entrega desde un día con la fecha ya puesta queda en el backlog.

### D14. Preparación para Android (fuera de esta entrega)

- **Qué se hizo:** la aplicación ya está pensada para pantallas angostas (barra lateral que se
  abre sobre la lista, logo reducido, calendario flexible) y se dejó lo mínimo para empaquetarla
  como APK más adelante. El alcance acordado con la profesora es una aplicación web adaptable a
  celular (D1), así que la versión nativa **no se entrega ni se ofrece como funcional**.
- **Ya incluido:** permiso `INTERNET` y nombre "REmember" en el manifiesto de Android (el
  manifiesto de producción no trae el permiso por defecto) y el botón "atrás" del celular, que
  cierra el menú o vuelve a Pendientes (con prueba).
- **Pendiente:** instalar el SDK de Android, probar en un dispositivo y compilar el APK en el CI.
  El flujo con el paso del APK quedó guardado en `docs/android/ci-con-apk.yml` para aplicarlo
  cuando se retome. El APK se firmaría con la llave de depuración (suficiente para pruebas; una
  tienda exigiría una llave propia).

### D15. Alcance del correo: horario, horas estimadas, niveles de recordatorio y bloques

- **Contexto:** el correo a la profesora prometía registrar materias **y horario de clases**,
  entregas con **horas estimadas**, tres **niveles de recordatorio**, **bloques de estudio
  sugeridos** (empezando por la fecha límite más cercana), la regla de no cruce y avisos en
  la app y en el navegador. La segunda fase había cubierto la usabilidad, pero no esto.
- **Datos:** `entregas.horas_estimadas` (1 a 80, opcional) y `entregas.nivel_recordatorio`
  (por defecto normal); tablas `horarios_clase` (día 1-7 y minutos desde medianoche) y
  `bloques_estudio` (con `on delete cascade` desde materia y entrega).
- **Recordatorios (`lib/domain/recordatorios.dart`):** función pura que calcula los momentos
  de aviso de cada nivel; el reloj inyectado permite probarla sin esperar. "Aviso vigente"
  es el último momento que ya pasó de una entrega pendiente que aún no vence. Intensivo no
  avisa de 22:00 a 7:00 (decisión: horas de descanso fijas, sin configuración).
- **Notificación del navegador:** interfaz `Notificador` con una implementación web
  (*Notification API* por `dart:js_interop`) y una nula para pruebas y otras plataformas.
  Solo se pide permiso cuando la persona toca "Activar avisos del navegador", y cada aviso
  se notifica una sola vez. Un temporizador de un minuto recalcula los avisos; con la
  pestaña cerrada no hay notificación (queda en el backlog).
- **Bloques (`lib/domain/bloques.dart`):** algoritmo simple y determinista: avanza en pasos de
  30 minutos desde el próximo cuarto de hora, salta horas de descanso, clases y bloques
  ocupados, y arma bloques de 30 minutos a 2 horas hasta cubrir las horas estimadas que aún
  no tienen bloque. La sugerencia siempre se guarda pasando por R6, así que una sugerencia
  nunca viola la regla.
- **R6:** un bloque no puede cruzarse con una clase ni con otro bloque, debe estar en el
  futuro y terminar antes de la fecha límite. Tocar el borde se permite.
- **Mensaje de R1:** vuelve al texto del correo ("La fecha límite ya pasó; elige una fecha
  futura."); una fecha igual a "ahora" cuenta como ya pasada.
- **Fuera de alcance:** importar el calendario del campus (la profesora lo marcó como
  opcional) y adaptar el nivel automáticamente al historial de la persona.

### D16. Vista de bloques y bloques compartidos entre entregas

- **Contexto:** los bloques solo se veían y se creaban desde el detalle de cada entrega, y un
  bloque servía a una sola entrega. Se quería ver todos los bloques en un lugar, editarlos y
  generarlos eligiendo varias entregas a la vez.
- **Qué se decidió:** una pantalla "Bloques de estudio" en la barra lateral (lista, nuevo,
  editar, quitar y generar). Un bloque puede estar dedicado a **varias entregas**; su duración
  se **reparte en partes iguales** entre ellas al contar las horas cubiertas.
- **Datos:** el vínculo pasa a la tabla `bloques_entregas` (bloque, entrega; borrado en
  cascada desde ambos lados) y `bloques_estudio` pierde `entrega_id`. El bloque de
  `supabase/schema.sql` migra los vínculos existentes y es idempotente.
- **Reglas:** R6 se aplica igual al crear y al editar (editar no cuenta el propio bloque). El
  bloque debe terminar antes de la fecha límite **más cercana** de sus entregas. Al eliminar
  una entrega se borran los bloques que eran solo suyos y los compartidos siguen con las demás.
- **Generar con varias entregas:** suma las horas que aún faltan de cada una, busca huecos antes
  de la fecha límite más cercana y crea bloques compartidos por todas ellas.

## Riesgos

| # | Riesgo | Tipo | Atención |
|---|---|---|---|
| R-1 | Errores en reglas que dependen de fecha y hora (**prioritario**) | Calidad | D2 y pruebas con casos límite |
| R-2 | Claves de Supabase subidas al repositorio por error | Entrega | Archivo `env.json` fuera de Git; solo se versiona `env.example.json` |
| R-3 | Proyecto de Supabase pausado por inactividad antes de la sustentación | Entrega | Usar la app antes de presentar; se puede reanudar desde el panel de Supabase |
| R-4 | Un artefacto o imagen que no corresponde al código revisado (ocurrió: el primer artefacto del CI se nombró con un commit temporal) | Entrega | D7: nombre y `version.txt` con el SHA de la rama; comprobado contra `git log` |

## Riesgo priorizado: R-1

- **Decisión:** reloj inyectable (D2) + pruebas con casos límite (fecha igual a "ahora", un
  minuto después) + control de calidad R-1 como paso propio del CI (D7).
- **Beneficio:** una regla de fechas rota hace fallar el CI con el nombre de la prueba y no
  produce artefacto. Se demostró cambiando `!isAfter` por `isBefore`: pasó el análisis
  estático, pero fallaron 2 pruebas.
- **Costo:** una dependencia más en el servicio y un paso más en cada ejecución del CI.
