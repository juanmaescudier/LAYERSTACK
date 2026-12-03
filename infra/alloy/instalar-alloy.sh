#!/usr/bin/env bash
# Instala Grafana Alloy y lo configura para enviar el journal a Loki
# Uso: sudo bash instalar-alloy.sh   (con config.alloy en la misma carpeta)
set -euo pipefail

if [[ $EUID -ne 0 ]]; then
    echo "ERROR: ejecutar con sudo"
    exit 1
fi

CONFIG="$(dirname "$0")/config.alloy"
if [[ ! -f "$CONFIG" ]]; then
    echo "ERROR: falta config.alloy junto al script"
    exit 1
fi

# Repositorio de Grafana (si no esta ya)
if [[ ! -f /etc/apt/sources.list.d/grafana.list ]]; then
    mkdir -p /etc/apt/keyrings
    curl -fsSL https://apt.grafana.com/gpg.key | gpg --dearmor -o /etc/apt/keyrings/grafana.gpg
    echo "deb [signed-by=/etc/apt/keyrings/grafana.gpg] https://apt.grafana.com stable main" \
        > /etc/apt/sources.list.d/grafana.list
fi
# Con umask 027 (hardening) apt no podria leer la clave
for f in /etc/apt/keyrings/grafana.* /etc/apt/sources.list.d/grafana.list; do
    if [[ -f "$f" ]]; then chmod 644 "$f"; fi
done

apt-get -y -q -o DPkg::Lock::Timeout=300 update
apt-get -y -q -o DPkg::Lock::Timeout=300 install alloy

# Permiso para leer el journal
usermod -aG systemd-journal alloy

install -m 644 "$CONFIG" /etc/alloy/config.alloy
systemctl enable alloy
systemctl restart alloy
sleep 3
systemctl is-active alloy && echo "Alloy en marcha en $(hostname)"
