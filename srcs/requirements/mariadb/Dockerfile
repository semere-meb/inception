FROM debian:bookworm-slim

RUN apt-get update && \
  apt-get install -y --no-install-recommends mariadb-server && \
  rm -rf /var/lib/apt/lists/*

RUN mkdir -p /run/mysqld && chown mysql:mysql /run/mysqld

EXPOSE 3306

CMD ["mysqld"]
