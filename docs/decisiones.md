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
| **R1.** La fecha límite debe ser posterior al momento actual. | Con "ahora" = 6 dic 3:00 p. m.: 6 dic 1:00 p. m. se rechaza; 8 dic 11:59 p. m. se acepta. **Borde:** una fecha exactamente igual a "ahora" se rechaza; un minuto después se acepta. | "La fecha límite debe ser posterior al momento actual; elige una fecha futura." |
| **R2.** No se repite una entrega con el mismo título en la misma materia (sin distinguir mayúsculas ni espacios sobrantes). | "Taller 1" y " taller 1 " en la misma materia: se rechaza. En otra materia: se acepta. | "Ya existe una entrega llamada "Taller 1" en esta materia." |
| **R3.** Una entrega completada no se puede completar de nuevo ni editar. | Completar dos veces: se rechaza. Editar tras completar: se rechaza. | "Esta entrega ya fue marcada como completada." / "No se puede editar una entrega que ya fue completada." |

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

## Riesgos

| # | Riesgo | Tipo | Atención |
|---|---|---|---|
| R-1 | Errores en reglas que dependen de fecha y hora (**prioritario**) | Calidad | D2 y pruebas con casos límite |
| R-2 | Claves de Supabase subidas al repositorio por error | Entrega | Archivo `env.json` fuera de Git; solo se versiona `env.example.json` |
| R-3 | Proyecto de Supabase pausado por inactividad antes de la sustentación | Entrega | Usar la app antes de presentar; se puede reanudar desde el panel de Supabase |
