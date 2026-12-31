#!make
#
# .env is the single source of truth for the image reference, host publishing,
# and instance identity; the Makefile defines no fallbacks for those values.
# ENV_FILE selects an instance environment created by scripts/new.sh,
# for example: make up ENV_FILE=.env.two
include .env
ifneq ($(ENV_FILE),)
include $(ENV_FILE)
endif

.PHONY: book book-write build check check-env compose-build down down-mlx exec filesystem format help image-smoke image-smoke-root instance lint logs mlx-model mlx-model-check mlx-model-download mlx-model-self-test mlx-setup mlx-status prepare ps push restart rm run runtime-smoke rust start stop up up-cpu up-isolated up-mlx up-root
.DEFAULT_GOAL := help

## Build the documentation.
book:
	@$(MDBOOK) build docs

## Serve the documentation for local editing.
book-write:
	@$(MDBOOK) serve docs

## Build the Indigo image and its root-user variant.
build:
	@docker build $(BUILD_ARGS) \
		--tag "${REGISTRY}/${REGISTRY_PROJECT}/${IMAGE}:${VERSION}" \
		--tag "${REGISTRY}/${REGISTRY_PROJECT}/${IMAGE}:latest" \
		.
	@docker build $(BUILD_ARGS) \
		--target root \
		--tag "$(ROOT_IMAGE_REF)" \
		--tag "${REGISTRY}/${REGISTRY_PROJECT}/${IMAGE}:latest-root" \
		.

## Run formatting, lint, environment, and test checks.
check:
	@shfmt --diff $(SHELL_FILES)
	@shellcheck $(SHELL_FILES)
	@./scripts/check.sh $(ENV_FILE)
	@set -e; for test in $(TEST_FILES); do bash "$$test"; done
	@$(MAKE) mlx-model-self-test

## Validate the selected environment file.
check-env:
	@./scripts/check.sh $(ENV_FILE)

## Build the Compose services.
compose-build:
	@$(COMPOSE) $(COMPOSE_ARGS) build

## Stop and remove the Compose stack.
down:
	@$(COMPOSE) $(COMPOSE_ARGS) down

## Stop the MLX host service and remove its Compose stack.
down-mlx:
	@$(COMPOSE) $(COMPOSE_ARGS) -f ./compose/mlx.yaml down
	@./scripts/mlx-host.sh stop

## Run CMD in the Indigo Compose service.
exec:
	@$(COMPOSE) $(COMPOSE_ARGS) exec indigo $(CMD)

## Start the full stack with the Filesystem MCP service.
filesystem:
	@echo "Filesystem MCP is part of the full Indigo stack; starting Indigo."
	@$(COMPOSE) $(COMPOSE_ARGS) up --detach --build indigo

## Format shell scripts and normalize configured files.
format:
	@dos2unix --quiet $(FORMAT_FILES)
	@shfmt --write $(SHELL_FILES)

## Show available tasks.
help:
	@"$(AWK)" '/^## / { description = substr($$0, 4); next } /^[a-z][a-z0-9-]*:/ && description != "" { split($$0, parts, ":"); printf "  %-20s %s\n", parts[1], description; description = "" }' "$(firstword $(MAKEFILE_LIST))"

## Run smoke checks against the published image.
image-smoke:
	@docker run --rm --entrypoint /bin/bash "$(IMAGE_REF)" \
		-c 'test -x /healthcheck && test -x /home/linuxbrew/.linuxbrew/bin/llama-swap && command -v llama-server && command -v codegraph && command -v gortex && codegraph version && gortex version && test -r /etc/indigo/defaults/llama-swap.yaml && test -r /usr/share/doc/indigo/THIRD_PARTY_NOTICES.md'

## Run smoke checks against the root-user image.
image-smoke-root:
	@$(MAKE) --no-print-directory image-smoke IMAGE_REF="$(ROOT_IMAGE_REF)"
	@docker run --rm --entrypoint /bin/bash "$(ROOT_IMAGE_REF)" \
		-c 'test "$$(id -u)" -eq 0 && test "$$HOME" = "$(INDIGO_HOME)"'

