run "motd_names_the_service_and_environment" {
  variables {
    service     = "search"
    environment = "staging"
  }

  assert {
    condition     = output.motd == "Welcome to search (staging).\nManaged by Terraform: do not edit by hand.\n"
    error_message = "With service \"search\" and environment \"staging\", expected motd \"Welcome to search (staging).\\nManaged by Terraform: do not edit by hand.\\n\" (two lines, each ending with a newline, no indentation), got ${jsonencode(output.motd)}."
  }
}

run "env_file_without_debug_logging" {
  assert {
    condition     = output.env_file == "SERVICE=checkout\nPORT=8080\n"
    error_message = "With debug = false, expected env_file \"SERVICE=checkout\\nPORT=8080\\n\" (no empty lines), got ${jsonencode(output.env_file)}."
  }
}

run "env_file_with_debug_logging" {
  variables {
    service = "search"
    port    = 9200
    debug   = true
  }

  assert {
    condition     = output.env_file == "SERVICE=search\nPORT=9200\nLOG_LEVEL=debug\n"
    error_message = "With debug = true, expected env_file \"SERVICE=search\\nPORT=9200\\nLOG_LEVEL=debug\\n\", got ${jsonencode(output.env_file)}."
  }
}

run "hosts_file_has_one_line_per_host" {
  variables {
    hosts = {
      "cache-1" = "10.0.3.5"
      "api-1"   = "10.0.1.20"
      "api-2"   = "10.0.1.21"
    }
  }

  assert {
    condition     = output.hosts_file == "10.0.1.20 api-1\n10.0.1.21 api-2\n10.0.3.5 cache-1\n"
    error_message = "Expected hosts_file \"10.0.1.20 api-1\\n10.0.1.21 api-2\\n10.0.3.5 cache-1\\n\" (one line per host in name order, no indentation, no empty lines), got ${jsonencode(output.hosts_file)}."
  }
}

run "renders_the_nginx_template" {
  variables {
    service   = "search"
    port      = 9200
    upstreams = ["10.0.5.1", "10.0.5.2", "10.0.5.3"]
  }

  assert {
    condition     = output.nginx_conf == "# Rendered by Terraform for search. Do not edit by hand.\nupstream search {\n  server 10.0.5.1:9200;\n  server 10.0.5.2:9200;\n  server 10.0.5.3:9200;\n}\n\nserver {\n  listen 80;\n\n  location / {\n    proxy_pass http://search;\n  }\n}\n"
    error_message = "Expected the template rendered with service = \"search\", port = 9200 and servers = the three upstreams (\"  server 10.0.5.1:9200;\" and so on), got ${jsonencode(output.nginx_conf)}."
  }
}

run "encodes_the_container_definition_as_json" {
  variables {
    service     = "search"
    app_version = "2.0.1"
    port        = 9200
  }

  assert {
    condition     = output.container_definitions == "[{\"essential\":true,\"image\":\"registry.internal/search:2.0.1\",\"name\":\"search\",\"portMappings\":[{\"containerPort\":9200,\"protocol\":\"tcp\"}]}]"
    error_message = "Expected container_definitions [{\"essential\":true,\"image\":\"registry.internal/search:2.0.1\",\"name\":\"search\",\"portMappings\":[{\"containerPort\":9200,\"protocol\":\"tcp\"}]}] (a JSON string from jsonencode), got ${jsonencode(output.container_definitions)}."
  }
}

run "builds_cloud_init_user_data" {
  variables {
    service  = "search"
    packages = ["openjdk-21-jre", "curl", "jq"]
  }

  assert {
    condition     = output.user_data == "#cloud-config\n\"hostname\": \"search\"\n\"package_update\": true\n\"packages\":\n- \"openjdk-21-jre\"\n- \"curl\"\n- \"jq\"\n"
    error_message = "Expected user_data to be \"#cloud-config\\n\" followed by yamlencode of {hostname = \"search\", package_update = true, packages = [\"openjdk-21-jre\", \"curl\", \"jq\"]}, got ${jsonencode(output.user_data)}."
  }
}

run "lists_the_enabled_feature_flags" {
  variables {
    feature_flags_json = "{\"search_v2\": false, \"gift_cards\": true, \"fast_refunds\": true, \"legacy_api\": false}"
  }

  assert {
    condition     = jsonencode(output.enabled_features) == jsonencode(["fast_refunds", "gift_cards"])
    error_message = "With search_v2 and legacy_api off and gift_cards and fast_refunds on, expected enabled_features [\"fast_refunds\", \"gift_cards\"], got ${jsonencode(output.enabled_features)}."
  }
}
