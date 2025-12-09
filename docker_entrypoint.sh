#!/bin/bash

set -xeuo pipefail

DATADIR="/workspace/.vscode-server"
SYM_LINK=".vscode-server"

if [ ! -d "$DATADIR" ]; then
  mkdir -p ${DATADIR}
fi

if [ ! -L "$SYM_LINK" ]; then
  ln -s ${DATADIR} ${SYM_LINK}
fi

# In entrypoint, before starting services
export -p | sudo -n tee /etc/profile.d/docker-env.sh > /dev/null

/usr/bin/sudo -n -E /usr/sbin/service docker start
/usr/bin/sudo -n -E /usr/sbin/sshd -D -e
