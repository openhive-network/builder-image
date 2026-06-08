#! /bin/bash

set -e

export DOCKER_BUILDKIT=1

HOST_USER=$(whoami)

DOCKER_GROUP=$(getent group docker | cut -d: -f3)


CI_IMAGE_TAG=:pypa_2_28-pg18-3

export DOCKER_BUILDKIT=1

docker build --target=haf-builder --build-arg CI_REGISTRY_IMAGE=registry.gitlab.syncad.com/hive/common-ci-configuration/ \
  --build-arg CI_IMAGE_TAG=${CI_IMAGE_TAG} \
  --build-arg DEFAULT_USER=haf_admin \
  --build-arg DEFAULT_USER_UID=$(id -u ${HOST_USER}) \
  --build-arg DEFAULT_USER_GID=$(id -g ${HOST_USER}) \
  --build-arg DOCKER_GROUP=${DOCKER_GROUP} \
  --progress plain \
  -t registry.gitlab.syncad.com/hive/haf/haf-builder${CI_IMAGE_TAG} -f Dockerfile.builder .

docker build --target=desktop-haf-builder --build-arg CI_REGISTRY_IMAGE=registry.gitlab.syncad.com/hive/common-ci-configuration/ \
  --build-arg CI_IMAGE_TAG=${CI_IMAGE_TAG} \
  --build-arg DEFAULT_USER=haf_admin \
  --build-arg DEFAULT_USER_UID=$(id -u ${HOST_USER}) \
  --build-arg DEFAULT_USER_GID=$(id -g ${HOST_USER}) \
  --build-arg DOCKER_GROUP=${DOCKER_GROUP} \
  --progress plain \
  -t registry.gitlab.syncad.com/hive/haf/desktop-haf-builder${CI_IMAGE_TAG}  -f Dockerfile.builder .
