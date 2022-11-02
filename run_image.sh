docker run --rm --init --pid=host -e UID=$(id -u) -e GID=$(id -g) --name hive-builder -itd -v /mnt/ssd/hive:/home/hived/workspace -p 2022:22  registry.gitlab.syncad.com/hive/hive/hive-builder:ubuntu20.04-5

