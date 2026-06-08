rm -rf /storage1/data/.vscode-server/.vscode-server
 
docker run -ti --init --pid=host --name haf-builder \
	-v /storage1/docker_cache:/var/lib/docker \
        -v /etc/docker/daemon.json:/etc/docker/daemon.json:ro \
        -v /storage1/:/storage1/ \
        -v /storage1/:/workspace/ \
        -v /run/hive/:/storage1/mainnet-full/state/shared \
        -v /storage1/data/.claude/:/home/haf_admin/.claude/ \
        -v /storage1/data/.claude.json:/home/haf_admin/.claude.json \
        -v /storage1/data/.vscode/:/home/haf_admin/.vscode/ \
        -v /storage1/data/.vscode-server/:/home/haf_admin/.vscode-server/ \
        -v $HOME/.ssh/bwrona_gitlab_id_rsa:/home/haf_admin/.ssh/id_rsa \
	-e GITLAB_TOKEN="${GITLAB_TOKEN:-}" \
	-e CLAUDE_CODE_OAUTH_TOKEN="${CLAUDE_CODE_OAUTH_TOKEN:-}" \
	--privileged \
	-p 2023:22 \
	--cap-add=SYS_PTRACE \
	--cap-add=SYS_ADMIN \
	--shm-size 1073741824 \
        --hostname vogel-haf-builder \
        --add-host=steem-17.syncad.com:192.168.3.117 \
        --add-host=registry.gitlab.syncad.com:192.168.6.104 \
        registry.gitlab.syncad.com/hive/haf/desktop-haf-builder:ubuntu24.04-6 "$@"

