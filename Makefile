COMPOSE := docker compose -f srcs/docker-compose.yaml

DATA_DIR := /home/$(USER)/data
export DATA_DIR

all: run

run:
	mkdir -p $(DATA_DIR)
	mkdir -p $(DATA_DIR)/mariadb
	$(COMPOSE) up -d --build

stop:
	$(COMPOSE) down

clean:
	$(COMPOSE) down --rmi all --volumes


.PHONY: all run stop clean
