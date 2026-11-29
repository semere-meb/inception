#!/bin/sh

set -e

for var in DB_ROOT_PASS WP_DB_NAME WP_DB_USER WP_DB_USER_PASS; do
  eval ': "${'"$var"':?'"$var"' is not set}"'
done

[ -d /var/lib/mysql/mysql ] || mariadb-install-db

mariadbd --skip-networking &
PID=$!

until mariadb-admin ping --silent; do
  kill -0 "$PID" 2>/dev/null || { echo "mariadbd failed to start" >&2; exit 1; }
  sleep 1
done

mariadb -u mysql <<EOF
ALTER USER 'root'@'localhost' IDENTIFIED VIA unix_socket OR mysql_native_password USING PASSWORD('$DB_ROOT_PASS');
CREATE DATABASE IF NOT EXISTS \`$WP_DB_NAME\`;
CREATE USER IF NOT EXISTS '$WP_DB_USER'@'%' IDENTIFIED BY '$WP_DB_USER_PASS';
GRANT ALL PRIVILEGES ON \`$WP_DB_NAME\`.* TO '$WP_DB_USER'@'%';
EOF

mariadb-admin -u mysql shutdown
wait "$PID"

exec "$@"
