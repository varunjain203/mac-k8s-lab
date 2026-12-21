#!/bin/bash

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

INVENTORY="inventory.ini"

if ! command -v multipass >/dev/null 2>&1; then
    echo "Error: 'multipass' is required but not installed." >&2
    exit 1
fi

if [ ! -f "$INVENTORY" ]; then
    echo "Error: $INVENTORY not found. Did you already delete the cluster?" >&2
    exit 1
fi

echo "--> Detecting nodes from $INVENTORY..."

NODES=()
while IFS= read -r node; do
    [ -n "$node" ] && NODES+=("$node")
done < <(grep -E "^k8s-" "$INVENTORY" | awk '{print $1}' | sort -u || true)

if [ "${#NODES[@]}" -eq 0 ]; then
    echo "No nodes found to destroy."
    exit 0
fi

echo "The following nodes will be deleted and purged:"
printf '  %s\n' "${NODES[@]}"
read -r -p "Are you sure? (y/N): " CONFIRM

if [[ "$CONFIRM" =~ ^[Yy]$ ]]; then
    echo "--> Destroying nodes..."
    for node in "${NODES[@]}"; do
        if multipass info "$node" >/dev/null 2>&1; then
            multipass delete "$node"
        else
            echo "    Skipping '$node' (already deleted)."
        fi
    done

    echo "--> Purging deleted VMs to reclaim disk space..."
    multipass purge

    echo "--> Removing local configuration files..."
    rm -f inventory.ini cluster_vars.yml

    echo "Done! Your Mac is clean."
else
    echo "Cleanup aborted."
fi
