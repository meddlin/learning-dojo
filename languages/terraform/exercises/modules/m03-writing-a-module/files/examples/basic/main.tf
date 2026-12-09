# The smallest useful call of the module two folders up: only the required
# inputs, so every default is used. Module repositories keep examples like this
# next to their code: they show callers how to start, and tests can run them.
#
# Try it: terraform -chdir=examples/basic init, then terraform -chdir=examples/basic apply

module "web" {
  source = "../.."

  name        = "web"
  environment = "dev"
}

output "names" {
  description = "Names of the servers the module created."
  value       = module.web.names
}

output "instance_type" {
  description = "Instance type the servers use."
  value       = module.web.instance_type
}

output "servers" {
  description = "Every server, by name."
  value       = module.web.servers
}
