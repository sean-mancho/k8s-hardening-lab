#!/usr/bin/env bash
set -euo pipefail
# Stop the lab: what lab.sh stop runs, at the end of every session.
# Usage: lab-stop.sh (no arguments)
# Stops the instances and waits until they've stopped. Stopping isn't deleting: the EBS volumes
# still bill (about $4/month), and lab.sh delete removes everything

# shellcheck source=lib.sh
source "$(dirname "$0")/lib.sh"
require tofu aws

# Nothing to stop on a fresh clone or after tofu destroy, unless AWS disagrees (a lost state file)
exit_if_no_lab

# A first build that failed partway tracks instances but has no outputs to read them from. They
# bill all the same, so find them by tag instead of stopping at tofu's error. The tag matches any
# lab in this account and region, so the IDs are shown first, and confirmed when run at a terminal
if tf output -raw instance_ids >/dev/null 2>&1; then
  load_lab
else
  export AWS_REGION=$LAB_REGION
  FOUND=$(tagged_ids pending,running)
  read -r -a IDS <<< "$FOUND"
  [ "${#IDS[@]}" -gt 0 ] || { echo "No running instances."; exit 0; }
  echo "Can't read the lab's outputs (interrupted build?). Running instances tagged Project=cks-lab in $LAB_REGION: $FOUND" >&2
  if [ -t 0 ]; then
    read -r -p "Stop all of them? [y/N] " ANSWER || ANSWER=
    [[ "$ANSWER" == [yY]* ]] || { echo "Nothing stopped."; exit 0; }
  fi
fi
close_ssh_masters
aws ec2 stop-instances --instance-ids "${IDS[@]}" >/dev/null
aws ec2 wait instance-stopped --instance-ids "${IDS[@]}"
echo "Lab stopped. You now pay for EBS storage only."
