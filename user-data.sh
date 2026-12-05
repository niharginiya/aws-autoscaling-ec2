#!/bin/bash
# Install and start the Apache web server and the stress tool
dnf update -y
dnf install -y httpd stress-ng
systemctl enable --now httpd

# Read this instance's ID and Availability Zone (IMDSv2)
TOKEN=$(curl -s -X PUT "http://169.254.169.254/latest/api/token" \
  -H "X-aws-ec2-metadata-token-ttl-seconds: 21600")
IID=$(curl -s -H "X-aws-ec2-metadata-token: $TOKEN" \
  http://169.254.169.254/latest/meta-data/instance-id)
AZ=$(curl -s -H "X-aws-ec2-metadata-token: $TOKEN" \
  http://169.254.169.254/latest/meta-data/placement/availability-zone)

# Home page shows which instance answered the request
echo "<h1>Hello from Codtech Auto Scaling</h1><p>Instance: $IID</p><p>AZ: $AZ</p>" > /var/www/html/index.html

# Load test: starts 3 minutes after boot and runs for 15 minutes
sleep 180
nice -n 19 stress-ng --cpu 2 --cpu-load 80 --timeout 900s &
