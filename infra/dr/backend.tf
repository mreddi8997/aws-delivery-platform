terraform {
  backend "s3" {
    # Supply the Canada Central bucket name when initializing this root.
    key          = "terraform-backend-mohit-ca-central-1/dr/terraform.tfstate"
    region       = "ca-central-1"
    encrypt      = true
    use_lockfile = true
  }
}
