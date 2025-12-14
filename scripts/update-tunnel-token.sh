#!/bin/bash
# Update the CLOUDFLARE_TUNNEL_TOKEN in .env from Terraform output
# Usage: ./scripts/update-tunnel-token.sh

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(dirname "$SCRIPT_DIR")"
ENV_FILE="$REPO_ROOT/.env"
TF_DIR="$REPO_ROOT/terraform"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${YELLOW}Updating tunnel token from Terraform...${NC}"

# Check if terraform directory exists
if [ ! -d "$TF_DIR" ]; then
    echo -e "${RED}Error: Terraform directory not found at $TF_DIR${NC}"
    exit 1
fi

# Get the new token from Terraform
cd "$TF_DIR"
NEW_TOKEN=$(terraform output -raw tunnel_token 2>/dev/null)

if [ -z "$NEW_TOKEN" ]; then
    echo -e "${RED}Error: Could not get tunnel token from Terraform${NC}"
    echo "Make sure you have run 'terraform apply' first"
    exit 1
fi

# Check if .env exists
if [ ! -f "$ENV_FILE" ]; then
    echo -e "${YELLOW}Creating new .env file from sample...${NC}"
    if [ -f "$REPO_ROOT/sample.env" ]; then
        cp "$REPO_ROOT/sample.env" "$ENV_FILE"
    else
        echo "CLOUDFLARE_TUNNEL_TOKEN=$NEW_TOKEN" > "$ENV_FILE"
        echo -e "${GREEN}Created .env with tunnel token${NC}"
        exit 0
    fi
fi

# Update or add the token in .env
if grep -q "^CLOUDFLARE_TUNNEL_TOKEN=" "$ENV_FILE"; then
    # Update existing line
    if [[ "$OSTYPE" == "darwin"* ]]; then
        # macOS sed requires empty string for -i
        sed -i '' "s|^CLOUDFLARE_TUNNEL_TOKEN=.*|CLOUDFLARE_TUNNEL_TOKEN=$NEW_TOKEN|" "$ENV_FILE"
    else
        # Linux sed
        sed -i "s|^CLOUDFLARE_TUNNEL_TOKEN=.*|CLOUDFLARE_TUNNEL_TOKEN=$NEW_TOKEN|" "$ENV_FILE"
    fi
    echo -e "${GREEN}Updated CLOUDFLARE_TUNNEL_TOKEN in .env${NC}"
else
    # Add new line
    echo "CLOUDFLARE_TUNNEL_TOKEN=$NEW_TOKEN" >> "$ENV_FILE"
    echo -e "${GREEN}Added CLOUDFLARE_TUNNEL_TOKEN to .env${NC}"
fi

echo ""
echo -e "${GREEN}Done!${NC} Remember to restart cloudflared:"
echo -e "  ${YELLOW}docker compose restart cloudflared${NC}"
echo ""
echo "Or run a full deployment:"
echo -e "  ${YELLOW}make deploy${NC}"

