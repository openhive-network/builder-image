# Builder-Image

## Project Overview

Docker container repository providing a standardized development environment for HAF (Hive Application Framework) developers. Creates containers with pre-installed libraries, tools, and Docker-in-Docker capability for building and testing Hive/HAF projects.

**Registry:** `registry.gitlab.syncad.com/hive/haf/`

## Tech Stack

- **Base Image:** Ubuntu 24.04 LTS (`ci-base-image:ubuntu24.04-1`)
- **Container Runtime:** Docker CE with docker-compose plugin
- **Remote Access:** OpenSSH with key-based authentication
- **Build System:** Docker BuildKit with multi-stage builds

**Development Tools:**
- Docker CE CLI + docker-compose plugin
- gdb, jq, rsync, bash-completion
- X11 forwarding support

**Desktop Image Additions (desktop-haf-builder):**
- Google Chrome
- VSCode
- PyCharm Community 2024.3.5
- klogg (log viewer)

## Directory Structure

```
builder-image/
├── Dockerfile.builder      # Multi-stage Dockerfile (haf-builder, desktop-haf-builder)
├── build_image.sh          # Build script for Docker images
├── run_image.sh            # Container launch script
├── docker_entrypoint.sh    # Container startup (Docker + SSH services)
├── sshd_config             # SSH daemon configuration
├── authorized_keys         # SSH public keys for access
├── .gitconfig              # Git configuration template
├── .bash_aliases           # Bash aliases template
└── README.md               # User documentation
```

## Development Commands

### Build Images
```bash
./build_image.sh
```
Builds two images:
- `haf-builder:ubuntu24.04-1` - Base development image
- `desktop-haf-builder:ubuntu24.04-1` - With GUI tools

### Run Container
```bash
./run_image.sh
```
Starts container with:
- Name: `haf-builder`
- SSH port: 2023
- Volume: `/storage1/data:/workspace`
- Docker cache: `/storage1/docker_cache:/var/lib/docker`
- Privileged mode for DinD

### Access Container
```bash
CONTAINER_IP=$(docker inspect -f '{{range.NetworkSettings.Networks}}{{.IPAddress}}{{end}}' haf-builder)
ssh haf_admin@${CONTAINER_IP}
```

## Key Files

| File | Purpose |
|------|---------|
| `Dockerfile.builder` | Multi-stage build: `haf-builder` (base) and `desktop-haf-builder` (with GUI) |
| `build_image.sh` | Builds images with host user UID/GID matching |
| `run_image.sh` | Launches container with proper volumes/capabilities |
| `docker_entrypoint.sh` | Sets up VSCode server persistence, starts Docker and SSH |
| `authorized_keys` | SSH public keys for `haf_admin` and `hived` users |

## Coding Conventions

- **Bash scripts:** Use `set -e` for error handling, `set -xeuo pipefail` in entrypoints
- **Docker:** BuildKit enabled, mount caching for apt operations
- **Users:** Non-root `haf_admin` (UID 1000) as default user
- **SSH:** Key-based auth only, password disabled
- **Persistence:** VSCode server data stored in `/workspace/.vscode-server`

## CI/CD Notes

**No GitLab CI pipeline** - Images are built and pushed manually.

### Build Args
```bash
--build-arg DEFAULT_USER=haf_admin
--build-arg DEFAULT_USER_UID=$(id -u)
--build-arg DEFAULT_USER_GID=$(id -g)
--build-arg DOCKER_GROUP=$(getent group docker | cut -d: -f3)
--build-arg CI_IMAGE_TAG=:ubuntu24.04-1
```

### Container Capabilities
- `--privileged` - Required for Docker-in-Docker
- `--cap-add=SYS_PTRACE` - For debugging
- `--cap-add=SYS_ADMIN` - For DinD
- `--shm-size 1073741824` - 1GB shared memory

## Customization Before Building

1. Copy your SSH public key to `authorized_keys`
2. Edit `.gitconfig` with your name/email
3. Add aliases to `.bash_aliases`
4. Modify `run_image.sh` for your volume mappings and ports
