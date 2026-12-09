# The platform's services. Try environment = "prod": your guard rails should stop
# the plan, because web asks for a single replica.
environment = "dev"

services = {
  api = {
    image = "registry.example.com/api:1.4.2"
  }
  web = {
    image    = "registry.example.com/web:2.0.1"
    public   = true
    replicas = 1
  }
  reports = {
    image   = "registry.example.com/reports:0.9.0"
    enabled = false
  }
}
