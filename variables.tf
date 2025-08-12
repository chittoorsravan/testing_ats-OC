variable "opencats_db_user" {
  description = "OpenCATS MySQL username"
  type        = string
  default     = "opencats"
}

variable "opencats_db_pass" {
  description = "OpenCATS MySQL password"
  type        = string
  default     = "opencats_pass"
  sensitive   = true
}
