export DOCKER_BUILDKIT=1
 
docker build --target=hive-builder -t registry.gitlab.syncad.com/hive/hive/hive-builder:ubuntu20.04-5  -f Dockerfile.builder .

docker build --target=hive-builder --build-arg CI_REGISTRY_IMAGE=registry.gitlab.syncad.com/hive/haf/ --build-arg CI_IMAGE_TAG=:ubuntu20.04-6 --build-arg DEFAULT_USER=haf_admin -t registry.gitlab.syncad.com/hive/haf/haf-builder:ubuntu20.04-6  -f Dockerfile.builder .
