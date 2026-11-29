COMPOSE := docker compose -f srcs/docker-compose.yml

DATA_DIR := /home/$(USER)/data
export DATA_DIR

all: run

run:
	mkdir -p $(DATA_DIR)
	mkdir -p $(DATA_DIR)/mariadb
	mkdir -p $(DATA_DIR)/wordpress
	$(COMPOSE) up -d --build

stop:
	$(COMPOSE) down

clean:
	$(COMPOSE) down --rmi all --volumes

re: clean run


.PHONY: all run stop clean re
