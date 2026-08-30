#!/usr/bin/env bash
# Retrieve all metadata from the LOBAUTO org and push it to a new GitHub repo.
# Run this from the root of the project, on your own machine.
#
#   bash scripts/setup-and-push.sh
#
set -euo pipefail

ORG_ALIAS="${ORG_ALIAS:-lobauto}"
NEW_REPO="${NEW_REPO:-Lobauto-Project}"
GH_USER="${GH_USER:-Fabio-Fonseca1991}"

step() { printf '\n\033[1;34m==> %s\033[0m\n' "$1"; }

step "1/6  Checking for the Salesforce CLI"
if ! command -v sf >/dev/null 2>&1; then
  echo "Salesforce CLI not found. Install it with:"
  echo "    npm install --global @salesforce/cli"
  exit 1
fi
sf --version

step "2/6  Installing node dependencies (this arms the husky pre-commit hook)"
npm install

step "3/6  Authenticating to your org"
# Opens a browser. Skipped if the alias is already authenticated.
if sf org display --target-org "$ORG_ALIAS" >/dev/null 2>&1; then
  echo "Already authenticated as '$ORG_ALIAS'."
else
  sf org login web --alias "$ORG_ALIAS" --set-default
fi

step "4/6  Generating a COMPLETE manifest from the org"
# Your checked-in manifest/package.xml only covers 8 Apex/LWC types and would
# miss objects, fields, flows, permission sets, layouts, etc. This builds a
# package.xml describing everything the org actually contains.
sf project generate manifest \
  --from-org "$ORG_ALIAS" \
  --name package-full \
  --output-dir manifest

step "5/6  Retrieving metadata into force-app/"
sf project retrieve start --manifest manifest/package-full.xml --target-org "$ORG_ALIAS"

echo
echo "Retrieved files:"
find force-app -type f | wc -l

step "6/6  Committing"
git add -A
git commit -m "Add Salesforce metadata retrieved from $ORG_ALIAS org" || {
  echo "Nothing new to commit."
}

cat <<EOF

------------------------------------------------------------------
Done locally. To publish to a NEW repo, create it first at:

    https://github.com/new     (name it: $NEW_REPO)

Then point this project at it and push:

    git remote add lobauto-project https://github.com/$GH_USER/$NEW_REPO.git
    git push -u lobauto-project main

Or, if you have the GitHub CLI installed, one command does both:

    gh repo create $NEW_REPO --private --source=. --remote=lobauto-project --push
------------------------------------------------------------------
EOF
