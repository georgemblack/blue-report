# Link titles, found once per link and kept.
resource "aws_dynamodb_table" "url_metadata" {
  name         = "blue-report-url-metadata"
  hash_key     = "urlHash"
  billing_mode = "PAY_PER_REQUEST"

  attribute {
    name = "urlHash"
    type = "S"
  }
}

# What the engine's redirect resolver found for each popular link: where
# it redirects to, or that it doesn't. Items expire after 10 days.
resource "aws_dynamodb_table" "redirects" {
  name         = "blue-report-redirects"
  hash_key     = "urlHash"
  billing_mode = "PAY_PER_REQUEST"

  attribute {
    name = "urlHash"
    type = "S"
  }

  # DynamoDB deletes items once the time in expiresAt has passed.
  ttl {
    attribute_name = "expiresAt"
    enabled        = true
  }
}

# The engine's feed of top links. Items expire after 90 days.
resource "aws_dynamodb_table" "feed_entries" {
  name         = "blue-report-feed-entries"
  hash_key     = "urlHash"
  billing_mode = "PAY_PER_REQUEST"

  attribute {
    name = "urlHash"
    type = "S"
  }

  # DynamoDB deletes items once the time in expiresAt has passed.
  ttl {
    attribute_name = "expiresAt"
    enabled        = true
  }
}
