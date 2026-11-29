#!/bin/sh

set -e

: "${DB_ROOT_PASSWORD:?DB_ROOT_PASSWORD is not set}"

: "${WP_DB_NAME:?WP_DB_NAME is not set}"

: "${WP_ADMIN:?WP_ADMIN is not set}"
: "${WP_ADMIN_PASSWORD:?WP_ADMIN_PASSWORD is not set}"

: "${WP_USER:?WP_USER is not set}"
: "${WP_USER_PASSWORD:?WP_USER_PASSWORD is not set}"

mariadbd --skip-networking &

until mariadb-admin ping --silent; do sleep 1; done

mariadb -u mysql -e "CREATE DATABASE IF NOT EXISTS \`$WP_DB_NAME\`;"

mariadb -u mysql -e "CREATE USER IF NOT EXISTS '$WP_ADMIN'@'%' IDENTIFIED BY '$WP_ADMIN_PASSWORD';"
mariadb -u mysql -e "GRANT ALL PRIVILEGES ON *.* TO '$WP_ADMIN'@'%';"

mariadb -u mysql -e "CREATE USER IF NOT EXISTS '$WP_USER'@'%' IDENTIFIED BY '$WP_USER_PASSWORD';"
mariadb -u mysql -e "GRANT ALL PRIVILEGES ON *.* TO '$WP_USER'@'%';"

mariadb-admin -u mysql shutdown

exec "$@"
