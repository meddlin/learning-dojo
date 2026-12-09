# Every run block uses these values unless it sets its own: five published pages
# (weights 1, 9 and 10, and two without one) and a draft.
variables {
  site_title = "Platform Handbook"
  base_url   = "https://handbook.example.com"
  pages = {
    "getting-started" = { title = "Getting started", body = "Request access and run your first plan.", weight = 1 }
    "deploys"         = { title = "Deploys", body = "Every merge to main is planned in CI.", weight = 9 }
    "on-call"         = { title = "On-call", body = "Who to page, and what to check first.", weight = 10 }
    "faq"             = { title = "FAQ", body = "Answers to common questions." }
    "glossary"        = { title = "Glossary", body = "Words we use." }
    "old-runbook"     = { title = "Old runbook", body = "Being rewritten.", draft = true }
  }
}

run "renders_each_page_from_the_template" {
  assert {
    condition = try(file("${path.module}/site/deploys.html"), null) == templatefile("${path.module}/templates/page.html.tftpl", {
      site_title = "Platform Handbook"
      title      = "Deploys"
      body       = "Every merge to main is planned in CI."
    })
    error_message = "Expected site/deploys.html to be templates/page.html.tftpl rendered with site_title = \"Platform Handbook\", title = \"Deploys\" and body = \"Every merge to main is planned in CI.\"; it holds:\n${try(file("${path.module}/site/deploys.html"), "(nothing: the file does not exist)")}"
  }
}

run "leaves_draft_pages_out" {
  assert {
    condition     = !fileexists("${path.module}/site/old-runbook.html")
    error_message = "old-runbook has draft = true, so site/old-runbook.html must not be written."
  }

  assert {
    condition     = !try(contains(output.page_order, "old-runbook"), true)
    error_message = "old-runbook has draft = true, so it must not be in page_order; got ${jsonencode(output.page_order)}."
  }
}

run "orders_pages_by_weight_then_slug" {
  assert {
    condition     = jsonencode(output.page_order) == jsonencode(["getting-started", "deploys", "on-call", "faq", "glossary"])
    error_message = "Expected page_order [\"getting-started\", \"deploys\", \"on-call\", \"faq\", \"glossary\"] (weights 1, 9, 10, then the default 100 in slug order; 9 comes before 10), got ${jsonencode(output.page_order)}."
  }
}

run "index_links_the_pages_in_order" {
  assert {
    condition = try(file("${path.module}/site/index.html"), null) == templatefile("${path.module}/templates/index.html.tftpl", {
      site_title = "Platform Handbook"
      pages = [
        { slug = "getting-started", title = "Getting started" },
        { slug = "deploys", title = "Deploys" },
        { slug = "on-call", title = "On-call" },
        { slug = "faq", title = "FAQ" },
        { slug = "glossary", title = "Glossary" },
      ]
    })
    error_message = "Expected site/index.html to be templates/index.html.tftpl rendered with site_title and pages = [{slug, title}, ...] in page order (getting-started, deploys, on-call, faq, glossary); it holds:\n${try(file("${path.module}/site/index.html"), "(nothing: the file does not exist)")}"
  }
}

run "sitemap_lists_the_home_page_then_every_page" {
  assert {
    condition = try(file("${path.module}/site/sitemap.xml"), null) == templatefile("${path.module}/templates/sitemap.xml.tftpl", {
      urls = [
        "https://handbook.example.com/",
        "https://handbook.example.com/getting-started.html",
        "https://handbook.example.com/deploys.html",
        "https://handbook.example.com/on-call.html",
        "https://handbook.example.com/faq.html",
        "https://handbook.example.com/glossary.html",
      ]
    })
    error_message = "Expected site/sitemap.xml to be templates/sitemap.xml.tftpl rendered with urls = [\"https://handbook.example.com/\", \"https://handbook.example.com/getting-started.html\", ... (every page in page order)]; it holds:\n${try(file("${path.module}/site/sitemap.xml"), "(nothing: the file does not exist)")}"
  }
}

run "lists_the_files_written" {
  assert {
    condition     = jsonencode(output.files) == jsonencode(["deploys.html", "faq.html", "getting-started.html", "glossary.html", "index.html", "on-call.html", "sitemap.xml"])
    error_message = "Expected files [\"deploys.html\", \"faq.html\", \"getting-started.html\", \"glossary.html\", \"index.html\", \"on-call.html\", \"sitemap.xml\"], got ${jsonencode(output.files)}."
  }
}

run "counts_the_pages" {
  assert {
    condition     = output.page_count == 5
    error_message = "Five pages are published (the draft is not, and the index is not a page): expected page_count 5, got ${jsonencode(output.page_count)}."
  }
}

run "removing_a_page_deletes_its_file" {
  variables {
    pages = {
      "getting-started" = { title = "Getting started", body = "Request access and run your first plan.", weight = 1 }
      "deploys"         = { title = "Deploys", body = "Every merge to main is planned in CI.", weight = 9 }
      "on-call"         = { title = "On-call", body = "Who to page, and what to check first.", weight = 10 }
      "glossary"        = { title = "Glossary", body = "Words we use." }
    }
  }

  assert {
    condition     = !fileexists("${path.module}/site/faq.html") && fileexists("${path.module}/site/glossary.html")
    error_message = "With faq removed from pages, site/faq.html must be gone and site/glossary.html still there (faq.html exists: ${fileexists("${path.module}/site/faq.html")}, glossary.html exists: ${fileexists("${path.module}/site/glossary.html")})."
  }

  assert {
    condition     = output.page_count == 4
    error_message = "With faq removed, expected page_count 4, got ${jsonencode(output.page_count)}."
  }
}

run "rejects_a_page_named_index" {
  command = plan

  variables {
    pages = {
      "index" = { title = "Home", body = "This would overwrite the generated index." }
    }
  }

  expect_failures = [var.pages]
}
