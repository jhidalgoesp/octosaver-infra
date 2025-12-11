output "bucket_name" {
  description = "Name of the GCS bucket"
  value       = google_storage_bucket.octosaver_assets.name
}

output "bucket_url" {
  description = "URL of the GCS bucket"
  value       = google_storage_bucket.octosaver_assets.url
}

output "cdn_ip_address" {
  description = "CDN IP address (ephemeral) - point assets.octosaver.com here"
  value       = google_compute_global_forwarding_rule.octosaver_assets_https.ip_address
}
