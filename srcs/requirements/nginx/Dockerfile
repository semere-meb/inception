FROM debian:bookworm-slim

RUN apt-get update && apt-get install -y --no-install-recommends nginx openssl && \
  rm -rf /var/lib/apt/lists/* && \
  mkdir -p /etc/nginx/ssl/ && \
  openssl req -x509 -nodes -days 365 \
    -out /etc/nginx/ssl/cert.pem \
    -newkey rsa:2048 -keyout /etc/nginx/ssl/key.pem \
    -subj "/CN=semebrah.42.fr" \
    -addext "subjectAltName=DNS:semebrah.42.fr"

COPY conf/default /etc/nginx/sites-available/default

EXPOSE 443

CMD ["nginx", "-g", "daemon off;"]
