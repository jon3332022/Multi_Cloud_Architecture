# ========================================
# Makefile - Common Commands
# ========================================

.PHONY: help init plan apply destroy fmt validate lint test clean install-tools

# Default target
.DEFAULT_GOAL := help

# Variables
ENVIRONMENT ?= dev
AWS_REGION ?= us-east-1
GCP_REGION ?= us-central1

# Colors for output
BLUE := \033[0;34m
GREEN := \033[0;32m
YELLOW := \033[0;33m
RED := \033[0;31m
NC := \033[0m # No Color

##@ General

help: ## Display this help
	@awk 'BEGIN {FS = ":.*##"; printf "\n$(BLUE)Usage:$(NC)\n  make $(GREEN)<target>$(NC)\n"} /^[a-zA-Z_-]+:.*?##/ { printf "  $(GREEN)%-15s$(NC) %s\n", $$1, $$2 } /^##@/ { printf "\n$(YELLOW)%s$(NC)\n", substr($$0, 5) } ' $(MAKEFILE_LIST)

##@ Development

install-tools: ## Install required tools (Terraform, AWS CLI, gcloud, kubectl)
	@echo "$(BLUE)Installing required tools...$(NC)"
	@which terraform || (echo "$(YELLOW)Installing Terraform...$(NC)" && brew install terraform)
	@which aws || (echo "$(YELLOW)Installing AWS CLI...$(NC)" && brew install awscli)
	@which gcloud || (echo "$(YELLOW)Installing gcloud...$(NC)" && brew install --cask google-cloud-sdk)
	@which kubectl || (echo "$(YELLOW)Installing kubectl...$(NC)" && brew install kubectl)
	@which helm || (echo "$(YELLOW)Installing Helm...$(NC)" && brew install helm)
	@which pre-commit || (echo "$(YELLOW)Installing pre-commit...$(NC)" && pip3 install pre-commit)
	@echo "$(GREEN)All tools installed!$(NC)"

setup-precommit: ## Setup pre-commit hooks
	@echo "$(BLUE)Setting up pre-commit hooks...$(NC)"
	@pre-commit install
	@pre-commit install --hook-type commit-msg
	@echo "$(GREEN)Pre-commit hooks installed!$(NC)"

##@ Terraform - Infrastructure

init: ## Initialize Terraform
	@echo "$(BLUE)Initializing Terraform for $(ENVIRONMENT) environment...$(NC)"
	@cd terraform/environments/$(ENVIRONMENT) && terraform init -upgrade

plan: ## Run Terraform plan
	@echo "$(BLUE)Running Terraform plan for $(ENVIRONMENT) environment...$(NC)"
	@cd terraform/environments/$(ENVIRONMENT) && terraform plan

apply: ## Apply Terraform changes
	@echo "$(YELLOW)Applying Terraform changes for $(ENVIRONMENT) environment...$(NC)"
	@cd terraform/environments/$(ENVIRONMENT) && terraform apply

destroy: ## Destroy Terraform infrastructure
	@echo "$(RED)WARNING: This will destroy all infrastructure in $(ENVIRONMENT)!$(NC)"
	@read -p "Are you sure? [y/N]: " -n 1 -r; \
	echo; \
	if [[ $$REPLY =~ ^[Yy]$$ ]]; then \
		cd terraform/environments/$(ENVIRONMENT) && terraform destroy; \
	fi

output: ## Show Terraform outputs
	@cd terraform/environments/$(ENVIRONMENT) && terraform output

##@ Terraform - Code Quality

fmt: ## Format Terraform code
	@echo "$(BLUE)Formatting Terraform code...$(NC)"
	@terraform fmt -recursive terraform/

validate: ## Validate Terraform code
	@echo "$(BLUE)Validating Terraform code...$(NC)"
	@cd terraform/environments/$(ENVIRONMENT) && terraform validate

lint: ## Lint Terraform code with TFLint
	@echo "$(BLUE)Linting Terraform code...$(NC)"
	@cd terraform && tflint --recursive

security-scan: ## Run security scan with Checkov
	@echo "$(BLUE)Running security scan...$(NC)"
	@checkov -d terraform/ --config-file .checkov.yml

##@ Kubernetes

kubeconfig-eks: ## Update kubeconfig for EKS
	@echo "$(BLUE)Updating kubeconfig for EKS...$(NC)"
	@aws eks update-kubeconfig \
		--name multicloud-platform-$(ENVIRONMENT)-eks \
		--region $(AWS_REGION)

kubeconfig-gke: ## Update kubeconfig for GKE
	@echo "$(BLUE)Updating kubeconfig for GKE...$(NC)"
	@gcloud container clusters get-credentials \
		multicloud-platform-$(ENVIRONMENT)-gke \
		--region $(GCP_REGION)

k8s-deploy: ## Deploy Kubernetes manifests
	@echo "$(BLUE)Deploying Kubernetes manifests...$(NC)"
	@kubectl apply -f kubernetes/base/

k8s-status: ## Check Kubernetes cluster status
	@echo "$(BLUE)Checking Kubernetes status...$(NC)"
	@kubectl get nodes
	@kubectl get pods --all-namespaces

k8s-logs: ## Tail application logs
	@kubectl logs -f -l app=sample-app -n default --tail=100

##@ Monitoring

install-prometheus: ## Install Prometheus stack
	@echo "$(BLUE)Installing Prometheus stack...$(NC)"
	@helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
	@helm repo update
	@helm upgrade --install prometheus prometheus-community/kube-prometheus-stack \
		-f kubernetes/helm-charts/prometheus-values.yaml \
		-n monitoring --create-namespace

port-forward-grafana: ## Port-forward Grafana
	@echo "$(BLUE)Port-forwarding Grafana to http://localhost:3000$(NC)"
	@kubectl port-forward -n monitoring svc/prometheus-grafana 3000:80

port-forward-prometheus: ## Port-forward Prometheus
	@echo "$(BLUE)Port-forwarding Prometheus to http://localhost:9090$(NC)"
	@kubectl port-forward -n monitoring svc/prometheus-kube-prometheus-prometheus 9090:9090

##@ Testing

test: ## Run all tests
	@echo "$(BLUE)Running tests...$(NC)"
	@make fmt
	@make validate
	@make lint
	@make security-scan

test-infrastructure: ## Run infrastructure tests
	@echo "$(BLUE)Running infrastructure tests...$(NC)"
	@cd tests && go test -v -timeout 30m

smoke-test: ## Run smoke tests
	@echo "$(BLUE)Running smoke tests...$(NC)"
	@./scripts/smoke-test.sh

##@ Utilities

clean: ## Clean temporary files
	@echo "$(BLUE)Cleaning temporary files...$(NC)"
	@find . -type d -name ".terraform" -exec rm -rf {} + 2>/dev/null || true
	@find . -type f -name "*.tfstate*" -delete 2>/dev/null || true
	@find . -type f -name ".terraform.lock.hcl" -delete 2>/dev/null || true
	@echo "$(GREEN)Clean complete!$(NC)"

cost-estimate: ## Estimate infrastructure costs
	@echo "$(BLUE)Estimating costs for $(ENVIRONMENT)...$(NC)"
	@cd terraform/environments/$(ENVIRONMENT) && \
		terraform plan -out=tfplan.binary && \
		terraform show -json tfplan.binary | infracost breakdown --path -

docs: ## Generate documentation
	@echo "$(BLUE)Generating documentation...$(NC)"
	@terraform-docs markdown table --output-file README.md --output-mode inject terraform/modules/

backup-state: ## Backup Terraform state
	@echo "$(BLUE)Backing up Terraform state...$(NC)"
	@cd terraform/environments/$(ENVIRONMENT) && \
		terraform state pull > "backups/terraform-$(ENVIRONMENT)-$$(date +%Y%m%d-%H%M%S).tfstate"

##@ CI/CD

pipeline-terraform: ## Run Terraform CI/CD locally
	@echo "$(BLUE)Running Terraform pipeline locally...$(NC)"
	@act -W .github/workflows/terraform.yml

pipeline-kubernetes: ## Run Kubernetes CI/CD locally
	@echo "$(BLUE)Running Kubernetes pipeline locally...$(NC)"
	@act -W .github/workflows/kubernetes.yml

##@ Bootstrap

bootstrap-dev: init plan apply kubeconfig-eks k8s-deploy install-prometheus ## Bootstrap dev environment
	@echo "$(GREEN)Dev environment bootstrapped!$(NC)"
	@make output

bootstrap-prod: init plan ## Bootstrap prod environment (requires manual approval)
	@echo "$(YELLOW)Please review the plan carefully before applying!$(NC)"
	@echo "$(YELLOW)Run 'make apply ENVIRONMENT=prod' to deploy$(NC)"

##@ Information

list-environments: ## List all environments
	@echo "$(BLUE)Available environments:$(NC)"
	@ls -1 terraform/environments/

show-context: ## Show current Kubernetes context
	@kubectl config current-context

show-version: ## Show tool versions
	@echo "$(BLUE)Tool Versions:$(NC)"
	@echo "Terraform: $$(terraform version | head -1)"
	@echo "AWS CLI: $$(aws --version)"
	@echo "gcloud: $$(gcloud version | head -1)"
	@echo "kubectl: $$(kubectl version --client --short)"
	@echo "Helm: $$(helm version --short)"
