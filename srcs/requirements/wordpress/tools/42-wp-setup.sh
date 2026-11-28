#!/bin/sh

set -e

: "${DB_HOST:?DB_HOST is not set}"
: "${DB_NAME:?DB_NAME is not set}"

: "${DB_ADMIN:?DB_ADMIN is not set}"
: "${DB_ADMIN_PASSWORD:?DB_ADMIN_PASSWORD is not set}"
: "${DB_ADMIN_EMAIL:?DB_ADMIN_EMAIL is not set}"

: "${DB_USER:?DB_USER is not set}"
: "${DB_USER_PASSWORD:?DB_USER_PASSWORD is not set}"

: "${SITE_TITLE:?SITE_TITLE is not set}"
: "${SITE_URL:?SITE_URL is not set}"

until php -r 'mysqli_report(MYSQLI_REPORT_OFF); exit(@mysqli_connect(getenv("DB_HOST"), getenv("DB_USER"), getenv("DB_USER_PASSWORD"), getenv("DB_NAME")) ? 0 : 1);'; do
  i=$((i+1)); [ "$i" -ge 30 ] && { echo "mariadb not reachable"; exit 1; }
  echo "waiting for mariadb... ($i)"
  sleep 1
done

if [ ! -f /var/www/html/wp-config.php ]; then
  wp core download --allow-root 

  wp config create --allow-root \
    --dbhost="$DB_HOST:3306" \
    --dbname="$DB_NAME" \
    --dbuser="$DB_USER" \
    --dbpass="$DB_USER_PASSWORD"

  wp core install --allow-root \
    --url="$SITE_URL" \
    --title="$SITE_TITLE" \
    --admin_user="$DB_ADMIN" \
    --admin_password="$DB_ADMIN_PASSWORD" \
    --admin_email="$DB_ADMIN_EMAIL"
fi

chown -R www-data:www-data /var/www/html

exec "$@"
