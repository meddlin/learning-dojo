# The database, now in a module of its own (think aws_db_instance plus its
# parameter group, subnet group and alarms, all managed together).

resource "terraform_data" "this" {
  input = {
    name   = var.name
    engine = var.engine
  }
}
