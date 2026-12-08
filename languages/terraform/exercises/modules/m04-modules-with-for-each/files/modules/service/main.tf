# One containerised service (think aws_ecs_service with its task definition,
# or a Kubernetes Deployment).

resource "terraform_data" "deployment" {
  input = {
    name        = var.name
    environment = var.environment
    image       = var.image
    replicas    = var.replicas
    port        = var.port
  }
}
