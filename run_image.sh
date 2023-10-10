docker run -dti --restart always --init --pid=host --name haf-builder \
	-v /storage1/data:/workspace \
	-v /storage1/docker_cache:/var/lib/docker \
	--privileged \
	-p 2023:22 \
	--cap-add=SYS_PTRACE \
	registry.gitlab.syncad.com/hive/haf/haf-builder:ubuntu22.04-3
