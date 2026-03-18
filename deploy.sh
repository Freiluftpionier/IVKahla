#!/usr/bin/env bash
set -euo pipefail

if [ -f .env ]; then
  while IFS= read -r line || [ -n "$line" ]; do
    case "$line" in
      "" | \#*)
        continue
        ;;
    esac

    line="${line#"${line%%[![:space:]]*}"}"

    case "$line" in
      DEPLOY_*=*)
        key="${line%%=*}"
        value="${line#*=}"
        value="${value%$'\r'}"

        case "$value" in
          \"*\")
            value="${value#\"}"
            value="${value%\"}"
            ;;
          \'*\')
            value="${value#\'}"
            value="${value%\'}"
            ;;
        esac

        export "$key=$value"
        ;;
    esac
  done < .env
fi

if ! command -v lftp >/dev/null 2>&1; then
  echo "lftp is required for SFTP deployment."
  exit 1
fi

: "${DEPLOY_HOST:?Missing DEPLOY_HOST in environment or .env}"
: "${DEPLOY_USER:?Missing DEPLOY_USER in environment or .env}"
: "${DEPLOY_PASS:?Missing DEPLOY_PASS in environment or .env}"

DEPLOY_PORT="${DEPLOY_PORT:-22}"
DEPLOY_REMOTE_DIR="${DEPLOY_REMOTE_DIR:-/}"

npm run build

lftp -u "$DEPLOY_USER","$DEPLOY_PASS" "sftp://$DEPLOY_HOST:$DEPLOY_PORT" <<EOF
set sftp:auto-confirm yes
set ssl:verify-certificate no
mirror -R --verbose --delete --delete-excluded \
  --exclude-glob .DS_Store \
  --exclude-glob '._*' \
  ./dist/ "$DEPLOY_REMOTE_DIR"
quit
EOF
