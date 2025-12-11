terraform {
  required_version = ">= 1.0"

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 5.0"
    }
  }
}

provider "google" {
  project = var.project_id
  region  = var.region
}

resource "google_storage_bucket" "octosaver_assets" {
  name          = "octosaver-assets"
  location      = var.region
  force_destroy = false

  uniform_bucket_level_access = true

  labels = {
    environment = var.environment
  }
}

resource "google_storage_bucket_iam_member" "public_read" {
  bucket = google_storage_bucket.octosaver_assets.name
  role   = "roles/storage.objectViewer"
  member = "allUsers"
}

# CDN Backend Bucket
resource "google_compute_backend_bucket" "octosaver_assets" {
  name        = "octosaver-assets-backend"
  bucket_name = google_storage_bucket.octosaver_assets.name
  enable_cdn  = true

  cdn_policy {
    cache_mode       = "CACHE_ALL_STATIC"
    default_ttl      = 3600
    max_ttl          = 86400
    client_ttl       = 3600
    negative_caching = true
  }
}

# URL Map
resource "google_compute_url_map" "octosaver_assets" {
  name            = "octosaver-assets-url-map"
  default_service = google_compute_backend_bucket.octosaver_assets.id
}

# HTTP Proxy
resource "google_compute_target_http_proxy" "octosaver_assets" {
  name    = "octosaver-assets-http-proxy"
  url_map = google_compute_url_map.octosaver_assets.id
}

# Google-managed SSL Certificate
resource "google_compute_managed_ssl_certificate" "octosaver_assets" {
  name = "octosaver-assets-cert"

  managed {
    domains = ["assets.octosaver.com"]
  }
}

# HTTPS Proxy
resource "google_compute_target_https_proxy" "octosaver_assets" {
  name             = "octosaver-assets-https-proxy"
  url_map          = google_compute_url_map.octosaver_assets.id
  ssl_certificates = [google_compute_managed_ssl_certificate.octosaver_assets.id]
}

# HTTPS Forwarding Rule (ephemeral IP - no fixed cost)
resource "google_compute_global_forwarding_rule" "octosaver_assets_https" {
  name                  = "octosaver-assets-https-rule"
  ip_protocol           = "TCP"
  port_range            = "443"
  target                = google_compute_target_https_proxy.octosaver_assets.id
  load_balancing_scheme = "EXTERNAL"
}
