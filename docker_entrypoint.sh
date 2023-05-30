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

/usr/bin/sudo -n -E /usr/sbin/service docker start
/usr/bin/sudo -n -E /usr/sbin/sshd -D -e
