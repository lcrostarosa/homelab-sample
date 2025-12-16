# Homelab Server - Makefile
# Convenient targets for running Ansible and Terraform commands

ANSIBLE_DIR = ansible
INVENTORY = inventory.ini
PLAYBOOK = 00_main.yml
TF_DIR = terraform

.PHONY: help
help: ## Show this help message
	@echo "Homelab Server - Available Commands"
	@echo "===================================="
	@echo ""
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "\033[36m%-20s\033[0m %s\n", $$1, $$2}'
	@echo ""
	@echo "See ansible/README.md for detailed documentation"

.DEFAULT_GOAL := help

# =============================================================================
# Ansible - Main Deployment Modes
# =============================================================================

.PHONY: full
full: ## Run full setup (everything from scratch)
	cd $(ANSIBLE_DIR) && ansible-playbook $(PLAYBOOK) -i $(INVENTORY)

.PHONY: initial
initial: ## Initial setup (OS, Docker, Traefik)
	cd $(ANSIBLE_DIR) && ansible-playbook $(PLAYBOOK) -i $(INVENTORY) --tags initial

.PHONY: setup
setup: initial ## Alias for initial setup

.PHONY: deploy
deploy: ## Deploy configs and restart services (most common)
	cd $(ANSIBLE_DIR) && ansible-playbook $(PLAYBOOK) -i $(INVENTORY) --tags deploy $(if $(SKIP_BACKUP),-e skip_backup=true,)

.PHONY: pull
pull: ## Pull configs from remote to local (backup)
	cd $(ANSIBLE_DIR) && ansible-playbook $(PLAYBOOK) -i $(INVENTORY) --tags pull

.PHONY: backup
backup: pull ## Alias for pull

.PHONY: restart
restart: ## Restart Docker containers only
	cd $(ANSIBLE_DIR) && ansible-playbook $(PLAYBOOK) -i $(INVENTORY) --tags restart

# =============================================================================
# Ansible - Individual Components
# =============================================================================

.PHONY: os
os: ## OS configuration only
	cd $(ANSIBLE_DIR) && ansible-playbook $(PLAYBOOK) -i $(INVENTORY) --tags os

.PHONY: docker
docker: ## Docker installation only
	cd $(ANSIBLE_DIR) && ansible-playbook $(PLAYBOOK) -i $(INVENTORY) --tags docker

.PHONY: traefik
traefik: ## Traefik reverse proxy configuration only
	cd $(ANSIBLE_DIR) && ansible-playbook $(PLAYBOOK) -i $(INVENTORY) --tags traefik

.PHONY: firewall
firewall: ## Firewall configuration only
	cd $(ANSIBLE_DIR) && ansible-playbook $(PLAYBOOK) -i $(INVENTORY) --tags firewall

.PHONY: crons
crons: ## Cron jobs only
	cd $(ANSIBLE_DIR) && ansible-playbook $(PLAYBOOK) -i $(INVENTORY) --tags crons

.PHONY: mounts
mounts: ## Mount points only
	cd $(ANSIBLE_DIR) && ansible-playbook $(PLAYBOOK) -i $(INVENTORY) --tags mounts

.PHONY: hassio
hassio: ## Home Assistant config deployment only
	cd $(ANSIBLE_DIR) && ansible-playbook $(PLAYBOOK) -i $(INVENTORY) --tags hassio

# Bluetooth Setup
.PHONY: bluetooth
bluetooth: ## Setup Bluetooth (BlueZ) for Home Assistant
	cd $(ANSIBLE_DIR) && ansible-playbook setup_bluetooth.yml -i $(INVENTORY)

# =============================================================================
# Ansible - Testing & Validation
# =============================================================================

.PHONY: check
check: ## Dry run - show what would change (deploy mode)
	cd $(ANSIBLE_DIR) && ansible-playbook $(PLAYBOOK) -i $(INVENTORY) --tags deploy --check

.PHONY: check-initial
check-initial: ## Dry run - show what would change (initial setup)
	cd $(ANSIBLE_DIR) && ansible-playbook $(PLAYBOOK) -i $(INVENTORY) --tags initial --check

.PHONY: syntax
syntax: ## Check playbook syntax
	cd $(ANSIBLE_DIR) && ansible-playbook --syntax-check $(PLAYBOOK)
	cd $(ANSIBLE_DIR) && ansible-playbook --syntax-check setup_bluetooth.yml

.PHONY: ping
ping: ## Test SSH connectivity to server
	cd $(ANSIBLE_DIR) && ansible all -i $(INVENTORY) -m ping

