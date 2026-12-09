run "slug_is_lower_case_with_hyphens" {
  assert {
    condition     = output.slug == "customer-portal-beta"
    error_message = "With the default project_name \"Customer Portal (Beta)\", expected slug \"customer-portal-beta\", got ${jsonencode(output.slug)}."
  }
}

run "slug_collapses_symbols_and_trims_the_ends" {
  variables {
    project_name = "  ACME  Billing--API v2! "
  }

  assert {
    condition     = output.slug == "acme-billing-api-v2"
    error_message = "With project_name \"  ACME  Billing--API v2! \", expected slug \"acme-billing-api-v2\" (one hyphen per run of other characters, none at the ends), got ${jsonencode(output.slug)}."
  }
}

run "env_prefix_is_upper_case_with_underscores" {
  assert {
    condition     = output.env_prefix == "CUSTOMER_PORTAL_BETA"
    error_message = "Expected env_prefix \"CUSTOMER_PORTAL_BETA\", got ${jsonencode(output.env_prefix)}."
  }
}

run "instance_name_pads_the_number_to_two_digits" {
  variables {
    environment     = "staging"
    instance_number = 7
  }

  assert {
    condition     = output.instance_name == "customer-portal-beta-staging-07"
    error_message = "With environment \"staging\" and instance_number 7, expected \"customer-portal-beta-staging-07\", got ${jsonencode(output.instance_name)}."
  }
}

run "storage_account_name_has_no_hyphens_and_at_most_24_characters" {
  variables {
    project_name = "Global Payments Reconciliation Service"
  }

  assert {
    condition     = output.storage_account_name == "stglobalpaymentsreconcil"
    error_message = "With project_name \"Global Payments Reconciliation Service\", expected \"stglobalpaymentsreconcil\" (\"st\" + the slug without hyphens, cut to 24 characters), got ${jsonencode(output.storage_account_name)}."
  }
}

run "reads_the_tag_and_trusts_a_pinned_internal_image" {
  assert {
    condition     = output.image_tag == "1.4.2"
    error_message = "With the default image, expected image_tag \"1.4.2\", got ${jsonencode(output.image_tag)}."
  }

  assert {
    condition     = output.trusted_image == true
    error_message = "\"registry.internal/payments/api:1.4.2\" comes from the internal registry and is pinned, so trusted_image should be true; got ${jsonencode(output.trusted_image)}."
  }
}

run "distrusts_the_latest_tag" {
  variables {
    image = "registry.internal/payments/api:latest"
  }

  assert {
    condition     = output.image_tag == "latest"
    error_message = "With image \"registry.internal/payments/api:latest\", expected image_tag \"latest\", got ${jsonencode(output.image_tag)}."
  }

  assert {
    condition     = output.trusted_image == false
    error_message = "An image tagged :latest is not pinned, so trusted_image should be false; got ${jsonencode(output.trusted_image)}."
  }
}

run "distrusts_other_registries" {
  variables {
    image = "docker.io/library/nginx:1.27"
  }

  assert {
    condition     = output.trusted_image == false
    error_message = "\"docker.io/library/nginx:1.27\" does not start with \"registry.internal/\", so trusted_image should be false; got ${jsonencode(output.trusted_image)}."
  }
}

run "resolv_conf_has_one_line_per_server" {
  variables {
    dns_servers = " 10.1.0.2,10.1.0.3 , 10.1.0.4"
  }

  assert {
    condition     = output.resolv_conf == "nameserver 10.1.0.2\nnameserver 10.1.0.3\nnameserver 10.1.0.4"
    error_message = "With dns_servers \" 10.1.0.2,10.1.0.3 , 10.1.0.4\", expected \"nameserver 10.1.0.2\\nnameserver 10.1.0.3\\nnameserver 10.1.0.4\" (no spaces, no newline at the end), got ${jsonencode(output.resolv_conf)}."
  }
}

run "rejects_a_blank_project_name" {
  command = plan

  variables {
    project_name = "   "
  }

  expect_failures = [var.project_name]
}
