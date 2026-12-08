# The handbook's pages, keyed by slug (the file name without .html).
# Lower weights come first in the index (a page without one has weight 100);
# pages with the same weight go by slug.
site_title = "Platform Handbook"
base_url   = "https://handbook.example.com"

pages = {
  "getting-started" = {
    title  = "Getting started"
    body   = "Request access, clone the platform repository and run your first plan."
    weight = 1
  }
  "deploys" = {
    title  = "Deploys"
    body   = "Every merge to main is planned in CI and applied after review."
    weight = 9
  }
  "on-call" = {
    title  = "On-call"
    body   = "Who to page, and the first five things to check."
    weight = 10
  }
  "faq" = {
    title = "FAQ"
    body  = "Answers to the questions new joiners ask most."
  }
  "old-runbook" = {
    title = "Old runbook"
    body  = "Kept for reference until the new one is reviewed."
    draft = true
  }
}
