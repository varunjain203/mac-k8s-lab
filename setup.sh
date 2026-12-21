#!/bin/bash

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

require_cmd() {
    if ! command -v "$1" >/dev/null 2>&1; then
        echo "Error: '$1' is required but not installed." >&2
        exit 1
    fi
}

require_cmd multipass
require_cmd ansible-playbook

SSH_PUB_KEY="${SSH_PUB_KEY:-$HOME/.ssh/id_rsa.pub}"
if [ ! -f "$SSH_PUB_KEY" ]; then
    echo "Error: SSH public key not found at $SSH_PUB_KEY." >&2
    echo "Generate one with: ssh-keygen -t rsa -N \"\" -f ~/.ssh/id_rsa" >&2
    exit 1
fi

echo ""
echo "Welcome to the MacBook Kubernetes Lab Setup"
echo "Masters are fixed to 1 in this lab"
MASTERS=1
echo ""

read -r -p "How many workers do you want to spin up? (default: 2): " WORKERS
WORKERS="${WORKERS:-2}"
if ! [[ "$WORKERS" =~ ^[1-9][0-9]*$ ]]; then
    echo "Error: Workers count must be a positive integer." >&2
    exit 1
fi

read -r -p "Enter Kubernetes version (default: 1.31, example: 1.32): " K8S_VERSION
K8S_VERSION="${K8S_VERSION:-1.31}"
K8S_VERSION="${K8S_VERSION#v}"
if ! [[ "$K8S_VERSION" =~ ^[0-9]+\.[0-9]+$ ]]; then
    echo "Error: Kubernetes version must be in major.minor format (e.g., 1.31)." >&2
    exit 1
fi

cat <<EOF > cluster_vars.yml
masters_count: $MASTERS
workers_count: $WORKERS
k8s_version: "$K8S_VERSION"
EOF

ansible-playbook site.yml -e "@cluster_vars.yml" -e "ssh_public_key_path=$SSH_PUB_KEY"
