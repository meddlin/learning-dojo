# The staging environment: terraform apply -var-file=envs/staging.tfvars
# Give each environment its own state (a workspace, or its own backend): applying
# another environment's file to the same state turns one environment into the other.
environment = "staging"
