docker run --rm --init --pid=host --name haf-builder -it \
  -v /storage1:/workspace \
	-p 2023:22 \
	registry.gitlab.syncad.com/hive/haf/desktop-haf-builder:ubuntu22.04-2

