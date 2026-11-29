# Developer Documentation

This guide explains how to set up, build, run and maintain the Inception stack
as a developer.

## 1. Setting up the environment from scratch

### Prerequisites

- A Linux virtual machine. The project must run in a VM.
- Docker Engine with the Compose v2 plugin (`docker compose version`).
- GNU `make`.
- Run `make` as the user whose home holds the data. The Makefile uses
  `/home/$USER/data`, so on the evaluation VM that user must be `semebrah`.
- Permission to use Docker (be in the `docker` group, or use `sudo`).

### Domain name

Point the project domain to the local machine:
```sh
echo "127.0.0.1   semebrah.42.fr" | sudo tee -a /etc/hosts
```

### Configuration files

| File                          | Tracked in git | Purpose                                                          |
|-------------------------------|----------------|------------------------------------------------------------------|
| `srcs/.env.example`           | yes            | Template listing every variable, all empty                       |
| `srcs/.env`                   | **no**         | Real values. Compose loads it into `wordpress` and `mariadb`, and uses it to fill `${DOMAIN_NAME}` for `nginx` |
| `secrets/*.txt`               | **no**         | Local credential files (`credentials.txt`, `db_password.txt`, `db_root_password.txt`) |
| `srcs/docker-compose.yml`     | yes            | Services, volumes, network                                       |

Create the env file from the template:
```sh
cp srcs/.env.example srcs/.env
```

Then fill in every variable:

| Variable          | Used by            | Description / example                                              |
|-------------------|--------------------|--------------------------------------------------------------------|
| `DOMAIN_NAME`     | nginx              | `semebrah.42.fr`. Used as the CN/SAN of the self-signed certificate |
| `DB_HOST`         | wordpress          | `mariadb` (the service name, resolved by Docker DNS)               |
| `DB_ROOT_PASS`    | mariadb            | Password of the MariaDB `root` account                             |
| `WP_DB_NAME`      | mariadb, wordpress | Database name, e.g. `wordpress`                                    |
| `WP_DB_USER`      | mariadb, wordpress | Database user WordPress connects as                                |
| `WP_DB_USER_PASS` | mariadb, wordpress | Password for `WP_DB_USER`                                          |
| `WP_ADMIN`        | wordpress          | WordPress admin login. Must **not** contain `admin`/`administrator` |
| `WP_ADMIN_PASS`   | wordpress          | Admin password                                                     |
| `WP_ADMIN_EMAIL`  | wordpress          | Admin e-mail                                                       |
| `WP_USER`         | wordpress          | Second (non-admin) WordPress user                                  |
| `WP_USER_PASS`    | wordpress          | Its password                                                       |
| `WP_USER_EMAIL`   | wordpress          | Its e-mail                                                         |
| `SITE_TITLE`      | wordpress          | Site title                                                         |
| `SITE_URL`        | wordpress          | `https://semebrah.42.fr`                                           |

Every setup script checks its required variables on start-up and exits with
`<VAR> is not set` if one is missing.

Note that the nginx `server_name` is written in
`srcs/requirements/nginx/conf/default` (`semebrah.42.fr`). If you change the
login or domain, update it there too.

### Secrets

`srcs/.env` and `secrets/` are listed in `.gitignore`. Never commit real values,
and never put a password in a Dockerfile. Check before you push:
```sh
git status --ignored
git check-ignore -v srcs/.env secrets/*
```

## 2. Building and launching

The Makefile at the root of the repository wraps Docker Compose. It uses
`COMPOSE := docker compose -f srcs/docker-compose.yml`.

| Target       | Does                                                                                   |
|--------------|----------------------------------------------------------------------------------------|
| `make` / `make run` | `mkdir -p /home/$USER/data/{mariadb,wordpress}`, exports `DATA_DIR`, then `docker compose up -d --build` |
| `make stop`  | `docker compose down`: removes the containers and the network. Volumes and data are kept |
| `make clean` | `docker compose down --rmi all --volumes`: also removes the built images and the named volumes |
| `make re`    | `clean` then `run`                                                                     |

