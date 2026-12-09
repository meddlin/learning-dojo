# Static site generator: pages, an index and a sitemap, rendered from the
# templates in templates/ and written under site/. The pages are in terraform.tfvars.

# TODO: a terraform block that requires hashicorp/local, version "~> 2.5"

variable "site_title" {
  description = "Shown on every page."
  type        = string
  default     = "Platform Handbook"
}

variable "base_url" {
  description = "Where the site is published, without a trailing slash."
  type        = string
  default     = "https://handbook.example.com"

  # TODO: validation: starts with "https://" and does not end with "/"
}

# TODO: variable "pages": a map, keyed by slug, of objects with title and body (strings),
#       weight (optional number, default 100) and draft (optional bool, default false).
#       Validations: slugs use lowercase letters, digits and hyphens and are not "index";
#       weights are whole numbers from 0 to 999.

locals {
  # TODO: the published pages (no drafts)
  # TODO: their slugs, ordered by weight, then by slug
}

# TODO: resource "local_file" "page": one per published page, site/<slug>.html
# TODO: resource "local_file" "index": site/index.html
# TODO: resource "local_file" "sitemap": site/sitemap.xml

output "page_order" {
  description = "Slugs of the published pages, in the order the index lists them."
  value       = null # TODO
}

output "files" {
  description = "Every file written under site/, sorted."
  value       = null # TODO
}

output "page_count" {
  description = "How many pages were published."
  value       = null # TODO
}
