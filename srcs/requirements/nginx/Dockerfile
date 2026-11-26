FROM debian:bookworm-slim

RUN apt-get update && \
  apt-get install -y --no-install-recommends nginx openssl && \
  rm -rf /var/lib/apt/lists/*

COPY conf/default /etc/nginx/sites-available/default
COPY tools/setup.sh /usr/local/bin/setup.sh
RUN chmod +x /usr/local/bin/setup.sh

EXPOSE 443

ENTRYPOINT ["setup.sh"]
CMD ["nginx", "-g", "daemon off;"]
