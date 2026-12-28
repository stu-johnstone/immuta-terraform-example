.PHONY: init fmt validate test workspace plan apply destroy

ENVIRONMENT ?= non-prod

# Per-environment settings that are not committed (see environments/).
VAR_FILE = environments/$(ENVIRONMENT).tfvars

# Set EPISODE to the demo episode about to be recorded (1 to 6), for example
# `make plan EPISODE=3`, to override demo_episode in the tfvars file.
EPISODE ?=
EPISODE_FLAG = $(if $(EPISODE),-var demo_episode=$(EPISODE))

# Set AUTO_APPROVE=true to skip the confirmation prompt on apply and destroy.
AUTO_APPROVE ?= false
APPROVE_FLAG = $(if $(filter true,$(AUTO_APPROVE)),-auto-approve)

# Secrets in .env (gitignored), if it exists, for the Terraform commands.
LOAD_ENV = set -a; [ ! -f .env ] || . ./.env; set +a;

init:
	terraform init

fmt:
	terraform fmt -recursive

validate: init
	terraform validate

test: init
	terraform test

workspace: init
	terraform workspace select $(ENVIRONMENT) 2>/dev/null || \
		terraform workspace new $(ENVIRONMENT)

plan: workspace
	$(LOAD_ENV) TF_LOG_PROVIDER=DEBUG TF_LOG_PATH=./tf.log terraform plan -var-file=$(VAR_FILE) $(EPISODE_FLAG)

apply: workspace
	$(LOAD_ENV) TF_LOG_PROVIDER=DEBUG TF_LOG_PATH=./tf.log terraform apply -var-file=$(VAR_FILE) $(EPISODE_FLAG) $(APPROVE_FLAG)

destroy: workspace
	$(LOAD_ENV) terraform destroy -var-file=$(VAR_FILE) $(EPISODE_FLAG) $(APPROVE_FLAG)
