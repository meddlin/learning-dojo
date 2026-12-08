# A static site generator: pages, an index and a sitemap, rendered from
# templates and written under site/ with the local provider.

terraform {
  required_providers {
    local = {
      source  = "hashicorp/local"
      version = "~> 2.5"
    }
  }
}

variable "site_title" {
  description = "Shown on every page."
  type        = string
  default     = "Platform Handbook"
}

variable "base_url" {
  description = "Where the site is published, without a trailing slash."
  type        = string
  default     = "https://handbook.example.com"

  validation {
    condition     = startswith(var.base_url, "https://") && !endswith(var.base_url, "/")
    error_message = "base_url must start with https:// and must not end with a slash."
  }
}

variable "pages" {
  description = "The pages, keyed by slug (the file name without .html)."
  type = map(object({
    title  = string
    body   = string
    weight = optional(number, 100)
    draft  = optional(bool, false)
  }))

  validation {
    condition     = alltrue([for slug in keys(var.pages) : can(regex("^[a-z0-9][a-z0-9-]*$", slug)) && slug != "index"])
    error_message = "Page slugs use lowercase letters, digits and hyphens, and \"index\" is taken by the index page."
  }

  validation {
    condition     = alltrue([for p in values(var.pages) : p.weight >= 0 && p.weight <= 999 && floor(p.weight) == p.weight])
    error_message = "A page's weight must be a whole number from 0 to 999."
  }
}

locals {
  site_dir = "${path.module}/site"

  published = { for slug, p in var.pages : slug => p if !p.draft }

  # Strings sort character by character, so the weight is padded: "009" comes
  # before "010". values() lists a map's values in the order of its keys.
  page_order = values({ for slug, p in local.published : format("%03d-%s", p.weight, slug) => slug })

  urls = concat(["${var.base_url}/"], [for slug in local.page_order : "${var.base_url}/${slug}.html"])
}

resource "local_file" "page" {
  for_each = local.published

  filename = "${local.site_dir}/${each.key}.html"
  content = templatefile("${path.module}/templates/page.html.tftpl", {
    site_title = var.site_title
    title      = each.value.title
    body       = each.value.body
  })
}

resource "local_file" "index" {
  filename = "${local.site_dir}/index.html"
  content = templatefile("${path.module}/templates/index.html.tftpl", {
    site_title = var.site_title
    pages      = [for slug in local.page_order : { slug = slug, title = local.published[slug].title }]
  })
}

resource "local_file" "sitemap" {
  filename = "${local.site_dir}/sitemap.xml"
  content  = templatefile("${path.module}/templates/sitemap.xml.tftpl", { urls = local.urls })
}

output "page_order" {
  description = "Slugs of the published pages, in the order the index lists them."
  value       = local.page_order
}

output "files" {
  description = "Every file written under site/, sorted."
  value = sort(concat(
    [for f in local_file.page : basename(f.filename)],
    [basename(local_file.index.filename), basename(local_file.sitemap.filename)],
  ))
}

output "page_count" {
  description = "How many pages were published."
  value       = length(local_file.page)
}
