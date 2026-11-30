#!/bin/bash
# User-data script, rendered by Terraform's templatefile().
# Variables injected by Terraform: tier_name, proxy_target
set -euxo pipefail

dnf update -y
dnf install -y httpd

systemctl enable httpd
systemctl start httpd

# IMDSv2: fetch instance id and AZ so you can see load balancing in action
TOKEN=$(curl -s -X PUT "http://169.254.169.254/latest/api/token" -H "X-aws-ec2-metadata-token-ttl-seconds: 21600")
INSTANCE_ID=$(curl -s -H "X-aws-ec2-metadata-token: $TOKEN" http://169.254.169.254/latest/meta-data/instance-id)
AZ=$(curl -s -H "X-aws-ec2-metadata-token: $TOKEN" http://169.254.169.254/latest/meta-data/placement/availability-zone)

cat > /var/www/html/index.html <<HTML
<!DOCTYPE html>
<html>
<head><title>${tier_name}</title></head>
<body style="font-family:Arial,sans-serif;text-align:center;margin-top:80px;">
  <h1>${tier_name}</h1>
  <p>Instance ID: <b>$INSTANCE_ID</b></p>
  <p>Availability Zone: <b>$AZ</b></p>
  <p>Refresh the page: the ALB rotates between healthy instances.</p>
</body>
</html>
HTML

# Web tier only: proxy /app/ to the internal ALB (application tier)
if [ -n "${proxy_target}" ]; then
  setsebool -P httpd_can_network_connect 1 || true
  cat > /etc/httpd/conf.d/app-proxy.conf <<CONF
ProxyPass "/app/" "http://${proxy_target}/"
ProxyPassReverse "/app/" "http://${proxy_target}/"
CONF
  sed -i 's#</body>#<p><a href="/app/">Call the Application Tier</a></p></body>#' /var/www/html/index.html
  systemctl restart httpd
fi
