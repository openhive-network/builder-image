export DOCKER_BUILDKIT=1
 
HOST_USER=$(whoami)

docker build --target=hive-builder --build-arg CI_REGISTRY_IMAGE=registry.gitlab.syncad.com/hive/haf/ \
  --build-arg CI_IMAGE_TAG=:ubuntu20.04-6 \
  --build-arg DEFAULT_USER=haf_admin --build-arg DEFAULT_USER_UID=$(id -u ${HOST_USER}) --build-arg DEFAULT_USER_GID=$(id -g ${HOST_USER}) \
  -t registry.gitlab.syncad.com/hive/haf/haf-builder:ubuntu20.04-6  -f Dockerfile.builder .