`DATA_DIR` is set and exported by the Makefile. `docker-compose.yml` uses it in
the volume definitions and stops with `DATA_DIR is not set` if it is missing.
So always use `make`, or set `DATA_DIR` yourself when you call `docker compose`
directly:
```sh
DATA_DIR=/home/$USER/data docker compose -f srcs/docker-compose.yml up -d --build
```

### What happens on start-up

Images are built from `srcs/requirements/<service>/Dockerfile`, all on
`debian:bookworm-slim`, and tagged `<service>:inception`.

1. **mariadb** (`tools/42-db-setup.sh`, runs as user `mysql`):
   1. Runs `mariadb-install-db` if the data directory is empty.
   2. Starts a temporary `mariadbd --skip-networking`.
   3. Sets the root password, then creates the database and the WordPress user
      with `IF NOT EXISTS`.
   4. Shuts the temporary server down and runs `exec mariadbd`.
2. **wordpress** (`tools/42-wp-setup.sh`):
   1. Waits up to 30 s for a working login to MariaDB.
   2. If `wp-config.php` is missing: `wp core download`, `wp config create`,
      `wp core install` (admin user), and `wp user create` (second user).
   3. Gives `/var/www/html` to `www-data` and runs `exec php-fpm8.2 -F`, which
      listens on `9000` (`conf/www.conf`).
3. **nginx** (`tools/42-nginx-setup.sh`):
   1. Generates a self-signed RSA 2048 certificate in `/etc/nginx/ssl` if none
      exists.
   2. Runs `exec nginx -g "daemon off;"`, listening on `443` with TLSv1.2/1.3
      only and passing `*.php` to `wordpress:9000`.

Each script ends with `exec "$@"`, so the daemon becomes PID 1 and receives
stop signals correctly.

## 3. Managing containers and volumes

All `docker compose` commands below assume `-f srcs/docker-compose.yml`. They
also need `DATA_DIR` set (see above) when they touch volumes.

**Status and logs**
```sh
docker compose -f srcs/docker-compose.yml ps
docker compose -f srcs/docker-compose.yml logs -f            # all services
docker logs -f wordpress                                     # one service
```

**Open a shell or run commands in a container**
```sh
docker exec -it nginx sh
docker exec -it wordpress wp --allow-root plugin list
docker exec -it mariadb mariadb -u root -p                   # DB_ROOT_PASS
```

**Rebuild a single service after editing its Dockerfile, conf or tools**
```sh
DATA_DIR=/home/$USER/data docker compose -f srcs/docker-compose.yml up -d --build wordpress
```

**Test the restart policy.** The container should come back `Up` by itself:
```sh
docker exec mariadb sh -c 'kill 1'
docker compose -f srcs/docker-compose.yml ps
```

**Images, network and volumes**
```sh
docker images | grep inception
docker network inspect inception
docker volume ls                       # shows: mariadb, wordpress
docker volume inspect wordpress        # Options.device -> /home/semebrah/data/wordpress
```

## 4. Where the data is stored and how it persists

| Named volume | Mounted in container            | Host location                  | Content                          |
|--------------|---------------------------------|--------------------------------|----------------------------------|
| `mariadb`    | `mariadb:/var/lib/mysql`        | `/home/semebrah/data/mariadb`  | MariaDB data files               |
| `wordpress`  | `wordpress:/var/www/html` and `nginx:/var/www/html` | `/home/semebrah/data/wordpress` | WordPress core, `wp-config.php`, themes, plugins, uploads |

Both are **Docker named volumes** (`driver: local`). Their `driver_opts`
(`type: none`, `o: bind`, `device: ${DATA_DIR}/<name>`) store the data in the
required host directory, and Docker still manages the volumes.

**How persistence works**
- `make stop` / `docker compose down` removes only the containers. On the next
  `make`, the setup scripts find the existing database and `wp-config.php` and
  skip initialisation, so all content is kept.
- `make clean` removes the volume *objects*, but the files in
  `/home/semebrah/data` stay. The next `make` re-attaches them and reuses the
  existing data.
- The TLS certificate lives inside the nginx container, not in a volume. It is
  generated again whenever the container is recreated.

### Full reset

To start again from an empty database and a fresh WordPress install (for
example after changing credentials in `.env`):
```sh
make clean
sudo rm -rf /home/$USER/data      # files are owned by container users, so sudo is needed
make
```
