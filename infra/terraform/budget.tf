# Monthly budget ceiling with early-warning alerts. This is a safety net, not an expected-spend
# figure - GCP applies any available promotional credit before charging a real card
# (credit_types_treatment defaults to INCLUDE_ALL_CREDITS), so this tracks what would actually be
# billed, not gross usage. Alerts go to billing account admins/users AND to budget_alert_email:
# the admin-only default went unread in Nov 2026 while a forgotten lab stack billed ~Rs 12k.
# The forecasted threshold fires early in the month, before the money is actually spent.
resource "google_monitoring_notification_channel" "budget_email" {
  display_name = "LexAssess budget alerts"
  type         = "email"
  labels = {
    email_address = var.budget_alert_email
  }

  depends_on = [google_project_service.apis]
}

data "google_project" "current" {
  project_id = var.project_id
}

resource "google_billing_budget" "monthly" {
  billing_account = var.billing_account_id
  display_name    = "lex-assess-monthly-budget"

  budget_filter {
    # The Billing Budgets API always stores/returns this as the numeric
    # project number, not the project ID string - using the ID here would
    # show a permanent, harmless-but-noisy diff on every plan.
    projects = ["projects/${data.google_project.current.number}"]
  }

  amount {
    specified_amount {
      currency_code = "INR"
      units         = tostring(var.budget_amount_inr)
    }
  }

  threshold_rules {
    threshold_percent = 0.5
  }
  threshold_rules {
    threshold_percent = 0.8
  }
  threshold_rules {
    threshold_percent = 1.0
  }
  threshold_rules {
    threshold_percent = 1.0
    spend_basis       = "FORECASTED_SPEND"
  }

  all_updates_rule {
    monitoring_notification_channels = [google_monitoring_notification_channel.budget_email.id]
    disable_default_iam_recipients   = false
  }

  depends_on = [google_project_service.apis]
}
