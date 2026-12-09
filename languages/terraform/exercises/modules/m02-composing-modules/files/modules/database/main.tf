# A managed database (think aws_db_instance with its aws_db_subnet_group).

resource "terraform_data" "instance" {
  input = {
    name       = var.name
    engine     = var.engine
    port       = var.port
    subnet_ids = var.subnet_ids
  }
}

locals {
  # Like a real database endpoint, it includes a part that is only known once
  # the database exists, so nobody can write it down in advance.
  endpoint = "${var.name}.${substr(terraform_data.instance.id, 0, 8)}.db.internal:${var.port}"
}