.PHONY: facts
facts: ## Gather facts from server
	cd $(ANSIBLE_DIR) && ansible all -i $(INVENTORY) -m setup

# =============================================================================
# Ansible - Verbose Modes (for debugging)
# =============================================================================

.PHONY: deploy-verbose
deploy-verbose: ## Deploy with verbose output
	cd $(ANSIBLE_DIR) && ansible-playbook $(PLAYBOOK) -i $(INVENTORY) --tags deploy -vvv

.PHONY: initial-verbose
initial-verbose: ## Initial setup with verbose output
	cd $(ANSIBLE_DIR) && ansible-playbook $(PLAYBOOK) -i $(INVENTORY) --tags initial -vvv

# =============================================================================
# Ansible - Maintenance
# =============================================================================

.PHONY: lint
lint: syntax ## Alias for syntax check

.PHONY: list-tags
list-tags: ## List all available tags in playbook
	cd $(ANSIBLE_DIR) && ansible-playbook $(PLAYBOOK) --list-tags

.PHONY: list-tasks
list-tasks: ## List all tasks in playbook
	cd $(ANSIBLE_DIR) && ansible-playbook $(PLAYBOOK) --list-tasks

# =============================================================================
# Terraform - Cloudflare Tunnel Management
# =============================================================================

.PHONY: tf-init
tf-init: ## Initialize Terraform (download providers)
	cd $(TF_DIR) && terraform init

.PHONY: tf-plan
tf-plan: ## Show planned Terraform changes
	cd $(TF_DIR) && terraform plan

.PHONY: tf-apply
tf-apply: ## Apply Terraform changes (create/update tunnel)
	cd $(TF_DIR) && terraform apply

.PHONY: tf-apply-auto
tf-apply-auto: ## Apply Terraform changes without confirmation
	cd $(TF_DIR) && terraform apply -auto-approve

.PHONY: tf-destroy
tf-destroy: ## Destroy all Terraform-managed resources (DANGEROUS)
	cd $(TF_DIR) && terraform destroy

.PHONY: tf-token
tf-token: ## Output the tunnel token (for docker-compose)
	@cd $(TF_DIR) && terraform output -raw tunnel_token

.PHONY: tf-outputs
tf-outputs: ## Show all Terraform outputs
	cd $(TF_DIR) && terraform output

.PHONY: tf-update-env
tf-update-env: ## Update .env with tunnel token from Terraform
	@./scripts/update-tunnel-token.sh

.PHONY: tf-validate
tf-validate: ## Validate Terraform configuration
	cd $(TF_DIR) && terraform validate

.PHONY: tf-fmt
tf-fmt: ## Format Terraform files
	cd $(TF_DIR) && terraform fmt

.PHONY: tf-state
tf-state: ## List Terraform state
	cd $(TF_DIR) && terraform state list

# =============================================================================
# Terraform - Shorthand Aliases
# =============================================================================

.PHONY: tunnel
tunnel: tf-outputs ## Alias: show tunnel info

.PHONY: tunnel-token
tunnel-token: tf-token ## Alias: output tunnel token

# =============================================================================
# Quick Server Commands
# =============================================================================

# Note: Update the IP address in these commands after configuring inventory.ini
# Or use: make ssh then run docker commands manually

.PHONY: status
status: ## Check container status (requires SSH)
	@echo "SSH to your server and run: docker compose ps"
	@echo "Or update the IP in Makefile and uncomment the ssh command"
	# @ssh ubuntu@192.168.1.100 'cd /home/ubuntu/hassio-config && docker compose ps'

.PHONY: logs
logs: ## View all container logs (requires SSH)
	@echo "SSH to your server and run: docker compose logs -f --tail=50"
	# @ssh ubuntu@192.168.1.100 'cd /home/ubuntu/hassio-config && docker compose logs -f --tail=50'

.PHONY: logs-hassio
logs-hassio: ## View Home Assistant logs (requires SSH)
	@echo "SSH to your server and run: docker compose logs -f --tail=100 hassio"
	# @ssh ubuntu@192.168.1.100 'cd /home/ubuntu/hassio-config && docker compose logs -f --tail=100 hassio'

# =============================================================================
# Documentation
# =============================================================================

.PHONY: docs
docs: ## Show documentation locations
	@echo "Documentation files:"
	@echo "  - README.md - Project overview"
	@echo "  - ansible/README.md - Full Ansible documentation"
	@echo "  - ansible/QUICK_REFERENCE.md - Command cheat sheet"
	@echo "  - terraform/README.md - Cloudflare tunnel setup"

.PHONY: readme
readme: ## Show quick reference
	@cat $(ANSIBLE_DIR)/QUICK_REFERENCE.md

