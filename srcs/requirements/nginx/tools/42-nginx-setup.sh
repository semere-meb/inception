#!/bin/sh

set -e

for var in DOMAIN_NAME; do
  eval ': "${'"$var"':?'"$var"' is not set}"'
done

SSL_DIR=/etc/nginx/ssl
CERT="$SSL_DIR/cert.pem"
KEY="$SSL_DIR/key.pem"

if [ ! -f "$CERT" ] || [ ! -f "$KEY" ]; then
	echo "SETUP: Generating certificate for $DOMAIN_NAME"
  mkdir -p "$SSL_DIR"
  openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
    -out "$CERT" -keyout "$KEY" \
    -subj "/CN=$DOMAIN_NAME" \
    -addext "subjectAltName=DNS:$DOMAIN_NAME"
  chmod 600 "$KEY"
	echo "SETUP: Generated a certificate successfully"
fi

sed -i "s/__DOMAIN_NAME__/$DOMAIN_NAME/g" /etc/nginx/sites-available/default

exec "$@"
