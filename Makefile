#
# VARIABLES
#
MAKEFLAGS						+= --no-print-directory
SHELL								:= /bin/bash

INFRA_BIN						:= tofu
INFRA_DIR						:= platform/terraform

AUTO_DIR						:= platform/ansible
AUTO_ARGS						:= -vv
AUTO_PLAYBOOK				:= setup

#
# HELP
#
.PHONY: help install up down infra-format infra-plan infra-apply infra-destroy auto-run docker-up docker-build docker-down
help: ## Show this help and exit
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' \
		$(MAKEFILE_LIST) \
		| awk 'BEGIN {FS = ":.*?## "}; {printf "\033[36m%-25s\033[0m %s\n", $$1, $$2}'

#
# INSTALLING
#
install: ## Install project dependencies
	@echo "Installing infra project dependencies"
	cd $(INFRA_DIR) && \
		$(INFRA_BIN) init
	@echo "Installing automation project dependencies"
	cd $(AUTO_DIR) && \
		uv sync --dev

#
# GENERAL
#
up: infra-apply auto-run  ## Create all infrastructure and start automation
down: infra-destroy  ## Destroy all VM's

#
# INFRA
#
infra-format: ## Format all files .tf
	@echo "[ $(INFRA_BIN) ] Formating .tf files"
	@cd $(INFRA_DIR) && \
		$(INFRA_BIN) fmt

infra-validate: infra-format ## Validate all files .tf
	@echo "[ $(INFRA_BIN) ] Validate .tf files"
	@cd $(INFRA_DIR) && \
		$(INFRA_BIN) fmt

infra-plan: infra-validate ## Plan changes in infrastructure
	@echo "[ $(INFRA_BIN) ] Printing plan"
	@cd $(INFRA_DIR) && \
		$(INFRA_BIN) plan

infra-apply: infra-validate ## Apply changes in infrastructure
	@echo "[ $(INFRA_BIN) ] Apply changes!"
	@cd $(INFRA_DIR) && \
		$(INFRA_BIN) apply -auto-approve

infra-destroy: infra-validate ## Destroy all infrastructure
	@echo "[ $(INFRA_BIN) ] Destroy everything"
	@cd $(INFRA_DIR) && \
		$(INFRA_BIN) destroy -auto-approve

#
# AUTOMATION
#
auto-run: ## Run ansible playbook $(AUTO_PLAYBOOK)
	@echo "[ Ansible ] Starting playbook $(AUTO_PLAYBOOK) with $(AUTO_ARGS) arguments"
	@cd $(AUTO_DIR) && uv run \
		ansible-playbook \
		$(AUTO_ARGS) \
		playbooks/$(AUTO_PLAYBOOK).yml

#
# Docker
#
docker-up: ## Up docker containers from compose.yaml
	@echo "[ Docker] Compose up with build"
	@docker compose up --build

docker-down: ## Down docker containers from compose.yaml
	@echo "[ Docker] Compose down"
	@docker compose down

docker-build:
	@echo "[ Docker] Build images with $(DOCKER_TAG) tag"
	@docker build --target runtime -t $(DOCKER_TAG) ./apps/api/

