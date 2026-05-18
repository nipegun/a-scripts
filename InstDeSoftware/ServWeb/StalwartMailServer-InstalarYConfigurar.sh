#!/bin/sh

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
