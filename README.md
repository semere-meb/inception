*This project has been created as part of the 42 curriculum by semebrah.*

# Inception

## Description

Inception is a system administration project. The goal is to build a small web
infrastructure with **Docker Compose** inside a virtual machine. Every image is
built from our own Dockerfiles. No ready-made images are pulled, apart from the
Debian base image.

The stack serves a **WordPress** website over HTTPS at `https://semebrah.42.fr`.
It has three services, and each one runs in its own container:

| Service     | Image                 | Role                                                          | Port (internal)      |
|-------------|-----------------------|---------------------------------------------------------------|----------------------|
| `nginx`     | `nginx:inception`     | Only entry point. Terminates TLS (v1.2/v1.3) and forwards PHP requests | `443` (published) |
| `wordpress` | `wordpress:inception` | WordPress + PHP-FPM 8.2, set up with WP-CLI (no web server)   | `9000`               |
| `mariadb`   | `mariadb:inception`   | MariaDB server that stores the WordPress database             | `3306`               |

```
                 HTTPS :443
  Browser  ───────────────────►  ┌─────────┐   FastCGI :9000   ┌───────────┐   SQL :3306   ┌─────────┐
                                 │  nginx  │ ────────────────► │ wordpress │ ────────────► │ mariadb │
                                 └────┬────┘                   └─────┬─────┘               └────┬────┘
                                      │      docker network "inception"                         │
                                      └──────────────┬───────────────┘                          │
                                              volume "wordpress"                         volume "mariadb"
                                         /home/semebrah/data/wordpress               /home/semebrah/data/mariadb
```

### Use of Docker and sources included in the project

```
.
├── Makefile                      # builds and runs the whole stack through docker compose
├── secrets/                      # local-only credential files (git-ignored)
└── srcs/
    ├── .env.example              # template of every variable the stack needs
    ├── .env                      # real values (git-ignored)
    ├── docker-compose.yml        # services, named volumes, network, restart policy
    └── requirements/
        ├── mariadb/
        │   ├── Dockerfile
        │   ├── conf/99-server.cnf        # bind MariaDB to 0.0.0.0 so other containers can reach it
        │   └── tools/42-db-setup.sh      # first-run init: root password, database, WP user
        ├── nginx/
        │   ├── Dockerfile
        │   ├── conf/default              # TLS-only server block, FastCGI to wordpress:9000
        │   └── tools/42-nginx-setup.sh   # generates a self-signed certificate on first start
        └── wordpress/
            ├── Dockerfile
            ├── conf/www.conf             # PHP-FPM pool listening on TCP 9000
            └── tools/42-wp-setup.sh      # waits for MariaDB, downloads/installs WordPress, creates users
```

### Main design choices

- **Base image:** `debian:bookworm-slim`, the penultimate stable Debian release.
  Each image is tagged `<service>:inception` and never uses `latest`.
- **One process per container, running as PID 1.** Each Dockerfile has an
  `ENTRYPOINT` setup script and a `CMD` that starts the real daemon in the
  foreground (`nginx -g "daemon off;"`, `php-fpm8.2 -F`, `mariadbd`). The script
  runs its setup and then calls `exec "$@"`, so the daemon replaces the shell
  and receives signals directly. No `tail -f`, `sleep infinity` or `while true`
  is used.
- **Idempotent setup scripts.** They can run again on every restart without
  breaking anything:
  - MariaDB is initialised only if `/var/lib/mysql/mysql` does not exist.
  - The SQL statements use `IF NOT EXISTS`.
  - WordPress is installed only if `wp-config.php` is missing.
  - The TLS certificate is generated only if it is not already there.
- **Fail early.** Every script first checks that its required environment
  variables are set and stops with a clear error if one is missing.
- **Start-up order.** `depends_on` only orders container creation. The WordPress
  script therefore waits until MariaDB accepts a real login (up to 30 s) before
  it runs WP-CLI.
- **MariaDB runs as the unprivileged `mysql` user.** The init script starts a
  temporary server with `--skip-networking`, applies the SQL and shuts it down.
  Then it `exec`s the real server.
- **TLS:** nginx only accepts `TLSv1.2` and `TLSv1.3`, and listens only on 443.
  The certificate is self-signed for `$DOMAIN_NAME`.
- **Resilience:** every service has `restart: always`.

### Virtual Machines vs Docker

| Virtual Machine                                                  | Docker container                                               |
|------------------------------------------------------------------|----------------------------------------------------------------|
| Emulates full hardware and runs its own guest kernel             | Shares the host kernel and is isolated with namespaces and cgroups |
| Heavy: GBs of disk, boots in tens of seconds                     | Light: MBs of image, starts in milliseconds to seconds         |
| Strong isolation (hypervisor boundary)                           | Weaker isolation (a kernel exploit affects every container)    |
| Usually set up by hand or with provisioning tools                | Described as code (Dockerfile) and easy to reproduce           |

In this project both are used. The VM gives a disposable and isolated machine.
Docker splits the services inside it into small, reproducible units.

### Secrets vs Environment Variables

**Environment variables**
- Easy to use and supported everywhere. Compose loads them from `srcs/.env`.
- Their values can be seen with `docker inspect`, in `/proc/<pid>/environ`, and
  can end up in logs or in child processes.

