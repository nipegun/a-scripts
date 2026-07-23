#!/bin/sh

# Pongo a disposición pública este script bajo el término de "software de dominio público".
# Puedes hacer lo que quieras con él porque es libre de verdad; no libre con condiciones como las licencias GNU y otras patrañas similares.
# Si se te llena la boca hablando de libertad entonces hazlo realmente libre.
# No tienes que aceptar ningún tipo de términos de uso o licencia para utilizarlo o modificarlo porque va sin CopyLeft.

# ----------
# Script de NiPeGun para instalar y configurar Stalwart Mail Server en Alpine GNU/Linux
#
# Ejecución remota (puede requerir permisos sudo):
#   curl -sL https://raw.githubusercontent.com/nipegun/a-scripts/refs/heads/master/InstDeSoftware/ServWeb/StalwartMailServer-InstalarYConfigurar.sh | bash
#
# Ejecución remota como root (para sistemas sin sudo):
#   curl -sL https://raw.githubusercontent.com/nipegun/a-scripts/refs/heads/master/InstDeSoftware/ServWeb/StalwartMailServer-InstalarYConfigurar.sh | sed 's-sudo--g' | bash
#
# Bajar y editar directamente el archivo en nano
#   curl -sL https://raw.githubusercontent.com/nipegun/a-scripts/refs/heads/master/InstDeSoftware/ServWeb/StalwartMailServer-InstalarYConfigurar.sh | nano -
# ----------

set -eu

readonly cDirectorioInstalacion='/opt/stalwart'
readonly cDirectorioBinarios="$cDirectorioInstalacion/bin"
readonly cDirectorioConfiguracion="$cDirectorioInstalacion/etc"
readonly cDirectorioDatos="$cDirectorioInstalacion/data"
readonly cDirectorioLogs="$cDirectorioInstalacion/logs"
readonly cArchivoBinario="$cDirectorioBinarios/stalwart"
readonly cArchivoConfiguracion="$cDirectorioConfiguracion/config.json"
readonly cArchivoEntorno="$cDirectorioConfiguracion/stalwart.env"
readonly cArchivoLog="$cDirectorioLogs/stalwart.log"
readonly cArchivoServicio='/etc/init.d/stalwart'
readonly cUsuario='stalwart'
readonly cGrupo='stalwart'

if [ "$(id -u)" -ne 0 ]; then
  echo ''
  echo '  Este script debe ejecutarse como root.'
  echo ''
  exit 1
fi

# Instalar las dependencias necesarias
  apk add --no-cache ca-certificates curl iproute2 openrc tar
  update-ca-certificates

# Determinar la arquitectura del sistema
  case "$(uname -m)" in
    x86_64)
      vArquitectura='x86_64-unknown-linux-musl'
      ;;
    aarch64|arm64)
      vArquitectura='aarch64-unknown-linux-musl'
      ;;
    *)
      echo ''
      echo "  Arquitectura no soportada por este script: $(uname -m)"
      echo ''
      exit 1
      ;;
  esac

# Crear el usuario y el grupo del servicio
  if ! grep -q "^$cGrupo:" /etc/group; then
    addgroup -S "$cGrupo"
  fi

  if ! id "$cUsuario" > /dev/null 2>&1; then
    adduser -S -D -H -s /sbin/nologin -G "$cGrupo" "$cUsuario"
  fi

# Crear la estructura de directorios
  mkdir -p \
    "$cDirectorioBinarios" \
    "$cDirectorioConfiguracion" \
    "$cDirectorioDatos" \
    "$cDirectorioLogs"

# Descargar la última versión de Stalwart compilada para musl
  vDirectorioTemporal="$(mktemp -d)"
  trap 'rm -rf "$vDirectorioTemporal"' EXIT HUP INT TERM

  curl --proto '=https' --tlsv1.2 -sSfL \
    "https://github.com/stalwartlabs/stalwart/releases/latest/download/stalwart-$vArquitectura.tar.gz" \
    -o "$vDirectorioTemporal/stalwart.tar.gz"

  tar -xzf "$vDirectorioTemporal/stalwart.tar.gz" \
    -C "$vDirectorioTemporal"

  cp "$vDirectorioTemporal/stalwart" "$cArchivoBinario"
  chmod 0755 "$cArchivoBinario"
  chown root:root "$cArchivoBinario"

