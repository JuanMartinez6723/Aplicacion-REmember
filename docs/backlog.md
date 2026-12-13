# Backlog de mejoras

Este documento reúne lo que quedó fuera de la primera versión de forma consciente. La primera versión se limitó al recorrido principal acordado con la profesora (registrar materias y entregas, consultar pendientes, editar, completar y conservar los datos). Cada punto indica qué cambia en el proyecto, para decidir con información cuándo implementarlo.

Las ideas nuevas se agregan en la sección "Por analizar" y se priorizan después.

## Prioridad alta (huecos del recorrido principal)

Sin pendientes: el detalle de la entrega y eliminar entregas se hicieron en la segunda fase (decisión D10); el horario de clases, las horas estimadas, los niveles de recordatorio, los bloques de estudio y los avisos, con el alcance del correo a la profesora (decisión D15).

## Prioridad media (uso diario)

| Mejora | Qué cambia | Esfuerzo |
|---|---|---|
| Logo de REmember diseñado en Figma o Canva | Hoy el logo es un dibujo hecho con código (`LogoRemember`); se cambiaría por una imagen incluida como recurso del proyecto, también para el ícono de la pestaña y de la aplicación. | Bajo |
| Guardar la preferencia de tema (oscuro o claro) | Almacenamiento local en el dispositivo. | Bajo |
| Tipografía Nunito incluida como recurso del proyecto | Archivo de fuente en `pubspec.yaml`; hoy se usa la fuente del sistema como alternativa. | Bajo |

## Prioridad baja o con más infraestructura

| Mejora | Qué cambia | Esfuerzo |
|---|---|---|
| Versión Android (APK) | Instalar el SDK, probar en un dispositivo y aplicar `docs/android/ci-con-apk.yml` al CI (ver D14). Después, llave de firma propia para publicar en una tienda. | Medio |
| Recordatorios en el celular (notificaciones) | Notificaciones locales o push, permisos, empaquetado nativo y pruebas en dispositivo. | Alto |
| Avisos del navegador con la pestaña cerrada | Hoy la notificación solo sale con la aplicación abierta; con un service worker y *push* saldría también cerrada. | Alto |
| Niveles de recordatorio que se adapten solos al olvido de la persona | Hoy la persona elige el nivel; adaptarlo exige guardar y analizar su historial de entregas tardías. | Alto |
| Vista "Bloques de estudio" en la barra lateral: ver todos los bloques, editarlos y generarlos eligiendo una o varias entregas (un mismo bloque para varias entregas) | Hoy los bloques solo se ven y se crean desde el detalle de cada entrega. Exige que un bloque pueda tener varias entregas (cambia el modelo y la regla R6) y una pantalla nueva. | Medio |
| Mover un bloque de estudio y reprogramar los bloques cuando cambia el horario o la fecha límite | Hoy se quitan y se vuelven a sugerir. | Medio |
| Registrar una entrega desde un día del calendario con la fecha ya puesta | El formulario recibe una fecha inicial; solo interfaz. | Bajo |
| Importar el calendario del campus | Integración externa. La profesora indicó que se puede dejar fuera. | Alto |
| Inicio de sesión y cuentas | Cambia el modelo de seguridad (hoy decisión D4: sin inicio de sesión, clave anónima con RLS). Exige rehacer las políticas RLS por usuario y la pantalla de acceso. | Alto |

## Deuda técnica

- Migrar de `package:flutter/material.dart` a `package:material_ui/material_ui.dart`: `flutter analyze` reporta avisos informativos por el cambio de esta versión de Flutter (22 de este tipo). No afectan el funcionamiento.
- Corregir 3 avisos de estilo en el código de registros: `prefer_initializing_formals` (2) y `use_null_aware_elements` (1).
- Actualizar las acciones del CI (`checkout`, `upload-artifact`): GitHub avisa que usan Node.js 20, en desuso.
- Activar la protección de la rama `main` (exigir CI en verde y revisión antes de fusionar).
- Prueba del camino del tiempo de espera de 10 s en `RepositorioSupabase`: hoy solo se prueba el rechazo de la conexión.
- Evaluar de nuevo `google_fonts` cuando sea compatible con la versión de Flutter del proyecto.

## Por analizar

(Ideas nuevas se agregan aquí con fecha.)
