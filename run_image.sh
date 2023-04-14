docker run -dti --restart always --init --pid=host --name haf-builder \
 	-v /storage1/data:/workspace \
 	-v /var/run/docker.sock:/var/run/docker.sock:ro \
 	-v $(pwd)/authorized_keys:/home/haf_admin/.ssh/authorized_keys \
 	-v $(pwd)/authorized_keys:/home/hived/.ssh/authorized_keys \
 	-p 2023:22 \
	--cap-add=SYS_PTRACE \
	registry.gitlab.syncad.com/hive/haf/haf-builder:ubuntu22.04-3
