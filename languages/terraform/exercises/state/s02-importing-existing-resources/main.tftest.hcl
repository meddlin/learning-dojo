# The first run block imports the objects into empty state. Values that differ from the ones
# below mean Terraform made new objects instead of adopting the existing ones.

run "imports_the_existing_api_port" {
  assert {
    condition     = output.api_port == 8443
    error_message = "Expected api_port to be the number 8443 (the result attribute), the port that already exists; got ${jsonencode(output.api_port)}. A different number means Terraform created a new object instead of adopting the old one: check the import block, and that min and max match the import id (a mismatch forces replacement)."
  }
}

run "api_port_keeps_its_range" {
  assert {
    condition     = random_integer.api_port.min == 8000 && random_integer.api_port.max == 8999
    error_message = "Expected random_integer.api_port to have min = 8000 and max = 8999, as in the import id \"8443,8000,8999\"; got min = ${jsonencode(random_integer.api_port.min)}, max = ${jsonencode(random_integer.api_port.max)}."
  }
}

run "keeps_the_existing_bucket_suffix" {
  assert {
    condition     = output.bucket_name == "acme-logs-q7zk2m"
    error_message = "Expected bucket_name \"acme-logs-q7zk2m\", built from the imported suffix; got ${jsonencode(output.bucket_name)}. Another suffix means random_string.bucket_suffix was created or replaced: it needs an import block, and its arguments must match what import records (let terraform plan -generate-config-out show you)."
  }
}

run "imports_every_existing_worker_port" {
  assert {
    condition     = jsonencode(output.worker_ports) == jsonencode({ blue = 9001, canary = 9050, green = 9002 })
    error_message = "Expected worker_ports to be {blue = 9001, canary = 9050, green = 9002}, the imported port numbers (result, not id); got ${jsonencode(output.worker_ports)}."
  }
}

run "applying_again_changes_nothing" {
  assert {
    condition     = output.api_port == run.imports_the_existing_api_port.api_port && output.bucket_name == run.imports_the_existing_api_port.bucket_name
    error_message = "Once the objects are in state the import blocks do nothing, so another apply should keep api_port ${jsonencode(run.imports_the_existing_api_port.api_port)} and bucket_name ${jsonencode(run.imports_the_existing_api_port.bucket_name)}; got ${jsonencode(output.api_port)} and ${jsonencode(output.bucket_name)}."
  }

  assert {
    condition     = jsonencode(output.worker_ports) == jsonencode(run.imports_the_existing_api_port.worker_ports)
    error_message = "Once the objects are in state the import blocks do nothing, so another apply should keep worker_ports ${jsonencode(run.imports_the_existing_api_port.worker_ports)}; got ${jsonencode(output.worker_ports)}."
  }
}