# Crear el archivo de variables de entorno si todavía no existe
  if [ ! -e "$cArchivoEntorno" ]; then
    {
      echo '# Variables de entorno para Stalwart.'
      echo '#'
      echo '# Para fijar una contraseña de recuperación:'
      echo '# STALWART_RECOVERY_ADMIN=admin:CambiaEstaPassword'
    } > "$cArchivoEntorno"
  fi

# Ajustar permisos
  chown "$cUsuario:$cGrupo" "$cDirectorioConfiguracion"
  chown -R "$cUsuario:$cGrupo" \
    "$cDirectorioDatos" \
    "$cDirectorioLogs"

  chmod 0750 \
    "$cDirectorioConfiguracion" \
    "$cDirectorioDatos" \
    "$cDirectorioLogs"

  chown root:"$cGrupo" "$cArchivoEntorno"
  chmod 0640 "$cArchivoEntorno"

# Crear el servicio nativo de OpenRC
  {
    echo '#!/sbin/openrc-run'
    echo ''
    echo 'description="Stalwart Mail Server"'
    echo "command=\"$cArchivoBinario\""
    echo "command_args=\"--config=$cArchivoConfiguracion\""
    echo "directory=\"$cDirectorioInstalacion\""
    echo 'supervisor="supervise-daemon"'
    echo 'pidfile="/run/stalwart.pid"'
    echo 'stopsig="INT"'
    echo 'retry="INT/30/KILL/5"'
    echo 'respawn_delay="5"'
    echo 'respawn_max="10"'
    echo 'respawn_period="60"'
    echo "output_log=\"$cArchivoLog\""
    echo "error_log=\"$cArchivoLog\""
    echo 'umask="0027"'
    echo ''
    echo "if [ -r \"$cArchivoEntorno\" ]; then"
    echo '  set -a'
    echo "  . \"$cArchivoEntorno\""
    echo '  set +a'
    echo 'fi'
    echo ''
    echo 'RUN_AS_USER="${RUN_AS_USER:-stalwart}"'
    echo 'RUN_AS_GROUP="${RUN_AS_GROUP:-stalwart}"'
    echo 'export RUN_AS_USER RUN_AS_GROUP'
    echo ''
    echo 'depend() {'
    echo '  need net'
    echo '  after firewall'
    echo '}'
    echo ''
    echo 'start_pre() {'
    echo "  checkpath --directory --owner $cUsuario:$cGrupo --mode 0750 \"$cDirectorioDatos\" \"$cDirectorioLogs\""
    echo "  checkpath --file --owner $cUsuario:$cGrupo --mode 0640 \"$cArchivoLog\""
    echo '}'
  } > "$cArchivoServicio"

  chmod 0755 "$cArchivoServicio"

# Activar e iniciar el servicio
  rc-update add stalwart default
  rc-service stalwart stop > /dev/null 2>&1 || true

  if [ ! -e "$cArchivoConfiguracion" ]; then
    : > "$cArchivoLog"
    chown "$cUsuario:$cGrupo" "$cArchivoLog"
    chmod 0640 "$cArchivoLog"
  fi

  rc-service stalwart start

# Esperar a que Stalwart escriba la contraseña temporal en el log
  vIntentos='0'
  vLineaPassword=''

  while [ "$vIntentos" -lt 30 ]; do
    vLineaPassword="$(
      grep -A8 'bootstrap mode' "$cArchivoLog" 2>/dev/null |
        grep 'assword:' |
        tail -n 1 ||
        true
    )"

    if [ -n "$vLineaPassword" ]; then
      break
    fi

    sleep 1
    vIntentos=$((vIntentos + 1))
  done

  echo ''
  echo '  Esta es la contraseña temporal del usuario admin:'
  echo ''

  if [ -n "$vLineaPassword" ]; then
    echo "    $vLineaPassword"
  else
    echo '    No se encontró todavía. Revísala con:'
    echo "    grep -A8 'bootstrap mode' $cArchivoLog | grep 'assword:'"
  fi

  echo ''

# Obtener la dirección IPv4 local
  vIPLocal="$(
    ip -4 route get 1.1.1.1 2>/dev/null |
      sed -n 's/.* src \([^ ]*\).*/\1/p' |
      head -n 1
  )"

  if [ -z "$vIPLocal" ]; then
    vIPLocal="$(hostname)"
  fi

  echo '  Entra en la interfaz web:'
  echo "    http://$vIPLocal:8080/admin"
  echo ''
  echo '  Usuario: admin'
  echo '  Contraseña: la mostrada arriba'
  echo ''
