#!/bin/bash
#
# Push mzebrak-development image to Docker Hub
#
# Usage: ./push_dockerhub.sh
#

set -euo pipefail

IMAGE_NAME=mzebrak-development
IMAGE_TAG=haf-ci-base-ubuntu24.04-11-mz2
DOCKERHUB_USER=mzebrak

LOCAL_IMAGE=${IMAGE_NAME}:${IMAGE_TAG}
REMOTE_IMAGE=${DOCKERHUB_USER}/${IMAGE_NAME}:${IMAGE_TAG}

echo "Tagging ${LOCAL_IMAGE} -> ${REMOTE_IMAGE}"
docker tag ${LOCAL_IMAGE} ${REMOTE_IMAGE}

echo "Pushing ${REMOTE_IMAGE}"
docker push ${REMOTE_IMAGE}

echo "Done: https://hub.docker.com/r/${DOCKERHUB_USER}/${IMAGE_NAME}"
