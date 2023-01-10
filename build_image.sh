export DOCKER_BUILDKIT=1
 
HOST_USER=$(whoami)

CI_IMAGE_TAG=:ubuntu20.04-6

docker build --target=haf-builder --build-arg CI_REGISTRY_IMAGE=registry.gitlab.syncad.com/hive/haf/ \
  --build-arg CI_IMAGE_TAG=${CI_IMAGE_TAG} \
  --build-arg DEFAULT_USER=haf_admin --build-arg DEFAULT_USER_UID=$(id -u ${HOST_USER}) --build-arg DEFAULT_USER_GID=$(id -g ${HOST_USER}) \
  -t registry.gitlab.syncad.com/hive/haf/haf-builder${CI_IMAGE_TAG}  -f Dockerfile.builder .

docker build --target=desktop-haf-builder --build-arg CI_REGISTRY_IMAGE=registry.gitlab.syncad.com/hive/haf/ \
  --build-arg CI_IMAGE_TAG=${CI_IMAGE_TAG} \
  --build-arg DEFAULT_USER=haf_admin --build-arg DEFAULT_USER_UID=$(id -u ${HOST_USER}) --build-arg DEFAULT_USER_GID=$(id -g ${HOST_USER}) \
  -t registry.gitlab.syncad.com/hive/haf/desktop-haf-builder${CI_IMAGE_TAG}  -f Dockerfile.builder .