**Docker secrets**
- Each secret is mounted as a file under `/run/secrets/<name>`, readable only
  inside the containers that ask for it.
- Secrets do not appear in `docker inspect` or in the process environment, so
  they are the safer choice for passwords.

**What this project does:** all configuration, including the passwords, goes
through environment variables loaded from `srcs/.env`. That file is git-ignored,
and only the empty template `srcs/.env.example` is committed. The `secrets/`
directory (`credentials.txt`, `db_password.txt`, `db_root_password.txt`) is also
git-ignored and is kept for a move to Docker secrets. No credential is ever
written in a Dockerfile or committed to the repository.

### Docker Network vs Host Network

- **Host network** (`network_mode: host`) removes network isolation. The
  container uses the host's interfaces directly, and every port it opens is open
  on the host. The subject forbids it.
- **User-defined bridge network** (here, `inception`):
  - gives the containers a private network with built-in DNS, so `wordpress`
    reaches the database at `mariadb:3306` and nginx reaches PHP at
    `wordpress:9000`;
  - keeps everything else hidden from the outside. Only port `443` of nginx is
    published, so nginx is the single entry point.

### Docker Volumes vs Bind Mounts

- **Bind mount:** maps any host path into a container. It depends on the host's
  directory layout and permissions, and Docker does not manage it (no
  `docker volume ls`, no lifecycle).
- **Named volume:** created, named and managed by Docker (`docker volume
  inspect`, `docker volume rm`). It is portable and decoupled from the host
  layout.

This project uses two **named volumes**, `mariadb` and `wordpress`. To meet the
requirement that the data lives in `/home/semebrah/data`, they use the `local`
driver with `driver_opts` (`type: none`, `o: bind`, `device: ${DATA_DIR}/...`).
They are still Docker named volumes: they show up in `docker volume ls` and
Docker manages them. Only their storage location on the host is fixed.

## Instructions

### Prerequisites

- A Linux virtual machine with Docker Engine and the Docker Compose plugin
  (`docker compose`).
- `make`.
- Your user is in the `docker` group, or you can use `sudo`.
- The domain points to the VM. Add this line to `/etc/hosts`:
  ```
  127.0.0.1   semebrah.42.fr
  ```

### Configuration

```sh
cp srcs/.env.example srcs/.env
$EDITOR srcs/.env       # fill in every variable (see DEV_DOC.md for details)
```

The WordPress administrator username must **not** contain `admin` or
`administrator` (in any case).

### Build and run

| Command     | Effect                                                                      |
|-------------|-----------------------------------------------------------------------------|
| `make`      | Creates `/home/$USER/data/{mariadb,wordpress}`, then builds and starts all containers |
| `make stop` | Stops and removes the containers. Data is kept                              |
| `make clean`| Stops the stack and removes its containers, images and volumes              |
| `make re`   | `clean` then `make`                                                         |

Then open **https://semebrah.42.fr** and accept the self-signed certificate.

More documentation:
- [USER_DOC.md](USER_DOC.md): using and checking the running stack.
- [DEV_DOC.md](DEV_DOC.md): setting up, building and maintaining the project.

## Resources

- [Docker documentation](https://docs.docker.com/): [Dockerfile reference](https://docs.docker.com/reference/dockerfile/), [Dockerfile best practices](https://docs.docker.com/build/building/best-practices/)
- [Docker Compose file reference](https://docs.docker.com/reference/compose-file/)
- [Docker volumes](https://docs.docker.com/engine/storage/volumes/) and [bind mounts](https://docs.docker.com/engine/storage/bind-mounts/)
- [Docker networking (bridge)](https://docs.docker.com/engine/network/drivers/bridge/)
- [Docker secrets in Compose](https://docs.docker.com/compose/how-tos/use-secrets/)
- [NGINX: configuring HTTPS servers](https://nginx.org/en/docs/http/configuring_https_servers.html)
- [PHP-FPM configuration](https://www.php.net/manual/en/install.fpm.configuration.php)
- [WP-CLI commands](https://developer.wordpress.org/cli/commands/)
- [WP-CLI handbook: installing WP-CLI](https://make.wordpress.org/cli/handbook/guides/installing/)
- [WP-CLI handbook: how to install WordPress](https://make.wordpress.org/cli/handbook/how-to/how-to-install/)
- [MariaDB Knowledge Base](https://mariadb.com/kb/en/)
- [Docker and the PID 1 problem](https://blog.phusion.nl/2015/01/20/docker-and-the-pid-1-zombie-reaping-problem/)

### Use of AI

AI was used as a helper. Every suggestion was tested in the VM and
understood before it was kept.

- **Debugging:** reading container logs to find the causes of restart loops,
  such as WordPress starting before MariaDB was ready.
- **Best practices:** reviewing the Dockerfiles and scripts (PID 1 and
  `exec "$@"`, foreground daemons, setup scripts that are safe to re-run).
- **Idea validation:** challenging design choices such as named volumes with
  `driver_opts`, and Docker secrets vs `.env`.
- **Documentation:** drafting `README.md`, `USER_DOC.md` and `DEV_DOC.md`,
  then checking them against the running stack and the official docs.
