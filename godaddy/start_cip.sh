#!/bin/bash
# Run every hour by a cron job on the web host. Asks GitHub to start the "CIP icing" workflow,
# because GitHub's own schedule often starts it hours late.
# The GitHub token is read from the file "token" beside this script. Keep both OUTSIDE public_html.
# Prints nothing when it works, so cron only sends mail about a problem.

REPO="${CIP_REPO:-eddiehGit/cip-icing}"
API="${CIP_API:-https://api.github.com}"
cd "$(dirname "$0")" || exit 1

token=$(cat token 2>/dev/null | tr -d '[:space:]')
if [ -z "$token" ]; then
  echo "CIP icing: no GitHub token in $(pwd)/token"
  exit 1
fi

# The token goes in on standard input, so it doesn't show in the host's process list.
answer=$(printf 'header = "Authorization: Bearer %s"\n' "$token" |
  curl -sS -K - --max-time 30 --retry 3 --retry-delay 10 -w '\n%{http_code}' \
    -X POST -H "Accept: application/vnd.github+json" -H "X-GitHub-Api-Version: 2022-11-28" \
    -d '{"ref":"main"}' "$API/repos/$REPO/actions/workflows/cip.yml/dispatches" 2>&1)
code=${answer##*$'\n'}

case "$code" in
  2??) exit 0 ;;
  401) echo "CIP icing: GitHub refused the token (401). It is wrong or has expired: make a new one." ;;
  403|404) echo "CIP icing: the token may not start this workflow ($code). It needs Actions: Read and write on $REPO." ;;
  *) echo "CIP icing: GitHub did not start the job. $answer" ;;
esac
exit 1
