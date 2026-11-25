FROM debian:bookworm

RUN apt update && apt install -y nginx && apt install -y openssl
RUN openssl req -x509 -nodes -days 365 \
  -newkey rsa:2048 -keyout /etc/nginx/key.pem \
  -out /etc/nginx/cert.pem \
  -subj "/CN=semebrah.42.fr" \
  -addext "subjectAltName=DNS:semebrah.42.fr"

COPY conf/default /etc/nginx/sites-available/default

CMD ["nginx", "-g", "daemon off;"]
