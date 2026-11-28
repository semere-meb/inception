FROM debian:bookworm-slim

RUN apt-get update && \
  apt-get install -y --no-install-recommends mariadb-server && \
  rm -rf /var/lib/apt/lists/*

RUN mkdir -p /run/mysqld && chown mysql:mysql /run/mysqld

COPY ./conf/99-server.cnf /etc/mysql/mariadb.conf.d/99-server.cnf
COPY --chmod=755 ./tools/db-init.sh /usr/local/bin/

USER mysql

EXPOSE 3306

ENTRYPOINT ["db-init.sh"]
CMD ["mariadbd"]
