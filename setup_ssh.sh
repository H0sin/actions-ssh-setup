#!/usr/bin/env bash
set -euo pipefail

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
BOLD='\033[1m'
NC='\033[0m'

DEFAULT_KEY_NAME="id_ed25519_github_actions"
KEY_DIR="$HOME/.ssh"

info() { echo -e "${BLUE}[*]${NC} $*"; }
success() { echo -e "${GREEN}[✔]${NC} $*"; }
warn() { echo -e "${YELLOW}[!]${NC} $*"; }
err() { echo -e "${RED}[✘]${NC} $*"; }

abort() {
  err "$1"
  exit 1
}

check_dep() {
  if ! command -v "$1" >/dev/null 2>&1; then
    abort "Required command '$1' not found. Please install it and retry."
  fi
}

banner() {
  echo -e "${BOLD}GitHub Actions SSH Key Setup${NC}"
  echo "--------------------------------" 
}

banner

check_dep ssh
check_dep ssh-keygen

if command -v ssh-copy-id >/dev/null 2>&1; then
  HAS_SSH_COPY_ID=1
else
  HAS_SSH_COPY_ID=0
  warn "ssh-copy-id not found. Will fall back to manual append via ssh." 
fi

echo
read -rp "Enter server (user@host): " SERVER
[ -z "${SERVER}" ] && abort "Server cannot be empty."

echo
read -rp "Enter key filename [${DEFAULT_KEY_NAME}]: " KEY_NAME
KEY_NAME=${KEY_NAME:-$DEFAULT_KEY_NAME}
KEY_PATH="${KEY_DIR}/${KEY_NAME}"
PUB_PATH="${KEY_PATH}.pub"

[ -e "$KEY_PATH" ] && abort "File $KEY_PATH already exists. Choose a different name or remove the existing key."

info "Generating ed25519 key at $KEY_PATH"
mkdir -p "$KEY_DIR" && chmod 700 "$KEY_DIR"
ssh-keygen -t ed25519 -N "" -C "github-actions-deploy $(date -u +%Y-%m-%dT%H:%M:%SZ)" -f "$KEY_PATH" || abort "Key generation failed"
success "Key pair generated."

info "Installing public key on remote server ($SERVER)"
if [ "$HAS_SSH_COPY_ID" -eq 1 ]; then
  if ssh-copy-id -i "$PUB_PATH" "$SERVER"; then
    success "Public key installed via ssh-copy-id."
  else
    warn "ssh-copy-id failed. Attempting manual append..."
    cat "$PUB_PATH" | ssh "$SERVER" 'mkdir -p ~/.ssh && chmod 700 ~/.ssh && cat >> ~/.ssh/authorized_keys && chmod 600 ~/.ssh/authorized_keys' || abort "Manual append failed."
    success "Public key appended manually."
  fi
else
  info "Attempting manual public key append. You may be prompted for password."
  cat "$PUB_PATH" | ssh "$SERVER" 'mkdir -p ~/.ssh && chmod 700 ~/.ssh && cat >> ~/.ssh/authorized_keys && chmod 600 ~/.ssh/authorized_keys' || abort "Manual append failed."
  success "Public key appended manually."
fi

info "Testing SSH connectivity (will attempt a no-op command)"
if ssh -o BatchMode=yes -i "$KEY_PATH" "$SERVER" 'echo "Connection OK"' 2>/dev/null; then
  success "Key authentication working."
else
  warn "Test connection did not confirm key auth. You may need to verify server config."
fi

echo
cat <<EOF
${BOLD}NEXT STEP: Add the following private key to your GitHub repository secret named SSH_PRIVATE_KEY${NC}
EOF

echo -e "${YELLOW}----- BEGIN COPY BELOW (include all lines) -----${NC}"
cat "$KEY_PATH"
echo -e "${YELLOW}----- END COPY ABOVE -----${NC}"

echo
success "Done. Remember to delete local key if you generated it on a temporary machine."
