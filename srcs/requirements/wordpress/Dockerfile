FROM debian:bookworm-slim

RUN apt-get update && \
  apt-get install -y --no-install-recommends php-fpm php-mysql php-curl php-gd php-mbstring php-xml php-zip php-intl php-bcmath curl ca-certificates && \
  rm -rf /var/lib/apt/lists/*

RUN curl -O https://raw.githubusercontent.com/wp-cli/builds/gh-pages/phar/wp-cli.phar && \
  chmod +x wp-cli.phar && \
  mv wp-cli.phar /usr/local/bin/wp

RUN mkdir -p /var/www/html /run/php && \
  chown -R www-data:www-data /var/www/ /run/php

COPY --chmod=755 ./tools/42-wp-setup.sh /usr/local/bin/
COPY ./conf/www.conf /etc/php/8.2/fpm/pool.d/

WORKDIR /var/www/html

EXPOSE 9000

ENTRYPOINT ["42-wp-setup.sh"]
CMD ["php-fpm8.2", "-F"]
