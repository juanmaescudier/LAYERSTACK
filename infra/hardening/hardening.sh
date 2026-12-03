#!/usr/bin/env bash
# Hardening de las instancias de LayerStack (Ubuntu 24.04)
# Uso: sudo bash hardening.sh <bastion|web|db|monitor>
set -euo pipefail

ROL="${1:-}"
LOG="/var/log/layerstack-hardening.log"
export DEBIAN_FRONTEND=noninteractive

# Comprobaciones
if [[ $EUID -ne 0 ]]; then
    echo "ERROR: ejecutar con sudo"
    exit 1
fi

# Tuneles SSH: solo -L y solo hacia los puertos de cada servicio
case "$ROL" in
    bastion) TCP_FORWARDING="yes";   PERMIT_OPEN="any" ;;  # ProxyJump
    web)     TCP_FORWARDING="local"; PERMIT_OPEN="127.0.0.1:8000 localhost:8000" ;;  # Healthchecks
    monitor) TCP_FORWARDING="local"; PERMIT_OPEN="127.0.0.1:3000 localhost:3000 127.0.0.1:9090 localhost:9090" ;;  # Grafana y Prometheus
    db)      TCP_FORWARDING="no";    PERMIT_OPEN="none" ;;
    *) echo "ERROR: rol no valido (bastion | web | db | monitor)"; exit 1 ;;
esac

if ! curl -s -m 5 https://checkip.amazonaws.com >/dev/null; then
    echo "ERROR: sin salida a Internet"
    exit 1
fi

exec > >(tee -a "$LOG") 2>&1
echo "== Hardening de $(hostname) ($ROL) - $(date) =="

# 1. Actualizaciones
echo "--> Actualizaciones"
APT="apt-get -y -q -o DPkg::Lock::Timeout=300"  # espera si apt esta ocupado
$APT update
$APT upgrade -o Dpkg::Options::="--force-confold"
$APT install fail2ban python3-systemd auditd unattended-upgrades lynis

cat > /etc/apt/apt.conf.d/20auto-upgrades <<'EOF'
APT::Periodic::Update-Package-Lists "1";
APT::Periodic::Unattended-Upgrade "1";
EOF

# 2. SSH (01- para que se lea antes que los ficheros de AWS)
echo "--> SSH"
SSHD_CONF="/etc/ssh/sshd_config.d/01-layerstack-hardening.conf"
cat > "$SSHD_CONF" <<EOF
PermitRootLogin no
PasswordAuthentication no
KbdInteractiveAuthentication no
PubkeyAuthentication yes
MaxAuthTries 3
MaxSessions 2
LoginGraceTime 30
X11Forwarding no
AllowAgentForwarding no
AllowTcpForwarding $TCP_FORWARDING
PermitOpen $PERMIT_OPEN
TCPKeepAlive no
ClientAliveInterval 300
ClientAliveCountMax 2
LogLevel VERBOSE
Banner /etc/issue.net
EOF
chmod 644 "$SSHD_CONF"

# 3. Aviso legal
BANNER="Sistema de LayerStack S.L. Acceso restringido al personal autorizado.
Todas las conexiones y acciones quedan registradas."
echo "$BANNER" > /etc/issue
echo "$BANNER" > /etc/issue.net

# Si la config de SSH tiene errores, se deshace
if sshd -t; then
    systemctl reload ssh
else
    echo "ERROR en la config de SSH, se deshace"
    rm -f "$SSHD_CONF"
    exit 1
fi

# 4. fail2ban (se ignora la red interna para no bloquear el bastion)
echo "--> fail2ban"
cat > /etc/fail2ban/jail.d/layerstack.local <<'EOF'
[sshd]
enabled  = true
backend  = systemd
maxretry = 5
findtime = 10m
bantime  = 1h
ignoreip = 127.0.0.1/8 ::1 10.0.0.0/16
EOF
systemctl enable --now fail2ban
systemctl restart fail2ban

# 5. auditd: cambios en usuarios, sudo y SSH, y comandos como root
echo "--> auditd"
cat > /etc/audit/rules.d/layerstack.rules <<'EOF'
-w /etc/passwd -p wa -k identidad
-w /etc/group -p wa -k identidad
-w /etc/shadow -p wa -k identidad
-w /etc/sudoers -p wa -k sudoers
-w /etc/sudoers.d/ -p wa -k sudoers
-w /etc/ssh/sshd_config -p wa -k ssh
-w /etc/ssh/sshd_config.d/ -p wa -k ssh
-a always,exit -F arch=b64 -S execve -F euid=0 -F auid>=1000 -F auid!=unset -k comandos_root
EOF
systemctl enable --now auditd
augenrules --load

# 6. Kernel (ip_forward no se toca, lo usa Docker)
echo "--> Kernel"
cat > /etc/sysctl.d/60-layerstack-hardening.conf <<'EOF'
net.ipv4.conf.all.accept_redirects = 0
net.ipv4.conf.default.accept_redirects = 0
net.ipv6.conf.all.accept_redirects = 0
net.ipv6.conf.default.accept_redirects = 0
net.ipv4.conf.all.send_redirects = 0
net.ipv4.conf.default.send_redirects = 0
net.ipv4.conf.all.accept_source_route = 0
net.ipv4.conf.default.accept_source_route = 0
net.ipv4.conf.all.log_martians = 1
net.ipv4.conf.default.log_martians = 1
net.ipv4.conf.all.rp_filter = 1
net.ipv4.conf.default.rp_filter = 1
net.ipv4.tcp_syncookies = 1
net.ipv4.icmp_echo_ignore_broadcasts = 1
kernel.kptr_restrict = 2
kernel.dmesg_restrict = 1
kernel.sysrq = 0
fs.suid_dumpable = 0
EOF
sysctl --system >/dev/null

# Sin core dumps
echo "* hard core 0" > /etc/security/limits.d/90-layerstack-nocore.conf

# 7. Protocolos y USB sin uso
echo "--> Modulos"
cat > /etc/modprobe.d/layerstack-blacklist.conf <<'EOF'
install dccp /bin/false
install sctp /bin/false
install rds /bin/false
install tipc /bin/false
install usb-storage /bin/false
blacklist dccp
blacklist sctp
blacklist rds
blacklist tipc
blacklist usb-storage
EOF

# 8. umask
echo "--> umask"
sed -i 's/^UMASK.*/UMASK\t\t027/' /etc/login.defs

# 9. Lynis despues
echo "--> Lynis"
lynis audit system --quick --no-colors >/dev/null
USUARIO="${SUDO_USER:-root}"
cp /var/log/lynis-report.dat "/home/$USUARIO/lynis-despues-$ROL.dat"
chown "$USUARIO:" "/home/$USUARIO/lynis-despues-$ROL.dat"
echo "== Terminado =="
grep hardening_index /var/log/lynis-report.dat
[[ -f /var/run/reboot-required ]] && echo "AVISO: hace falta reiniciar (sudo reboot)"
echo "Comprobar en otra ventana que se puede entrar por SSH antes de cerrar esta"
