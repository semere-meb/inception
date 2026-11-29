#!/bin/sh

set -e

: "${DB_ROOT_PASSWORD:?DB_ROOT_PASSWORD is not set}"

: "${WP_DB_NAME:?WP_DB_NAME is not set}"

: "${WP_ADMIN:?WP_ADMIN is not set}"
: "${WP_ADMIN_PASSWORD:?WP_ADMIN_PASSWORD is not set}"

[ -d /var/lib/mysql/mysql ] || mariadb-install-db

mariadbd --skip-networking &

until mariadb-admin ping --silent; do sleep 1; done

mariadb -u mysql <<EOF
CREATE DATABASE IF NOT EXISTS \`$WP_DB_NAME\`;
CREATE USER IF NOT EXISTS '$WP_ADMIN'@'%' IDENTIFIED BY '$WP_ADMIN_PASSWORD';
GRANT ALL PRIVILEGES ON \`$WP_DB_NAME\`.* TO '$WP_ADMIN'@'%';
EOF

mariadb-admin -u mysql shutdown

exec "$@"
