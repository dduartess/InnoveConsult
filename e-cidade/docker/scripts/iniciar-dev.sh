#!/bin/bash

# Habilita o vhost do e-cidade no apache2
sudo a2ensite ecidade.conf

# Garante diretórios de escrita para Laravel e extensão Desktop.
sudo mkdir -p /var/www/html/storage/logs /var/www/html/extension/log
sudo chown -R contass:www-data /var/www/html/storage /var/www/html/extension/log
sudo find /var/www/html/storage -type d -exec chmod 2775 {} \;
sudo find /var/www/html/storage -type f -exec chmod 664 {} \;
sudo chmod 2775 /var/www/html/extension/log
sudo find /var/www/html/extension/log -type f -exec chmod 664 {} \;

# Preferencias legadas utilizadas no login sem popup
if [ ! -f /var/www/html/legacy_config/preferencias.json ] && [ -f /var/www/html/config/preferencias.json.dist ]; then
  sudo cp /var/www/html/config/preferencias.json.dist /var/www/html/legacy_config/preferencias.json
fi
sudo chown contass:www-data /var/www/html/legacy_config/preferencias.json 2>/dev/null || true
sudo chmod 664 /var/www/html/legacy_config/preferencias.json 2>/dev/null || true

# Em ambiente de desenvolvimento, permitimos instalar dependencias no startup.
# Defina COMPOSER_INSTALL_ON_START=0 para pular essa etapa.
COMPOSER_FILE=composer.json
COMPOSER_INSTALL_ON_START=${COMPOSER_INSTALL_ON_START:-1}
if [ -f "$COMPOSER_FILE" ] && [ "$COMPOSER_INSTALL_ON_START" = "1" ]; then
    composer install
fi

# Inicializa o supervisord
exec /usr/bin/supervisord -n -c /etc/supervisor/supervisord.conf
