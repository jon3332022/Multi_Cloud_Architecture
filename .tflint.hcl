# ========================================
# TFLint Configuration
# ========================================
# Documentation: https://github.com/terraform-linters/tflint

config {
  # Enable module inspection
  module = true
  
  # Force all rules to be enabled
  force = false
  
  # Disable all rules by default
  disabled_by_default = false
}

# AWS Plugin
plugin "aws" {
  enabled = true
  version = "0.27.0"
  source  = "github.com/terraform-linters/tflint-ruleset-aws"
}

# Google Plugin
plugin "google" {
  enabled = true
  version = "0.25.0"
  source  = "github.com/terraform-linters/tflint-ruleset-google"
}

# Terraform Plugin
plugin "terraform" {
  enabled = true
  preset  = "recommended"
}

# Rules Configuration

# Enforce naming conventions
rule "terraform_naming_convention" {
  enabled = true
  
  format = "snake_case"
  
  variable {
    format = "snake_case"
  }
  
  locals {
    format = "snake_case"
  }
  
  output {
    format = "snake_case"
  }
  
  resource {
    format = "snake_case"
  }
  
  module {
    format = "snake_case"
  }
  
  data {
    format = "snake_case"
  }
}

# Require variable descriptions
rule "terraform_documented_variables" {
  enabled = true
}

# Require output descriptions
rule "terraform_documented_outputs" {
  enabled = true
}

# Disallow deprecated syntax
rule "terraform_deprecated_index" {
  enabled = true
}

# Require type constraints on variables
rule "terraform_typed_variables" {
  enabled = true
}

# Disallow modules from registry without version
rule "terraform_module_pinned_source" {
  enabled = true
}

# Require standard module structure
rule "terraform_standard_module_structure" {
  enabled = true
}

# Unused declarations
rule "terraform_unused_declarations" {
  enabled = true
}

# Comment syntax
rule "terraform_comment_syntax" {
  enabled = true
}

# Workspace check
rule "terraform_workspace_remote" {
  enabled = true
}
