#!/bin/sh

set -e

: "${DB_USER:?DB_USERis not set}"
: "${DB_USER_PASSWORD:?DB_USER_PASSWORD is not set}"

mariadbd --skip-networking &

until mariadb-admin ping --silent; do sleep 1; done

mariadb -u mysql -e "CREATE USER IF NOT EXISTS '$DB_USER'@'%' IDENTIFIED BY '$DB_USER_PASSWORD';"
mariadb -u mysql -e "GRANT ALL PRIVILEGES ON *.* TO '$DB_USER'@'%';"

mariadb-admin -u mysql shutdown

exec "$@"
