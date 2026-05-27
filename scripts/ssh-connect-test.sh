#!/usr/bin/env bash
# SSH Connection Test Script
# Tests SSH connectivity, key permissions, and host reachability
# Usage: ./ssh-connect-test.sh [host] [port] [user]

set -euo pipefail

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
NC='\033[0m' # No Color

HOST="${1:-your-server.example.com}"
PORT="${2:-22}"
USER="${3:-$(whoami)}"

echo "========================================="
echo "  SSH Connection Test"
echo "========================================="
echo "Target: ${USER}@${HOST}:${PORT}"
echo ""

# Test 1: Check SSH client
echo -n "[1/6] SSH client installed... "
if command -v ssh &>/dev/null; then
    echo -e "${GREEN}OK${NC} ($(ssh -V 2>&1))"
else
    echo -e "${RED}FAIL${NC} - SSH client not found"
    exit 1
fi

# Test 2: Check SSH key existence
echo -n "[2/6] SSH keys found... "
KEYS=$(ls ~/.ssh/id_* 2>/dev/null | grep -v '.pub$' || true)
if [ -n "$KEYS" ]; then
    echo -e "${GREEN}OK${NC}"
    for key in $KEYS; do
        PERMS=$(stat -c %a "$key" 2>/dev/null || stat -f %Lp "$key" 2>/dev/null)
        if [ "$PERMS" = "600" ]; then
            echo "       $key (permissions: $PERMS) OK"
        else
            echo -e "       $key (permissions: $PERMS) ${YELLOW}WARNING: should be 600${NC}"
        fi
    done
else
    echo -e "${YELLOW}NONE${NC} - No SSH keys found"
    echo "       Run: ssh-keygen -t ed25519"
fi

# Test 3: Check ~/.ssh/config
echo -n "[3/6] SSH config... "
if [ -f ~/.ssh/config ]; then
    if grep -q "Host.*${HOST}" ~/.ssh/config 2>/dev/null; then
        echo -e "${GREEN}Found entry for ${HOST}${NC}"
    else
        echo -e "${YELLOW}No entry for ${HOST}${NC}"
    fi
else
    echo -e "${YELLOW}No ~/.ssh/config${NC}"
fi

# Test 4: Network reachability
echo -n "[4/6] Network reachability... "
if timeout 5 bash -c "echo > /dev/tcp/${HOST}/${PORT}" 2>/dev/null; then
    echo -e "${GREEN}OK${NC} (port ${PORT} is open)"
else
    echo -e "${RED}FAIL${NC} - Cannot reach ${HOST}:${PORT}"
    echo "       Check: network connection, firewall, server status"
fi

# Test 5: Host key verification
echo -n "[5/6] Host key check... "
if ssh-keygen -F "$HOST" &>/dev/null; then
    echo -e "${GREEN}Known host${NC}"
else
    echo -e "${YELLOW}New host${NC} - Will prompt to accept key on first connect"
fi

# Test 6: SSH connection test
echo -n "[6/6] SSH connection test... "
RESULT=$(ssh -o ConnectTimeout=10 -o BatchMode=yes -o StrictHostKeyChecking=accept-new \
    -p "$PORT" "${USER}@${HOST}" "echo 'CONNECTION_OK'" 2>&1) || true

if echo "$RESULT" | grep -q "CONNECTION_OK"; then
    echo -e "${GREEN}SUCCESS${NC}"
    echo ""
    echo "========================================="
    echo -e "  ${GREEN}Connection successful!${NC}"
    echo "========================================="

    # Quick server info
    echo ""
    echo "Server info:"
    ssh -o ConnectTimeout=10 -p "$PORT" "${USER}@${HOST}" \
        "echo \"  Hostname: \$(hostname)\"; echo \"  Uptime: \$(uptime -p 2>/dev/null || uptime)\"; echo \"  OS: \$(cat /etc/os-release 2>/dev/null | grep PRETTY_NAME | cut -d= -f2 | tr -d '\"')\"" 2>/dev/null || true
else
    echo -e "${RED}FAILED${NC}"
    echo ""
    echo "========================================="
    echo -e "  ${RED}Connection failed${NC}"
    echo "========================================="
    echo ""
    echo "Diagnostic info:"
    echo "  Error: $RESULT"
    echo ""
    echo "Common fixes:"
    echo "  1. Check key permissions:  chmod 600 ~/.ssh/id_*"
    echo "  2. Copy key to server:     ssh-copy-id -i ~/.ssh/id_ed25519.pub ${USER}@${HOST}"
    echo "  3. Remove stale host key:  ssh-keygen -R ${HOST}"
    echo "  4. Check server SSH logs:  sudo journalctl -u sshd -n 20"
    echo "  5. Verify port:            nc -zv ${HOST} ${PORT}"
    exit 1
fi
