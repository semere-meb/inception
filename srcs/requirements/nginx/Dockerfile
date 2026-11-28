FROM debian:bookworm-slim

RUN apt-get update && \
  apt-get install -y --no-install-recommends nginx openssl && \
  rm -rf /var/lib/apt/lists/*

COPY conf/default /etc/nginx/sites-available/default
COPY --chmod=755 tools/42-nginx-setup.sh /usr/local/bin/

EXPOSE 443

ENTRYPOINT ["42-nginx-setup.sh"]
CMD ["nginx", "-g", "daemon off;"]
