docker run -dti --restart always --init --pid=host --name haf-builder \
	-v /storage1/data:/workspace \
	-v /storage1/docker_cache:/var/lib/docker \
	--privileged \
	-p 2023:22 \
	-p 6080:6080 \
	--cap-add=SYS_PTRACE \
	--cap-add=SYS_ADMIN \
	--shm-size 1073741824 \
	registry.gitlab.syncad.com/hive/haf/haf-builder:ubuntu22.04-11
