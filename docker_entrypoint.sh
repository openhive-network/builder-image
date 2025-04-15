#!/bin/bash

set -xeuo pipefail

/usr/bin/sudo -n -E /usr/sbin/service docker start
/usr/bin/sudo -n -E /usr/sbin/sshd -D -e
