#!/usr/bin/env bash
# Bootstrap for the console-driven AWS Organizations exercise. This is
# provisioning, not the lesson — QUESTION.md's exercise (authoring and
# attaching the four SCPs) starts once this has run.
#
# Creates, in the caller's account:
#   1. An AWS Organization with ALL features enabled, if this account isn't
#      already part of one (idempotent — safe to re-run).
#   2. One organizational unit, "northwind-workloads", directly under the
#      organization root, with ZERO custom SCPs attached (only the default
#      FullAWSAccess policy every OU inherits) — the deliberately naive
#      starting state QUESTION.md asks you to fix.
#
# Deliberately does NOT create any member AWS accounts — see ../../TUTORIAL.md's
# "Accounts, the Management Account, and Member Accounts" warning for why.

set -euo pipefail

if aws organizations describe-organization >/dev/null 2>&1; then
  echo "Already part of an organization:"
  aws organizations describe-organization --query "Organization.{Id:Id,Arn:Arn,FeatureSet:FeatureSet}" --output table
else
  echo "Creating a new AWS Organization (ALL features) with this account as management account..."
  aws organizations create-organization --feature-set ALL
fi

ROOT_ID="$(aws organizations list-roots --query "Roots[0].Id" --output text)"
echo "Organization root: ${ROOT_ID}"

EXISTING_OU="$(aws organizations list-organizational-units-for-parent \
  --parent-id "${ROOT_ID}" \
  --query "OrganizationalUnits[?Name=='northwind-workloads'].Id" --output text)"

if [ -n "${EXISTING_OU}" ]; then
  OU_ID="${EXISTING_OU}"
  echo "northwind-workloads OU already exists: ${OU_ID}"
else
  OU_ID="$(aws organizations create-organizational-unit \
    --parent-id "${ROOT_ID}" \
    --name "northwind-workloads" \
    --query "OrganizationalUnit.Id" --output text)"
  echo "Created northwind-workloads OU: ${OU_ID}"
fi

echo "${OU_ID}" > /tmp/aws-org-demo-ou-id

echo
echo "Done. Baseline state:"
echo "  Organization root: ${ROOT_ID}"
echo "  northwind-workloads OU: ${OU_ID}  (zero custom SCPs attached — the naive starting state)"
echo
echo "Confirm the OU currently only has the default FullAWSAccess SCP:"
echo "  aws organizations list-policies-for-target --target-id ${OU_ID} --filter SERVICE_CONTROL_POLICY --output table"
