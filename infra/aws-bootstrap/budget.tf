# Budget alarm for the AWS account (ADR-0015). The Hetzner cost alert is set in
# the Hetzner console, because Hetzner offers no API for it (runbook).

variable "budget_email" {
  description = "Address for budget alerts; passed from a CI secret, never committed."
  type        = string
  sensitive   = true
}

resource "aws_budgets_budget" "monthly" {
  name         = "fruehlux-monthly"
  budget_type  = "COST"
  limit_amount = "5"
  limit_unit   = "USD"
  time_unit    = "MONTHLY"

  notification {
    comparison_operator        = "GREATER_THAN"
    threshold                  = 80
    threshold_type             = "PERCENTAGE"
    notification_type          = "ACTUAL"
    subscriber_email_addresses = [var.budget_email]
  }

  notification {
    comparison_operator        = "GREATER_THAN"
    threshold                  = 100
    threshold_type             = "PERCENTAGE"
    notification_type          = "FORECASTED"
    subscriber_email_addresses = [var.budget_email]
  }
}
