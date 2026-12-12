# Imagen que sirve la version web de la aplicacion con nginx.
#
# No compila Flutter: empaqueta la carpeta build/web, que genera el flujo de
# integracion continua (o `flutter build web` en local). Asi la imagen y el
# artefacto del CI contienen exactamente lo mismo.
#
# Las claves de Supabase NO se copian al repositorio ni a la imagen como
# archivo: se incrustan al compilar con --dart-define (ver README).
FROM nginxinc/nginx-unprivileged:1.27-alpine

COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY build/web /usr/share/nginx/html

EXPOSE 8080

# Indicador de salud: el contenedor se marca "unhealthy" si /health no responde.
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
  CMD wget -qO- http://127.0.0.1:8080/health || exit 1
