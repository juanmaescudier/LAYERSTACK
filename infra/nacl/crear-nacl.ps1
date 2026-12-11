$P   = "layerstack"
$VPC = "vpc-0d11361f9b72cc583"

# Anade una regla que permite trafico TCP o UDP
function Regla($acl, $num, $sentido, $proto, $desde, $hasta, $cidr) {
    aws ec2 create-network-acl-entry --profile $P --network-acl-id $acl --rule-number $num $sentido --protocol $proto --port-range "From=$desde,To=$hasta" --cidr-block $cidr --rule-action allow
}

# Crear los cuatro NACL
$app     = aws ec2 create-network-acl --profile $P --vpc-id $VPC --tag-specifications "ResourceType=network-acl,Tags=[{Key=Name,Value=layerstack-nacl-app}]" --query "NetworkAcl.NetworkAclId" --output text
$datos   = aws ec2 create-network-acl --profile $P --vpc-id $VPC --tag-specifications "ResourceType=network-acl,Tags=[{Key=Name,Value=layerstack-nacl-datos}]" --query "NetworkAcl.NetworkAclId" --output text
$gestion = aws ec2 create-network-acl --profile $P --vpc-id $VPC --tag-specifications "ResourceType=network-acl,Tags=[{Key=Name,Value=layerstack-nacl-gestion}]" --query "NetworkAcl.NetworkAclId" --output text
$publica = aws ec2 create-network-acl --profile $P --vpc-id $VPC --tag-specifications "ResourceType=network-acl,Tags=[{Key=Name,Value=layerstack-nacl-publica}]" --query "NetworkAcl.NetworkAclId" --output text

# Subred app (web)
Regla $app 100 --ingress tcp 9100 9100 10.0.4.0/24      # Prometheus
Regla $app 900 --ingress tcp 32768 65535 0.0.0.0/0     # respuestas
Regla $app 910 --ingress udp 32768 65535 0.0.0.0/0     # respuestas
Regla $app 100 --egress tcp 443 443 0.0.0.0/0          # SSM, apt, Docker, Cloudflare
Regla $app 110 --egress tcp 80 80 0.0.0.0/0            # apt
Regla $app 120 --egress udp 123 123 0.0.0.0/0          # NTP
Regla $app 130 --egress tcp 7844 7844 0.0.0.0/0        # Cloudflare Tunnel
Regla $app 140 --egress udp 7844 7844 0.0.0.0/0        # Cloudflare Tunnel
Regla $app 150 --egress tcp 5432 5432 10.0.3.0/24      # PostgreSQL
Regla $app 160 --egress tcp 3100 3100 10.0.4.0/24      # Loki
Regla $app 900 --egress tcp 32768 65535 10.0.4.0/24    # respuestas a Prometheus

# Subred datos (BD)
Regla $datos 100 --ingress tcp 5432 5432 10.0.2.0/24     # solo la web
Regla $datos 110 --ingress tcp 9100 9100 10.0.4.0/24     # Prometheus
Regla $datos 900 --ingress tcp 32768 65535 0.0.0.0/0     # respuestas
Regla $datos 910 --ingress udp 32768 65535 0.0.0.0/0     # respuestas
Regla $datos 100 --egress tcp 443 443 0.0.0.0/0          # SSM, apt, Docker, S3
Regla $datos 110 --egress tcp 80 80 0.0.0.0/0            # apt
Regla $datos 120 --egress udp 123 123 0.0.0.0/0          # NTP
Regla $datos 130 --egress tcp 3100 3100 10.0.4.0/24      # Loki
Regla $datos 900 --egress tcp 32768 65535 10.0.2.0/24    # respuestas a la web
Regla $datos 910 --egress tcp 32768 65535 10.0.4.0/24    # respuestas a Prometheus

# Subred gestion (monitor)
Regla $gestion 100 --ingress tcp 3100 3100 10.0.2.0/24     # Loki desde la web
Regla $gestion 110 --ingress tcp 3100 3100 10.0.3.0/24     # Loki desde la BD
Regla $gestion 900 --ingress tcp 32768 65535 0.0.0.0/0     # respuestas
Regla $gestion 910 --ingress udp 32768 65535 0.0.0.0/0     # respuestas
Regla $gestion 100 --egress tcp 443 443 0.0.0.0/0          # SSM, apt
Regla $gestion 110 --egress tcp 80 80 0.0.0.0/0            # apt
Regla $gestion 120 --egress udp 123 123 0.0.0.0/0          # NTP
Regla $gestion 130 --egress tcp 9100 9100 10.0.2.0/24      # Prometheus -> web
Regla $gestion 140 --egress tcp 9100 9100 10.0.3.0/24      # Prometheus -> BD
Regla $gestion 900 --egress tcp 32768 65535 10.0.2.0/24    # respuestas de Loki
Regla $gestion 910 --egress tcp 32768 65535 10.0.3.0/24    # respuestas de Loki

# Subred publica (NAT Gateway)
Regla $publica 100 --ingress tcp 443 443 10.0.0.0/16       # desde las privadas
Regla $publica 110 --ingress tcp 80 80 10.0.0.0/16
Regla $publica 120 --ingress udp 123 123 10.0.0.0/16
Regla $publica 130 --ingress tcp 7844 7844 10.0.2.0/24
Regla $publica 140 --ingress udp 7844 7844 10.0.2.0/24
Regla $publica 900 --ingress tcp 1024 65535 0.0.0.0/0      # respuestas de Internet
Regla $publica 910 --ingress udp 1024 65535 0.0.0.0/0
Regla $publica 100 --egress tcp 443 443 0.0.0.0/0          # hacia Internet
Regla $publica 110 --egress tcp 80 80 0.0.0.0/0
Regla $publica 120 --egress udp 123 123 0.0.0.0/0
Regla $publica 130 --egress tcp 7844 7844 0.0.0.0/0
Regla $publica 140 --egress udp 7844 7844 0.0.0.0/0
Regla $publica 900 --egress tcp 32768 65535 10.0.0.0/16    # respuestas a las privadas
Regla $publica 910 --egress udp 32768 65535 10.0.0.0/16

# Resultado
aws ec2 describe-network-acls --profile $P --filters "Name=tag:Name,Values=layerstack-nacl-*" --query "NetworkAcls[].[Tags[?Key=='Name']|[0].Value, NetworkAclId]" --output table
