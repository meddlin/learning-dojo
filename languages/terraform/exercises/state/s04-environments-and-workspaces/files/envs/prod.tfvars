# The prod environment: terraform apply -var-file=envs/prod.tfvars
# Give each environment its own state (a workspace, or its own backend): applying
# another environment's file to the same state turns one environment into the other.
environment = "prod"
