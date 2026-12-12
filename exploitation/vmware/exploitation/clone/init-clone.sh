#!/usr/bin/env bash
# =============================================================================
# init-clone.sh : rend unique une VM Ubuntu clonée depuis la machine de base
#
# Ce que fait le script :
#   - change le nom d'hôte (+ /etc/hosts)
#   - régénère le machine-id (utilisé par DHCP, journald, etc.)
#   - régénère les clés SSH de l'hôte
#   - (optionnel) configure une IP statique via netplan
#   - désactive cloud-init s'il est présent (évite qu'il écrase la config)
#   - nettoie baux DHCP, historiques, journaux, graine aléatoire
#
# Usage :
#   sudo ./init-clone.sh -n servera
#   sudo ./init-clone.sh -n servera -a 192.168.100.20/24
#   sudo ./init-clone.sh -n servera -a 192.168.100.20/24 -g 192.168.100.10 -d 192.168.100.10 -i ens33
#
# Options :
#   -n  nouveau nom d'hôte (obligatoire)
#   -a  adresse IP statique au format IP/CIDR (sinon : DHCP, config inchangée)
#   -g  passerelle (optionnel, avec -a)
#   -d  serveurs DNS séparés par des virgules (optionnel, avec -a)
#   -i  interface réseau (par défaut : la première interface hors "lo")
# =============================================================================
set -euo pipefail
 
usage() {
  sed -n '2,/^# ====/p' "$0" | sed 's/^# \{0,1\}//' | head -n -1
  exit 1
}
 
[[ $EUID -eq 0 ]] || { echo "Erreur : lance ce script avec sudo ou en root."; exit 1; }
 
NEW_HOST=""; IP=""; GW=""; DNS=""; IFACE=""
while getopts "n:a:g:d:i:h" opt; do
  case "$opt" in
    n) NEW_HOST="$OPTARG" ;;
    a) IP="$OPTARG" ;;
    g) GW="$OPTARG" ;;
    d) DNS="$OPTARG" ;;
    i) IFACE="$OPTARG" ;;
    *) usage ;;
  esac
done
 
[[ -n "$NEW_HOST" ]] || usage
if ! [[ "$NEW_HOST" =~ ^[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?$ ]]; then
  echo "Erreur : nom d'hôte invalide (minuscules, chiffres et tirets uniquement)."
  exit 1
fi
if [[ -n "$IP" ]] && ! [[ "$IP" =~ ^([0-9]{1,3}\.){3}[0-9]{1,3}/[0-9]{1,2}$ ]]; then
  echo "Erreur : l'adresse doit être au format IP/CIDR, ex. 192.168.100.20/24."
  exit 1
fi
 
OLD_HOST=$(hostname)
echo "==> Réinitialisation du clone : $OLD_HOST -> $NEW_HOST"
 
# --- 1. Nom d'hôte ------------------------------------------------------------
echo "[1/6] Nom d'hôte"
hostnamectl set-hostname "$NEW_HOST"
if grep -q '^127\.0\.1\.1' /etc/hosts; then
  sed -i "s/^127\.0\.1\.1.*/127.0.1.1 $NEW_HOST/" /etc/hosts
else
  echo "127.0.1.1 $NEW_HOST" >> /etc/hosts
fi
 
# --- 2. machine-id ------------------------------------------------------------
echo "[2/6] machine-id"
rm -f /etc/machine-id /var/lib/dbus/machine-id
systemd-machine-id-setup
mkdir -p /var/lib/dbus
ln -sf /etc/machine-id /var/lib/dbus/machine-id
 
# --- 3. Clés SSH de l'hôte ----------------------------------------------------
echo "[3/6] Clés SSH de l'hôte"
if command -v sshd >/dev/null 2>&1; then
  rm -f /etc/ssh/ssh_host_*
  ssh-keygen -A >/dev/null
  systemctl restart ssh 2>/dev/null || systemctl restart sshd 2>/dev/null || true
else
  echo "      (openssh-server non installé, étape ignorée)"
fi
 
# --- 4. Réseau ----------------------------------------------------------------
echo "[4/6] Réseau"
# Anciennes règles udev liées à l'adresse MAC de la machine de base
rm -f /etc/udev/rules.d/70-persistent-net.rules
 
# cloud-init (s'il existe) réécrit hostname/netplan au boot : on le désactive
if [[ -d /etc/cloud ]]; then
  touch /etc/cloud/cloud-init.disabled
fi
 
if [[ -n "$IP" ]]; then
  if [[ -z "$IFACE" ]]; then
    for d in /sys/class/net/*; do
      n=${d##*/}
      if [[ "$n" != "lo" ]]; then IFACE="$n"; break; fi
    done
  fi
  [[ -n "$IFACE" ]] || { echo "Erreur : aucune interface réseau trouvée."; exit 1; }
 
  mkdir -p /root/netplan-backup
  mv /etc/netplan/*.yaml /root/netplan-backup/ 2>/dev/null || true
 
  {
    echo "network:"
    echo "  version: 2"
    echo "  ethernets:"
    echo "    $IFACE:"
    echo "      dhcp4: false"
    echo "      addresses: [$IP]"
    if [[ -n "$GW" ]]; then
      echo "      routes:"
      echo "        - to: default"
      echo "          via: $GW"
    fi
    if [[ -n "$DNS" ]]; then
      echo "      nameservers:"
      echo "        addresses: [${DNS//,/, }]"
    fi
  } > /etc/netplan/01-lab.yaml
  chmod 600 /etc/netplan/01-lab.yaml
  netplan generate
  echo "      IP statique $IP sur $IFACE (appliquée au redémarrage)"
else
  echo "      Config réseau inchangée (DHCP supposé)"
fi
 
# --- 5. Nettoyage -------------------------------------------------------------
echo "[5/6] Nettoyage"
rm -f /var/lib/systemd/random-seed
rm -f /var/lib/dhcp/*.leases /var/lib/dhcpcd/*.lease 2>/dev/null || true
rm -f /var/lib/NetworkManager/*lease* 2>/dev/null || true
rm -f /var/lib/systemd/network/*.lease 2>/dev/null || true
journalctl --rotate >/dev/null 2>&1 || true
journalctl --vacuum-time=1s >/dev/null 2>&1 || true
find /var/log -type f \( -name "*.gz" -o -name "*.[0-9]" \) -delete 2>/dev/null || true
for h in /root/.bash_history /home/*/.bash_history; do
  [[ -f "$h" ]] && : > "$h"
done
history -c 2>/dev/null || true
 
# --- 6. Récapitulatif ---------------------------------------------------------
echo "[6/6] Récapitulatif"
echo "      Hostname   : $(hostname)"
echo "      machine-id : $(cat /etc/machine-id)"
for d in /sys/class/net/*; do
  n=${d##*/}
  [[ "$n" == "lo" ]] && continue
  echo "      MAC $n : $(cat "$d/address")"
done
if [[ -f /etc/ssh/ssh_host_ed25519_key.pub ]]; then
  echo "      SSH        : $(ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub)"
fi
 
echo
read -r -p "Redémarrer maintenant pour tout appliquer ? [O/n] " rep
if [[ "${rep:-O}" =~ ^[OoYy]$ ]]; then
  systemctl reboot
else
  echo "Pense à redémarrer avant d'utiliser la VM."
fi
 
