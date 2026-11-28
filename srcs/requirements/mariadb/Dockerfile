FROM debian:bookworm-slim

RUN apt-get update && \
  apt-get install -y --no-install-recommends mariadb-server && \
  rm -rf /var/lib/apt/lists/*

RUN mkdir -p /run/mysqld && chown mysql:mysql /run/mysqld

COPY ./conf/99-server.cnf /etc/mysql/mariadb.conf.d/
COPY --chmod=755 ./tools/42-db-setup.sh /usr/local/bin/

USER mysql

EXPOSE 3306

ENTRYPOINT ["42-db-setup.sh"]
CMD ["mariadbd"]
