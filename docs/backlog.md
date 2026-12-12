# Backlog de mejoras

Este documento reúne lo que quedó fuera de la primera versión de forma consciente. La primera versión se limitó al recorrido principal acordado con la profesora (registrar materias y entregas, consultar pendientes, editar, completar y conservar los datos). Cada punto indica qué cambia en el proyecto, para decidir con información cuándo implementarlo.

Las ideas nuevas se agregan en la sección "Por analizar" y se priorizan después.

## Prioridad alta (huecos del recorrido principal)

| Mejora | Qué cambia | Esfuerzo |
|---|---|---|
| Pantalla de detalle de la entrega | Al tocar una tarea se abre una pantalla con toda su información y los botones Editar, Eliminar y Marcar como completada. Se quita el botón de completar de cada tarjeta de la lista. El botón de completar debe verse claro y con texto. Solo interfaz y pruebas. | Medio |
| Eliminar entrega | Nueva operación en repositorio, servicio y Supabase; confirmación antes de borrar; pruebas de la nueva regla. Decidir si las completadas también se pueden borrar. | Medio |

## Prioridad media (uso diario)

| Mejora | Qué cambia | Esfuerzo |
|---|---|---|
| Búsqueda por nombre | Solo interfaz y controlador. | Bajo |
| Filtros por materia y por fecha | Solo interfaz y controlador. | Bajo |
| Nivel de importancia por entrega | Columna nueva en `entregas`, campo en el modelo y el formulario, criterio de orden, filtro por nivel y pruebas. Es el cambio más grande del grupo. | Alto |
| Guardar la preferencia de tema (oscuro o claro) | Almacenamiento local en el dispositivo. | Bajo |
| Tipografía Nunito incluida como recurso del proyecto | Archivo de fuente en `pubspec.yaml`; hoy se usa la fuente del sistema como alternativa. | Bajo |

## Prioridad baja o con más infraestructura

| Mejora | Qué cambia | Esfuerzo |
|---|---|---|
| Recordatorios en el celular (notificaciones) | Notificaciones locales o push, permisos, empaquetado nativo y pruebas en dispositivo. | Alto |
| Notificaciones del navegador | Permisos del navegador y service worker. La profesora lo marcó como opcional. | Medio |
| Niveles de recordatorio según el olvido de la persona | Nuevas reglas de negocio y datos de uso. | Alto |
| Bloques de estudio automáticos según el horario | Modelo de horarios y algoritmo de reparto. | Alto |
| Importar el calendario del campus | Integración externa. La profesora indicó que se puede dejar fuera. | Alto |
| Panel lateral desplegable | Navegación de la aplicación; sentido cuando existan más secciones. | Medio |
| Inicio de sesión y cuentas | Cambia el modelo de seguridad (hoy decisión D4: sin inicio de sesión, clave anónima con RLS). Exige rehacer las políticas RLS por usuario y la pantalla de acceso. | Alto |
| Compilar el APK en el CI | Paso adicional con Java y SDK de Android en GitHub Actions. | Medio |

## Deuda técnica

- Migrar de `package:flutter/material.dart` a `package:material_ui/material_ui.dart`: `flutter analyze` reporta avisos informativos por el cambio de esta versión de Flutter (8 de este tipo). No afectan el funcionamiento.
- Corregir 3 avisos de estilo en el código de registros: `prefer_initializing_formals` (2) y `use_null_aware_elements` (1).
- Actualizar las acciones del CI (`checkout`, `upload-artifact`): GitHub avisa que usan Node.js 20, en desuso.
- Activar la protección de la rama `main` (exigir CI en verde y revisión antes de fusionar).
- Prueba del camino del tiempo de espera de 10 s en `RepositorioSupabase`: hoy solo se prueba el rechazo de la conexión.
- Evaluar de nuevo `google_fonts` cuando sea compatible con la versión de Flutter del proyecto.

## Por analizar

(Ideas nuevas se agregan aquí con fecha.)
