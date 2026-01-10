#! /bin/bash
#
# Build mzebrak development Docker image
#
# Usage: ./build_image.sh [OPTIONS]
#
# Options:
#   --dotfiles  Build with dotfiles (target: mzebrak-dotfiles)
#   --help      Show this help message
#

set -e

# Show help by parsing comments from this script
if [[ "$1" == "--help" || "$1" == "-h" ]]; then
  sed -n '/^# Usage/,/^$/p' "$0" | sed 's/^# \?//'
  exit 0
fi

export DOCKER_BUILDKIT=1

HOST_USER=$(whoami)
DOCKER_GROUP=$(getent group docker | cut -d: -f3)
CI_IMAGE_TAG=:ubuntu24.04-11
TARGET=mzebrak-base

# Parse arguments
for arg in "$@"; do
  case $arg in
    --dotfiles)
      TARGET=mzebrak-dotfiles
      ;;
    *)
      echo "Unknown option: $arg" >&2
      echo "Use --help for usage information" >&2
      exit 1
      ;;
  esac
done

# Get latest dotfiles commit SHA
if [[ "$TARGET" == "mzebrak-dotfiles" ]]; then
  DOTFILES_SHA=$(curl -s https://api.github.com/repos/mzebrak/dotfiles/commits/master | jq -r '.sha')
  echo "Dotfiles SHA: $DOTFILES_SHA"
fi

docker build --target=${TARGET} --build-arg CI_REGISTRY_IMAGE=registry.gitlab.syncad.com/hive/haf/ \
  --build-arg CI_IMAGE_TAG=${CI_IMAGE_TAG} \
  --build-arg DEFAULT_USER=dmzebrak \
  --build-arg DEFAULT_USER_UID=$(id -u ${HOST_USER}) \
  --build-arg DEFAULT_USER_GID=$(id -g ${HOST_USER}) \
  --build-arg DOCKER_GROUP=${DOCKER_GROUP} \
  --build-arg DOTFILES_SHA=${DOTFILES_SHA} \
  --progress plain \
  -t mzebrak-development${CI_IMAGE_TAG} -f Dockerfile.builder .