## Create a new Indigo instance environment.
instance:
	@./scripts/new.sh $(NAME) $(OFFSET) $(FORCE)

## Lint images, YAML, and Compose configurations.
lint:
	@hadolint $(DOCKER_FILES)
	@$(YAMLLINT) $(YAML_FILES)
	@$(COMPOSE) $(COMPOSE_ARGS) config --quiet
	@$(COMPOSE) $(COMPOSE_ARGS) -f ./compose/cpu.yaml config --quiet
	@$(COMPOSE) $(COMPOSE_ARGS) -f ./compose/isolated.yaml config --quiet
	@$(COMPOSE) $(COMPOSE_ARGS) -f ./compose/cpu.yaml -f ./compose/isolated.yaml config --quiet
	@$(COMPOSE) $(COMPOSE_ARGS) -f ./compose/minimal.yaml config --quiet
	@$(COMPOSE) $(COMPOSE_ARGS) -f ./compose/cpu.yaml -f ./compose/isolated.yaml -f ./compose/minimal.yaml config --quiet
	@$(COMPOSE) $(COMPOSE_ARGS) -f ./compose/mlx.yaml config --quiet
	@$(COMPOSE) $(COMPOSE_ARGS) -f ./compose/root.yaml config --quiet

## Follow the Compose service logs.
logs:
	@$(COMPOSE) $(COMPOSE_ARGS) logs --follow

## Download and validate the configured MLX model.
mlx-model: mlx-model-download
	@python3 ./scripts/mlx-model-check.py "$(MLX_MODEL_DIR)"

## Validate an existing MLX model.
mlx-model-check:
	@python3 ./scripts/mlx-model-check.py "$(MLX_MODEL)"

## Download the configured MLX model.
mlx-model-download:
	@if [ ! -x "$(MLX_STATE_DIR)/venv/bin/hf" ] || [ ! -x "$(MLX_STATE_DIR)/venv/bin/mlx_lm.server" ]; then $(MAKE) mlx-setup; fi
	@"$(MLX_STATE_DIR)/venv/bin/hf" download "$(MLX_MODEL_REPO)" --local-dir "$(MLX_MODEL_DIR)"

## Run the MLX model validation unit tests.
mlx-model-self-test:
	@python3 -m unittest discover -s tests -p 'test_mlx_model.py'

## Set up the MLX host environment.
mlx-setup:
	@./scripts/mlx-host.sh setup

## Show the MLX host service status.
mlx-status:
	@./scripts/mlx-host.sh status

## [DEFAULT] Format, lint, and check the repository.
prepare: format lint check

## List the Compose services.
ps:
	@$(COMPOSE) $(COMPOSE_ARGS) ps

## Push versioned and latest image tags.
push:
	@docker push "${REGISTRY}/${REGISTRY_PROJECT}/${IMAGE}:${VERSION}"
	@docker push "${REGISTRY}/${REGISTRY_PROJECT}/${IMAGE}:latest"
	@docker push "$(ROOT_IMAGE_REF)"
	@docker push "${REGISTRY}/${REGISTRY_PROJECT}/${IMAGE}:latest-root"

## Restart the Compose services.
restart:
	@$(COMPOSE) $(COMPOSE_ARGS) restart

## Stop and remove the standalone container.
rm: stop
	@docker rm "$(CONTAINER)"

