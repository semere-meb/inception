#!/bin/sh

set -e

for var in DB_ROOT_PASS WP_DB_NAME WP_DB_USER WP_DB_USER_PASS; do
  eval ': "${'"$var"':?'"$var"' is not set}"'
done

[ -d /var/lib/mysql/mysql ] || mariadb-install-db

mariadbd --skip-networking &

until mariadb-admin ping --silent; do sleep 1; done

mariadb -u mysql <<EOF
CREATE DATABASE IF NOT EXISTS \`$WP_DB_NAME\`;
CREATE USER IF NOT EXISTS '$WP_DB_USER'@'%' IDENTIFIED BY '$WP_DB_USER_PASS';
GRANT ALL PRIVILEGES ON \`$WP_DB_NAME\`.* TO '$WP_DB_USER'@'%';
EOF

mariadb-admin -u mysql shutdown

exec "$@"
