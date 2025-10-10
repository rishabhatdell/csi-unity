NAME:=csi-unity

.PHONY: all
all: build

ifneq (on,$(GO111MODULE))
export GO111MODULE := on
endif

IMAGE_NAME=csi-unity
IMAGE_REGISTRY=dellemc
DEFAULT_IMAGE_TAG=$(shell date +%Y%m%d%H%M%S)
ifeq ($(IMAGETAG),)
export IMAGETAG="$(DEFAULT_IMAGE_TAG)"
endif

UNIT_TESTED_PACKAGES := \
	eos2git.cec.lab.emc.com/CSM/csi-unity \
	eos2git.cec.lab.emc.com/CSM/csi-unity/k8sutils \
	eos2git.cec.lab.emc.com/CSM/csi-unity/provider \
	eos2git.cec.lab.emc.com/CSM/csi-unity/service \
	eos2git.cec.lab.emc.com/CSM/csi-unity/service/csiutils \
	eos2git.cec.lab.emc.com/CSM/csi-unity/service/logging

build:
	git config core.hooksPath hooks
	rm -f core/core_generated.go
	cd core && go generate
	go build -mod=vendor .

unit-test:
	go clean -cache
	@for pkg in $(UNIT_TESTED_PACKAGES); do \
  		echo "****** go test -v -short -race -count=1 -cover -coverprofile cover.out $$pkg ******"; \
		go test -v -short -race -count=1 -cover -coverprofile cover.out $$pkg; \
	done

# Integration tests using Godog. Populate env.sh with the hardware parameters
integration-test:
	( cd test/integration-test; sh run.sh )

# BDD tests using Godog. Populate env.sh with the hardware parameters
bdd-test:
	( cd test/bdd-test; sh run.sh )

vendor:
	GOPRIVATE=eos2git.cec.lab.emc.com go mod vendor

docker-build: download-csm-common vendor
	$(eval include csm-common.mk)
	docker build --pull -t $(IMAGE_REGISTRY)/$(IMAGE_NAME):$(IMAGETAG) --build-arg GOIMAGE=$(DEFAULT_GOIMAGE) --build-arg BASEIMAGE=$(CSM_BASEIMAGE) --build-arg GOPROXY=$(GOPROXY) .

podman-build: download-csm-common vendor
	$(eval include csm-common.mk)
	podman build --pull -t $(IMAGE_REGISTRY)/$(IMAGE_NAME):$(IMAGETAG) --build-arg GOIMAGE=$(DEFAULT_GOIMAGE) --build-arg BASEIMAGE=$(CSM_BASEIMAGE) --build-arg GOPROXY=$(GOPROXY) . --format=docker

podman-build-no-cache: download-csm-common vendor
	$(eval include csm-common.mk)
	podman build --pull --no-cache -t $(IMAGE_REGISTRY)/$(IMAGE_NAME):$(IMAGETAG) --build-arg GOIMAGE=$(DEFAULT_GOIMAGE) --build-arg BASEIMAGE=$(CSM_BASEIMAGE) --build-arg GOPROXY=$(GOPROXY) . --format=docker

podman-push:
	podman push $(IMAGE_REGISTRY)/$(IMAGE_NAME):$(IMAGETAG)

.PHONY: clean
clean:
	rm -rf core/core_generated.go vendor csm-temp-repo csm-common.mk
	go clean

.PHONY: download-csm-common
download-csm-common:
	git clone --depth 1 git@eos2git.cec.lab.emc.com:CSM/csm.git csm-temp-repo
	cp csm-temp-repo/config/csm-common.mk .
	rm -rf csm-temp-repo

.PHONY: integ-test
integ-test: build
	go test -v ./test/...

check:
	sh scripts/check.sh
