docker run --rm --init --pid=host --name haf-builder -it \
	-v /home/ubuntu/projekty/:/workspace \
	-p 2023:22 \
	registry.gitlab.syncad.com/hive/haf/desktop-haf-builder:ubuntu20.04-7

