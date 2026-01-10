#!/bin/bash
set -euo pipefail

IMAGE_NAME=mzebrak/mzebrak-development
IMAGE_TAG=haf-ci-base-ubuntu24.04-11-mz1

docker run -dti --restart always --init --pid=host --name mzebrak-development \
	-v ~/1workspace:/workspace \
	-v ~/.clive:/home/dmzebrak/.clive \
	--privileged \
	-p 2023:22 \
	-p 8000:8000 \
	--cap-add=SYS_PTRACE \
	--cap-add=SYS_ADMIN \
	--shm-size 1073741824 \
	${IMAGE_NAME}:${IMAGE_TAG}
