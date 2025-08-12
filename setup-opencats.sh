#!/bin/bash
set -e
export DEBIAN_FRONTEND=noninteractive
sudo apt-get update
sudo apt-get install -y docker.io docker-compose
sudo systemctl enable docker
sudo systemctl start docker

# Format and mount EBS volume for Docker data
sudo mkfs.ext4 /dev/xvdf
sudo mkdir -p /mnt/data
sudo mount /dev/xvdf /mnt/data
sudo chown ubuntu:ubuntu /mnt/data

echo '/dev/xvdf /mnt/data ext4 defaults,nofail 0 2' | sudo tee -a /etc/fstab

# Create docker-compose.yml for OpenCATS with EBS-backed volumes
cat <<EOF | sudo tee /home/ubuntu/docker-compose.yml
version: '3.1'
services:
  db:
    image: mysql:5.7
    restart: always
    environment:
      MYSQL_ROOT_PASSWORD: rootpass
      MYSQL_DATABASE: opencats
      MYSQL_USER: opencats
      MYSQL_PASSWORD: opencats_pass
    volumes:
      - /mnt/data/db_data:/var/lib/mysql
  opencats:
    image: opencats/opencats:latest
    restart: always
    ports:
      - "80:80"
    environment:
      DB_HOST: db
      DB_NAME: opencats
      DB_USER: opencats
      DB_PASS: opencats_pass
    depends_on:
      - db
    volumes:
      - /mnt/data/opencats_attachments:/var/www/html/opencats/attachments
      - /mnt/data/opencats_upload:/var/www/html/opencats/upload
EOF

sudo mkdir -p /mnt/data/db_data /mnt/data/opencats_attachments /mnt/data/opencats_upload
sudo chown -R 999:999 /mnt/data/db_data # MySQL container user
sudo chown -R www-data:www-data /mnt/data/opencats_attachments /mnt/data/opencats_upload

sudo docker-compose -f /home/ubuntu/docker-compose.yml up -d
