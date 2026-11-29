# User Documentation

This guide is for anyone who runs or administers the Inception stack. It
explains what the stack provides and how to use it day to day.

## 1. Services provided

The stack hosts a WordPress website at **https://semebrah.42.fr**. It runs three
containers:

| Container   | What it does                                                                      | Reachable from outside? |
|-------------|-----------------------------------------------------------------------------------|-------------------------|
| `nginx`     | Web server and only entry point. Serves the site over HTTPS (TLS 1.2/1.3) on port 443 | Yes, port **443** only |
| `wordpress` | Runs WordPress (PHP-FPM). Builds the pages that nginx sends back                  | No, internal network only |
| `mariadb`   | Database that stores posts, pages, users and settings                             | No, internal network only |

Website files and database data are stored on the host in `/home/semebrah/data/`.
They survive restarts and reboots.

## 2. Starting and stopping the project

Run these commands from the root of the repository:

| Action                                   | Command      |
|------------------------------------------|--------------|
| Start (builds the images the first time) | `make`       |
| Stop (data is kept)                      | `make stop`  |
| Rebuild from scratch                     | `make re`    |
| Remove containers, images and volumes    | `make clean` |

The first start takes longer than the next ones because WordPress is downloaded
and installed. If a container crashes, it restarts on its own
(`restart: always`).

> `make clean` removes the Docker volumes, but the files in
> `/home/semebrah/data/` stay. See [DEV_DOC.md](DEV_DOC.md#full-reset) for how to
> wipe them as well.

## 3. Accessing the website and the administration panel

1. Make sure `semebrah.42.fr` points to the machine. `/etc/hosts` must contain:
   ```
   127.0.0.1   semebrah.42.fr
   ```
2. Open **https://semebrah.42.fr**. The certificate is self-signed, so the
   browser shows a warning. Accept it to continue.
3. Open the admin panel at **https://semebrah.42.fr/wp-admin** (or
   `/wp-login.php`). Log in with the administrator account described below.

Plain `http://` (port 80) is not served. Only HTTPS on port 443 works.

## 4. Credentials

All credentials are stored in **`srcs/.env`**. This file is local only and never
committed to git. `srcs/.env.example` lists the expected variables with empty
values.

| Purpose                     | Variables                                         |
|-----------------------------|---------------------------------------------------|
| WordPress administrator     | `WP_ADMIN`, `WP_ADMIN_PASS`, `WP_ADMIN_EMAIL`     |
| WordPress regular user      | `WP_USER`, `WP_USER_PASS`, `WP_USER_EMAIL`        |
| Database user for WordPress | `WP_DB_USER`, `WP_DB_USER_PASS`, `WP_DB_NAME`     |
| MariaDB root                | `DB_ROOT_PASS`                                    |

The `secrets/` folder is also git-ignored and is meant for local credential
files.

**Changing credentials**
- The accounts are created only on the very first start, so editing `.env`
  later does not change existing accounts.
- To change a WordPress password, use the admin panel (*Users → Profile*) or
  WP-CLI:
  ```sh
  docker exec wordpress wp user update <username> --user_pass='<new-password>' --allow-root
  ```
- To apply new database credentials, you need a full reset (see
  [DEV_DOC.md](DEV_DOC.md#full-reset)).

Never share or commit `srcs/.env`.

## 5. Checking that the services are running

**Container status.** All three should be `Up`:
```sh
docker compose -f srcs/docker-compose.yml ps
```

**Logs** (add `-f` to follow them live):
```sh
docker logs nginx
docker logs wordpress
docker logs mariadb
```

**Website responds over HTTPS:**
```sh
curl -kI https://semebrah.42.fr          # expect HTTP/1.1 200 OK (or a 30x redirect)
```

**Only TLS 1.2 and 1.3 are accepted:**
```sh
openssl s_client -connect semebrah.42.fr:443 -tls1_2 </dev/null   # handshake succeeds
openssl s_client -connect semebrah.42.fr:443 -tls1_1 </dev/null   # handshake fails
```

**WordPress users.** There should be two: the administrator and a regular user.
```sh
docker exec wordpress wp user list --allow-root
```

**Database is reachable** (it asks for `WP_DB_USER_PASS`):
```sh
docker exec -it mariadb mariadb -u <WP_DB_USER> -p <WP_DB_NAME> -e "SHOW TABLES;"
```

**If something goes wrong:**
- A container keeps restarting: read its logs. The setup scripts say clearly
  when a variable in `.env` is missing (`<VAR> is not set`).
- WordPress prints `mariadb not reachable`: check that the `mariadb` container
  is `Up` and that the database credentials in `.env` are correct.
