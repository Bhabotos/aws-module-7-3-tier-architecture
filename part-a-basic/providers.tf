# Credentials come from the AWS CLI profile (temporary SSO/role credentials).
# Nothing is hardcoded here.
provider "aws" {
  region = var.region

  default_tags {
    tags = {
      Project   = "aws-module-7"
      Part      = "A"
      ManagedBy = "terraform"
    }
  }
}
