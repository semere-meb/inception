#!/bin/sh

set -e

: "${DB_NAME:?DB_NAME is not set}"

: "${DB_ADMIN:?DB_ADMIN is not set}"
: "${DB_ADMIN_PASSWORD:?DB_ADMIN_PASSWORD is not set}"

: "${DB_USER:?DB_USERis not set}"
: "${DB_USER_PASSWORD:?DB_USER_PASSWORD is not set}"

mariadbd --skip-networking &

until mariadb-admin ping --silent; do sleep 1; done

mariadb -u mysql -e "CREATE DATABASE IF NOT EXISTS \`$DB_NAME\`;"

mariadb -u mysql -e "CREATE USER IF NOT EXISTS '$DB_ADMIN'@'%' IDENTIFIED BY '$DB_ADMIN_PASSWORD';"
mariadb -u mysql -e "GRANT ALL PRIVILEGES ON *.* TO '$DB_ADMIN'@'%';"

mariadb -u mysql -e "CREATE USER IF NOT EXISTS '$DB_USER'@'%' IDENTIFIED BY '$DB_USER_PASSWORD';"
mariadb -u mysql -e "GRANT ALL PRIVILEGES ON *.* TO '$DB_USER'@'%';"

mariadb-admin -u mysql shutdown

exec "$@"
