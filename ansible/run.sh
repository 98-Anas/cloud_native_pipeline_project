#!/bin/bash

cd "$(dirname "$0")"  # Ensure script runs from its own directory

INVENTORY="inventory.yml"

echo "[+] Waiting for control and worker nodes to accept SSH..."
ansible all -i $INVENTORY -m wait_for_connection -a "timeout=300" || {
  echo "[!] One or more nodes failed SSH check. Aborting playbook."
  exit 1
}

echo "[+] All nodes reachable. Running playbook..."
ansible-playbook -i $INVENTORY playbook.yml
