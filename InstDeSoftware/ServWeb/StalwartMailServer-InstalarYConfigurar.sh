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

# Descargar el script de instalación
  cd /tmp
  curl --proto '=https' --tlsv1.2 -sSf https://get.stalw.art/install.sh -o install.sh

# Ejecutar el script
  sudo sh install.sh /opt/stalwart

#
  echo ''
  echo '  Este password que ves aquí:'
  echo ''
  journalctl -u stalwart -n 200 | grep -A8 'bootstrap mode' | grep 'assword:'
  echo ''
  echo '    es el password del usuario admin.'
  echo ''
  vIPLocal=$(hostname -I | sed 's- --g')
  echo '  Loguéate en la web:'
  echo "    http://$vIPLocal:8080/admin"
  echo '  con el usuario admin y esa contraseña y empieza a configurar el servidor.'
  echo ''
