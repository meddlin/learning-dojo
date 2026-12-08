# The security team reviews changes to this file in pull requests.
security_groups = {
  web = {
    description = "Public web servers"
    rules = [
      { direction = "ingress", protocol = "tcp", from_port = 443, to_port = 443, cidrs = ["0.0.0.0/0"] },
      { direction = "ingress", protocol = "tcp", from_port = 22, to_port = 22, cidrs = ["10.0.0.0/8", "192.168.10.0/24"] },
      { direction = "egress", protocol = "tcp", from_port = 0, to_port = 65535, cidrs = ["0.0.0.0/0"] },
    ]
  }
  db = {
    description = "PostgreSQL"
    rules = [
      { direction = "ingress", protocol = "tcp", from_port = 5432, to_port = 5432, cidrs = ["10.0.1.0/24"] },
    ]
  }
  batch = {
    rules = []
  }
}
