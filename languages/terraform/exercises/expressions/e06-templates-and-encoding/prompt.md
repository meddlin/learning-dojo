# Templates and encoding

## Concept

Terraform often has to produce text that some other program reads: a boot script for a virtual machine, a configuration file, a JSON policy document. Exact text matters there, down to the last newline.

### Heredocs

A **heredoc** is a multi-line string. It starts with `<<` and a marker word of your choice (`EOT` is the convention) and ends at a line holding only that word:

```hcl
locals {
  unit = <<EOT
[Service]
ExecStart=/usr/local/bin/${var.app} --port ${var.port}
EOT
}
```

The result keeps every line as written, **including the newline at the end of the last line**. `<<-EOT` (with a dash) also removes the indentation shared by all lines, so the text can be indented with the code around it:

```hcl
locals {
  banner = <<-EOT
    Authorised use only.
    Contact ${var.owner} for access.
  EOT
}
# "Authorised use only.\nContact ops@example.com for access.\n"
```

### Directives

Inside any template string, `${ ... }` inserts a value, and `%{ ... }` controls what is produced:

```hcl
"%{ if var.tls }https%{ else }http%{ endif }://${var.host}"
```

```
%{ for name, port in var.ports ~}
${name}=${port}
%{ endfor ~}
```

A `~` next to the braces is a **strip marker**: it removes the whitespace, including newlines, on that side of the directive. Without the `~` above, the line holding `%{ for ... }` would leave an empty line behind on every pass of the loop. (`terraform fmt` writes directives without the inner spaces, as `%{for name, port in var.ports~}`; with or without them, they mean the same.)

Strip markers and `<<-EOT` do not mix well: the indentation is not removed reliably around a stripped directive. When a heredoc uses `%{ }` directives, write it with `<<EOT` and start its lines at column 0, as in the loop above, or move it into a template file. (`$${` and `%%{` produce a literal `${` or `%{`, for shell scripts that need them.)

### Template files

Longer templates live in their own files, by convention with a `.tftpl` extension. `templatefile(path, vars)` reads the file and renders it with the variables you pass in a map; inside, those names are used without `var.`, and nothing else from the configuration is visible:

```hcl
resource "aws_instance" "app" {
  ami           = var.ami_id
  instance_type = "t3.small"
  user_data = templatefile("${path.module}/templates/boot.sh.tftpl", {
    app_port = 8080
    peers    = ["10.0.1.11", "10.0.1.12"]
  })
}
```

`path.module` is the folder holding the configuration, so the path works wherever Terraform runs.

### Encoding

Building JSON or YAML by hand in a heredoc invites missing commas and wrong quotes. Build a Terraform value instead and let `jsonencode` or `yamlencode` write it:

```hcl
resource "aws_iam_policy" "read_assets" {
  name = "read-assets"
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = ["s3:GetObject"]
      Resource = "arn:aws:s3:::assets/*"
    }]
  })
}
```

`jsonencode` writes compact JSON with object keys in alphabetical order. `yamlencode` writes YAML with every string quoted (YAML readers do not mind). Going the other way, `jsondecode` and `yamldecode` turn text into a Terraform value you can index: `jsondecode(var.limits_json).max_connections`.

## Your task

`main.tf` declares these variables for you:

| Variable | Type | Default |
| --- | --- | --- |
| `service` | `string` | `"checkout"` |
| `environment` | `string` | `"prod"` |
| `port` | `number` | `8080` |
| `app_version` | `string` | `"1.4.2"` |
| `debug` | `bool` | `false` |
| `hosts` | `map(string)` | `{ "web-1" = "10.0.1.11", "web-2" = "10.0.1.12", "db-1" = "10.0.2.10" }` |
| `upstreams` | `list(string)` | `["10.0.1.11", "10.0.1.12"]` |
| `packages` | `list(string)` | `["nginx", "jq"]` |
| `feature_flags_json` | `string` | `{"new_checkout": true, "dark_mode": false, "beta_banner": true}` |

Your exercise folder also has `templates/upstream.conf.tftpl`, an nginx configuration template that expects three variables: `service`, `port` and `servers` (a list of IP addresses). Use it as it is: the tests render the original.

Add seven outputs. The text ones must match exactly, newlines included.

1. `motd`, from a heredoc with interpolation. With the defaults, two lines, each ending with a newline:

   ```
   Welcome to checkout (prod).
   Managed by Terraform: do not edit by hand.
   ```

2. `env_file`, from a heredoc with an `%{ if }` directive: the lines `SERVICE=<service>` and `PORT=<port>`, plus `LOG_LEVEL=debug` only when `debug` is true. Every line ends with a newline, and there are no empty lines. The defaults give `"SERVICE=checkout\nPORT=8080\n"`.

3. `hosts_file`, from a heredoc with a `%{ for }` directive: one `<ip> <name>` line per entry in `hosts`, in name order, each ending with a newline. The defaults give `"10.0.2.10 db-1\n10.0.1.11 web-1\n10.0.1.12 web-2\n"`.

4. `nginx_conf`: `templates/upstream.conf.tftpl` rendered with `service`, `port`, and `servers` set to `upstreams`. Its `upstream` block gets one `server <ip>:<port>;` line per upstream.

5. `container_definitions` (string): the JSON that an ECS task definition expects, made with `jsonencode`: a list with one object holding `name` (the service), `image` (`"registry.internal/<service>:<app_version>"`), `essential` (`true`) and `portMappings`, a list with one object `{ containerPort = <port>, protocol = "tcp" }`. The defaults give:

   ```
   [{"essential":true,"image":"registry.internal/checkout:1.4.2","name":"checkout","portMappings":[{"containerPort":8080,"protocol":"tcp"}]}]
   ```

6. `user_data` (string): cloud-init configuration for a virtual machine. The line `#cloud-config`, a newline, then `yamlencode` of an object with `hostname` (the service), `package_update` (`true`) and `packages` (the `packages` list). `yamlencode` ends its text with a newline already. The defaults give:

   ```
   #cloud-config
   "hostname": "checkout"
   "package_update": true
   "packages":
   - "nginx"
   - "jq"
   ```

7. `enabled_features` (list of strings): the names of the flags in `feature_flags_json` that are `true`, in name order: `["beta_banner", "new_checkout"]`.

## Try it

After a Run, look at the rendered text with `terraform output -raw nginx_conf` (and `-raw env_file`, `-raw user_data`): `-raw` prints a string as it is, without quotes and escapes.

Then remove one `~` from your `hosts_file` heredoc, Run again and compare. In `terraform console`, try `yamldecode(yamlencode({ a = [1, 2] }))` and `jsondecode(var.feature_flags_json)`.
