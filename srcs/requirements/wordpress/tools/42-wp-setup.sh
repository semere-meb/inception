#!/bin/sh

set -e

: "${DB_HOST:?DB_HOST is not set}"
: "${WP_DB_NAME:?WP_DB_NAME is not set}"

: "${WP_ADMIN:?WP_ADMIN is not set}"
: "${WP_ADMIN_PASSWORD:?WP_ADMIN_PASSWORD is not set}"
: "${WP_ADMIN_EMAIL:?WP_ADMIN_EMAIL is not set}"

: "${WP_USER:?WP_USER is not set}"
: "${WP_USER_PASSWORD:?WP_USER_PASSWORD is not set}"
: "${WP_USER_EMAIL:?WP_USER_EMAIL is not set}"

: "${WP_DB_USER:?WP_DB_USER is not set}"
: "${WP_DB_USER_PASSWORD:?WP_DB_USER_PASSWORD is not set}"

: "${SITE_TITLE:?SITE_TITLE is not set}"
: "${SITE_URL:?SITE_URL is not set}"

until php -r 'mysqli_report(MYSQLI_REPORT_OFF); exit(@mysqli_connect(getenv("DB_HOST"), getenv("WP_DB_USER"),
  getenv("WP_DB_USER_PASSWORD"), getenv("WP_DB_NAME")) ? 0 : 1);'; do
  i=$((i+1)); [ "$i" -ge 30 ] && { echo "mariadb not reachable"; exit 1; }
  echo "waiting for mariadb... ($i)"
  sleep 1
done

if [ ! -f /var/www/html/wp-config.php ]; then
  wp core download --allow-root

  wp config create --allow-root \
    --dbhost="$DB_HOST:3306" \
    --dbname="$WP_DB_NAME" \
    --dbuser="$WP_DB_USER" \
    --dbpass="$WP_DB_USER_PASSWORD"

  wp core install --allow-root \
    --url="$SITE_URL" \
    --title="$SITE_TITLE" \
    --admin_user="$WP_ADMIN" \
    --admin_password="$WP_ADMIN_PASSWORD" \
    --admin_email="$WP_ADMIN_EMAIL" \
    --skip-email

  wp user create --allow-root \
  "$WP_USER" "$WP_USER_EMAIL" \
  --user_pass="$WP_USER_PASSWORD"
fi

chown -R www-data:www-data /var/www/html

exec "$@"