# Run the published image without Compose or this repository, publishing the
# ports and mounting the volumes declared in .env. Established optional Indigo
# services are enabled; CodeGraph and Gortex remain opt-in through .env.
# --interactive and --tty are
# required: the image's default command is an interactive zsh, which exits at
# once without a TTY and turns the container into a restart loop.
## Run the published image with host publishing and volumes.
run:
	@docker run \
		--detach \
		--interactive \
		--tty \
		--name "$(CONTAINER)" \
		--hostname "$(CONTAINER)" \
		$(GPU_ARGS) \
		--restart unless-stopped \
		--shm-size "$(INDIGO_SHM_SIZE)" \
		--env INDIGO_ENABLE_FILESYSTEM=1 \
		--env INDIGO_ENABLE_RUST_ANALYZER=1 \
		--env INDIGO_ENABLE_CODEGRAPH="$(or $(INDIGO_ENABLE_CODEGRAPH),0)" \
		--env INDIGO_ENABLE_GORTEX="$(or $(INDIGO_ENABLE_GORTEX),0)" \
		--env INDIGO_ENABLE_PINOKIO=1 \
		--env PINOKIO_DOMAIN="$(PINOKIO_DOMAIN)" \
		--publish "$(INDIGO_PUBLISH_HOST):$(INFERENCE_PUBLISHED_PORT):10732" \
		--publish "$(INDIGO_PUBLISH_HOST):$(CODE_SERVER_PUBLISHED_PORT):1337" \
		--publish "$(INDIGO_PUBLISH_HOST):$(VERDACCIO_PUBLISHED_PORT):4873" \
		--publish "$(INDIGO_PUBLISH_HOST):$(JUPYTER_PUBLISHED_PORT):13337" \
		--publish "$(INDIGO_PUBLISH_HOST):$(MARIMO_PUBLISHED_PORT):13338" \
		--publish "$(INDIGO_PUBLISH_HOST):$(PINOKIO_PUBLISHED_PORT):42000" \
		--publish "$(INDIGO_PUBLISH_HOST):$(PINOKIO_PROXY_PUBLISHED_PORT):8080" \
		--publish "$(INDIGO_PUBLISH_HOST):$(MCP_FILESYSTEM_PUBLISHED_PORT):11002" \
		--publish "$(INDIGO_PUBLISH_HOST):$(MCP_RUST_ANALYZER_PUBLISHED_PORT):11003" \
		--publish "$(INDIGO_PUBLISH_HOST):$(MCP_CODEGRAPH_PUBLISHED_PORT):11004" \
		--publish "$(INDIGO_PUBLISH_HOST):$(MCP_GORTEX_PUBLISHED_PORT):11005" \
		--volume "$(CONTAINER)-workspace:$(INDIGO_HOME)/dev" \
		--volume "$(CONTAINER)-models:$(INDIGO_HOME)/.models" \
		--volume "$(CONTAINER)-llama-swap-config:$(INDIGO_HOME)/.config/llama-swap" \
		--volume "$(CONTAINER)-pinokio:$(INDIGO_HOME)/.pinokio" \
		--volume "$(CONTAINER)-gortex:$(INDIGO_HOME)/.gortex" \
		--volume "$(CONTAINER)-opencode-config:$(INDIGO_HOME)/.config/opencode" \
		--volume "$(CONTAINER)-opencode-data:$(INDIGO_HOME)/.local/share/opencode" \
		--volume "$(CONTAINER)-codex:$(INDIGO_HOME)/.codex" \
		--volume "$(CONTAINER)-cargo-cache:$(INDIGO_HOME)/.cargo" \
		"$(IMAGE_REF)"

## Run runtime smoke tests against the published image.
runtime-smoke:
	@./scripts/runtime-smoke.sh "$(IMAGE_REF)"

## Start the full stack with the Rust Analyzer MCP service.
rust:
	@echo "Rust Analyzer MCP is part of the full Indigo stack; starting Indigo."
	@$(COMPOSE) $(COMPOSE_ARGS) up --detach --build indigo

# Start the published image with nothing configured: no published ports, no
# volumes, no .env edits. Inference and the notebook services use the image
# defaults and are reachable inside the container only. Optional Indigo
# services stay off. Use run for host publishing.
## Start the published image without host publishing or volumes.
start:
	@docker run \
		--detach \
		--interactive \
		--tty \
		--name "$(CONTAINER)" \
		--hostname "$(CONTAINER)" \
		$(GPU_ARGS) \
		--restart unless-stopped \
		--shm-size "$(INDIGO_SHM_SIZE)" \
		"$(IMAGE_REF)"

