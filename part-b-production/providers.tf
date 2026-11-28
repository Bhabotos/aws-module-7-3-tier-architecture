# Credentials come from the AWS CLI profile (temporary credentials). Nothing is hardcoded.
provider "aws" {
  region  = var.region
  profile = var.aws_profile

  default_tags {
    tags = {
      Project   = "aws-module-7"
      Part      = "B"
      ManagedBy = "terraform"
    }
  }
}
