#!/bin/sh

set -e

for var in DB_HOST WP_DB_NAME WP_DB_USER WP_DB_USER_PASS WP_ADMIN WP_ADMIN_PASS WP_ADMIN_EMAIL WP_USER WP_USER_PASS WP_USER_EMAIL SITE_TITLE SITE_URL; do
  eval ': "${'"$var"':?'"$var"' is not set}"'
done

until php -r 'mysqli_report(MYSQLI_REPORT_OFF); exit(@mysqli_connect(getenv("DB_HOST"), getenv("WP_DB_USER"),
  getenv("WP_DB_USER_PASS"), getenv("WP_DB_NAME")) ? 0 : 1);'; do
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
    --dbpass="$WP_DB_USER_PASS"

  wp core is-installed --allow-root 2>/dev/null || {
    wp core install --allow-root \
      --url="$SITE_URL" \
      --title="$SITE_TITLE" \
      --admin_user="$WP_ADMIN" \
      --admin_password="$WP_ADMIN_PASS" \
      --admin_email="$WP_ADMIN_EMAIL" \
      --skip-email

    wp user create --allow-root \
    "$WP_USER" "$WP_USER_EMAIL" \
    --user_pass="$WP_USER_PASS"
  }
fi

chown -R www-data:www-data /var/www/html

exec "$@"
