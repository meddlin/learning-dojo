# Input variables are a configuration's parameters.

# TODO: variable "name" (string, default "world")
# TODO: variable "team" (string, required: no default)
# TODO: variable "port" (number, default 8080)

output "greeting" {
  description = "Says hello to var.name."
  value       = null # TODO: "Hello, <name>!"
}

# TODO: output "team_greeting"  "<name> is on the <team> team."
# TODO: output "url"            "http://<name>.internal:<port>"
