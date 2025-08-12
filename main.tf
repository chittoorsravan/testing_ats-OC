provider "aws" {
  region = "us-east-1"
}

terraform {
  backend "s3" {
    bucket         = "opencats-tf-state-bucket"
    key            = "terraform.tfstate"
    region         = "us-east-1"
    encrypt        = true
  }
}

# --- ACM resources temporarily disabled for initial infra deployment ---
/*
resource "aws_acm_certificate" "opencats_cert" {
  domain_name       = "ats.tmtitgroup.com"
  validation_method = "DNS"
}

resource "aws_route53_record" "acm_validation" {
  for_each = { for dvo in aws_acm_certificate.opencats_cert.domain_validation_options : dvo.resource_record_name => dvo }

  name    = each.value.resource_record_name
  type    = each.value.resource_record_type
  zone_id = "Z03103242XKMMMI4Q6CB1"
  records = [each.value.resource_record_value]
  ttl     = 60
}

resource "aws_acm_certificate_validation" "opencats_cert_validation" {
  certificate_arn         = aws_acm_certificate.opencats_cert.arn
  validation_record_fqdns = [for record in aws_route53_record.acm_validation : record.fqdn]
}
*/
# --- End ACM resources ---

# EC2 Instance for OpenCATS
resource "aws_instance" "opencats" {
  ami           = "ami-01e94f52f2511cbd5"
  instance_type = "t3.micro"
  vpc_security_group_ids = [aws_security_group.ec2_sg.id]
  user_data = file("${path.module}/setup-opencats.sh")
}

# Security Group for EC2
resource "aws_security_group" "ec2_sg" {
  name        = "opencats-ec2-sg"
  description = "Allow HTTP and HTTPS from anywhere"

  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# Route 53 record for subdomain
resource "aws_route53_record" "opencats_subdomain" {
  zone_id = "Z03103242XKMMMI4Q6CB1"
  name    = "ats.tmtitgroup.com"
  type    = "A"
  ttl     = 300
  records = [aws_instance.opencats.public_ip]
}

resource "aws_ebs_volume" "docker_data" {
  availability_zone = aws_instance.opencats.availability_zone
  size              = 20
  tags = {
    Name = "OpenCATS-Docker-Data"
  }
}

resource "aws_volume_attachment" "docker_data_attach" {
  device_name = "/dev/xvdf"
  volume_id   = aws_ebs_volume.docker_data.id
  instance_id = aws_instance.opencats.id
}

output "instance_public_ip" {
  description = "Public IP of the OpenCATS EC2 instance"
  value       = aws_instance.opencats.public_ip
}

output "opencats_access_url" {
  description = "Access URL for OpenCATS"
  value       = "https://${aws_instance.opencats.public_ip}"
}