## Stop the standalone container.
stop:
	@docker stop "$(CONTAINER)"

## Start the Compose stack.
up:
	@$(COMPOSE) $(COMPOSE_ARGS) up --detach

## Start the Compose stack with CPU overrides.
up-cpu:
	@$(COMPOSE) $(COMPOSE_ARGS) -f ./compose/cpu.yaml up --detach

## Start the Compose stack with isolated-network overrides.
up-isolated:
	@$(COMPOSE) $(COMPOSE_ARGS) -f ./compose/isolated.yaml up --detach

## Build and start the MLX Compose stack and host service.
up-mlx:
	@$(COMPOSE) $(COMPOSE_ARGS) -f ./compose/mlx.yaml build
	@./scripts/mlx-host.sh start
	@$(COMPOSE) $(COMPOSE_ARGS) -f ./compose/mlx.yaml up --no-build --detach

## Start the Compose stack with the root-user image.
up-root:
	@$(COMPOSE) $(COMPOSE_ARGS) -f ./compose/root.yaml up --detach

ENV_FILE ?=
AWK ?= awk
COMPOSE ?= docker compose
YAMLLINT ?= yamllint
MDBOOK ?= mdbook
COMPOSE_ARGS ?= -f ./compose.yaml $(if $(ENV_FILE),--env-file $(ENV_FILE),)
DOCKER_FILES := ./Dockerfile $(wildcard ./containers/*/Dockerfile)
SHELL_FILES := $(wildcard ./scripts/*.sh) $(wildcard ./rootfs/etc/cont-init.d/*) $(wildcard ./rootfs/etc/services.d/*/*) $(wildcard ./rootfs/opt/*/bin/*) $(wildcard ./tests/*.sh)
TEST_FILES := $(wildcard ./tests/*.sh)
YAML_FILES := $(wildcard ./config/*/*.yaml) $(wildcard ./.github/workflows/*.yml ./.github/workflows/*.yaml) $(wildcard ./.gitlab-ci.yml) $(wildcard ./compose*.yaml ./compose/*.yaml)
FORMAT_FILES := ./.shellcheckrc $(SHELL_FILES) $(YAML_FILES)
CONTAINER ?= $(INDIGO_HOSTNAME)
IMAGE_REF ?= ${REGISTRY}/${REGISTRY_PROJECT}/${IMAGE}:${VERSION}
ROOT_IMAGE_REF ?= ${REGISTRY}/${REGISTRY_PROJECT}/${IMAGE}:${VERSION}-root
INDIGO_HOME ?= /home/nonroot
GPU ?= 1
GPU_ARGS = $(if $(filter 0,$(GPU)),,--gpus all)
INDIGO_LLAMA_BACKEND ?= cuda
INDIGO_LLAMA_BUILD_JOBS ?= 2
BUILD_ARGS = --build-arg NOTEBOOK_VERSION="${NOTEBOOK_VERSION}" \
	--build-arg NOTEBOOK_DIGEST="${NOTEBOOK_DIGEST}" \
	--build-arg INDIGO_LLAMA_BACKEND="$(INDIGO_LLAMA_BACKEND)" \
	--build-arg INDIGO_LLAMA_BUILD_JOBS="$(INDIGO_LLAMA_BUILD_JOBS)"
MLX_MODEL_REPO ?= mlx-community/gpt-oss-20b-MXFP4-Q8
MLX_MODEL_DIR ?= $(CURDIR)/.indigo/models/$(notdir $(MLX_MODEL_REPO))
MLX_MODEL ?= $(MLX_MODEL_DIR)
MLX_STATE_DIR = $(or $(INDIGO_MLX_STATE_DIR),$(CURDIR)/.indigo/mlx)
export MLX_MODEL
export INDIGO_MLX_PORT
export INDIGO_MLX_INSTANCE = $(or $(COMPOSE_PROJECT_NAME),indigo)
