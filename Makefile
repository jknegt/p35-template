PROJECT_NAME ?= $(shell basename $(CURDIR))
HARBOR_REGISTRY ?= harbor.lab.johndeedigital.ca
IMAGE_TAG ?= 1.0.0

GITHUB_PAT      ?=
GITHUB_USERNAME ?=

.DEFAULT_GOAL := help
.PHONY: help build push deploy test clean

help:
	@echo ""
	@echo "  P35 Project Template"
	@echo ""
	@echo "  make build    Build the Docker image locally"
	@echo "  make push     Push image to Harbor registry"
	@echo "  make deploy   Push k8s manifests to ops-fleet (triggers Flux reconcile)"
	@echo "  make test     Run tests locally"
	@echo "  make clean    Remove local build artifacts"
	@echo ""
	@echo "  Required env vars:"
	@echo "    HARBOR_REGISTRY   Harbor hostname (default: harbor.lab.johndeedigital.ca)"
	@echo "    IMAGE_TAG         Image version tag (default: 1.0.0)"
	@echo "    GITHUB_PAT        GitHub PAT (repo + workflow scopes)"
	@echo "    GITHUB_USERNAME   GitHub username"
	@echo ""

build:
	docker build -t $(HARBOR_REGISTRY)/library/$(PROJECT_NAME)-api:$(IMAGE_TAG) .

push: build
	docker push $(HARBOR_REGISTRY)/library/$(PROJECT_NAME)-api:$(IMAGE_TAG)

deploy:
	@if [ -z "$(GITHUB_PAT)" ]; then echo "ERROR: GITHUB_PAT is not set"; exit 1; fi
	@if [ -z "$(GITHUB_USERNAME)" ]; then echo "ERROR: GITHUB_USERNAME is not set"; exit 1; fi
	@echo "Pushing k8s manifests to ops-fleet..."
	@TMPDIR=$$(mktemp -d) && \
	  git clone https://$(GITHUB_USERNAME):$(GITHUB_PAT)@github.com/$(GITHUB_USERNAME)/ops-fleet.git $$TMPDIR && \
	  rsync -av k8s/ $$TMPDIR/apps/$(PROJECT_NAME)/ && \
	  cd $$TMPDIR && git config user.name "deploy-bot" && git config user.email "bot@johndeedigital.ca" && \
	  git add -A && \
	  git diff --cached --quiet || git commit -m "deploy: $(PROJECT_NAME) $(IMAGE_TAG)" && \
	  git push origin main && \
	  rm -rf $$TMPDIR
	@echo "Deployed. Flux will reconcile within 1 minute."

test:
	pip install -r requirements.txt pytest
	pytest tests/ -v

clean:
	docker rmi $(HARBOR_REGISTRY)/library/$(PROJECT_NAME)-api:$(IMAGE_TAG) 2>/dev/null || true
