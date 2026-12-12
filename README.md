# Recordatorios de entregas

Aplicación para que un estudiante universitario registre sus materias y entregas, vea qué
tiene pendiente y para cuándo, y no se le pasen los plazos del campus virtual.

Proyecto final de **Desarrollo de Software II** (Universidad del Valle, 2026-2).

## Qué necesidad atiende

Hay estudiantes que olvidan revisar las entregas publicadas en el campus virtual o las
recuerdan tarde. Esta aplicación concentra sus entregas en un solo lugar, las ordena por
fecha límite y muestra cuánto falta ("Vence hoy", "Vence mañana", "Vencida").

## Recorrido principal

1. Registrar una materia.
2. Registrar una entrega de esa materia con su fecha límite.
3. Consultar las entregas pendientes, de la más cercana a la más lejana.
4. Editar una entrega o marcarla como completada.
5. Cerrar y volver a abrir la aplicación: la información sigue guardada.

## Reglas de negocio

- **R1.** La fecha límite debe ser posterior al momento actual.
- **R2.** No se repite una entrega con el mismo título en la misma materia.
- **R3.** Una entrega completada no se puede completar de nuevo ni editar.

Ejemplos, mensajes y casos límite: ver [`docs/decisiones.md`](docs/decisiones.md).

## Estado actual

- [x] Reglas de negocio con pruebas automáticas (`lib/domain`, `test/domain`).
- [ ] Guardado permanente con Supabase.
- [ ] Pantallas del recorrido principal.
- [ ] Integración continua (GitHub Actions) con artefacto.
- [ ] Contenedor Docker, estado (`/health`) y registros.
- [ ] Flujo de entrega continua documentado.

> Este README se completa a medida que se terminan las etapas.

## Requisitos

- [Flutter](https://docs.flutter.dev/install) (canal stable) y Chrome.
- Git.

## Cómo ejecutar las pruebas

```
flutter pub get
flutter test
```

## Cómo configurar y ejecutar la aplicación

> Disponible desde la etapa de integración con Supabase.

1. Crear un proyecto en [Supabase](https://supabase.com) y ejecutar el script SQL de la
   carpeta `supabase/` (se agrega en esa etapa).
2. Copiar `env.example.json` como `env.json` y completar la URL y la clave `anon` del
   proyecto. **`env.json` no se sube al repositorio** (está en `.gitignore`).
3. Ejecutar:

```
flutter run -d chrome --dart-define-from-file=env.json
```

## Estructura

```
lib/domain/   Modelos, reglas de negocio, reloj inyectable e interfaz del repositorio
lib/data/     Implementaciones del repositorio (memoria para pruebas; Supabase)
test/         Pruebas automáticas
docs/         Decisiones técnicas, riesgos y plantilla de Pull Request
```

## Flujo de trabajo

Cada cambio se desarrolla en una rama propia y se integra mediante Pull Request, usando la
plantilla de `docs/pull_request_template.md`.
