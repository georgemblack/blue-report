# R2 credentials for publishing (R2 isn't AWS, so it uses its own keys
# rather than IAM). ECS reads these at startup and passes them to the
# engine as environment variables.
#
# Terraform only creates the parameters, with a placeholder value, and then
# ignores the value, so real secrets never appear in these files or in the
# state. Set the real values once with the AWS CLI, for example:
#
#   aws ssm put-parameter --profile george --region us-west-2 --overwrite \
#     --type SecureString --name /blue-report-engine/r2-access-key-id --value "..."
#
# and the same for r2-secret-access-key.
resource "aws_ssm_parameter" "r2_access_key_id" {
  name  = "/blue-report-engine/r2-access-key-id"
  type  = "SecureString"
  value = "placeholder"

  lifecycle {
    ignore_changes = [value]
  }
}

# See above.
resource "aws_ssm_parameter" "r2_secret_access_key" {
  name  = "/blue-report-engine/r2-secret-access-key"
  type  = "SecureString"
  value = "placeholder"

  lifecycle {
    ignore_changes = [value]
  }
}

# Cloudflare account ID, part of R2's address. It isn't really a secret,
# but this repo is public, so it's kept out of the code. Set it the same way.
resource "aws_ssm_parameter" "cloudflare_account_id" {
  name  = "/blue-report-engine/cloudflare-account-id"
  type  = "SecureString"
  value = "placeholder"

  lifecycle {
    ignore_changes = [value]
  }
}

# Cloudflare API token, for Browser Run (and later spam filtering). It
# needs the "Browser Run - Edit" permission. Set it the same way.
resource "aws_ssm_parameter" "cloudflare_api_token" {
  name  = "/blue-report-engine/cloudflare-api-token"
  type  = "SecureString"
  value = "placeholder"

  lifecycle {
    ignore_changes = [value]
  }
}
