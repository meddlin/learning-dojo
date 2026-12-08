# An application service (think aws_ecs_service with its task definition):
# it runs inside a network and gets the database's address as configuration.

resource "terraform_data" "service" {
  input = {
    name              = var.name
    replicas          = var.replicas
    network_id        = var.network_id
    subnet_ids        = var.subnet_ids
    database_endpoint = var.database_endpoint
  }
}
