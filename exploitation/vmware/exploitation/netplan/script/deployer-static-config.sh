#!/bin/bash

set -euo pipefail

MODEL="/home/lab/exploitation/netplan/modele/static/host-only.yaml"
DEST_DIR="/etc/netplan"

usage() {
    echo "Usage : $0 -i <interface> -n <reseau/prefixe> -p <prefixe_fichier>"
    echo
    echo "Options :"
    echo "  -i  Interface réseau (ex: ens55)"
    echo "  -n  Réseau IPv4/CIDR (ex: 192.168.55/24)"
    echo "  -p  Préfixe du fichier Netplan (ex: 10)"
    echo "  exemple : $0 -i ens55 -n 192.168.55/24 -p 10"
    echo "  -h  Affiche cette aide"
    exit 1
}

INTERFACE=""
NETWORK=""
FILE_PREFIX=""

# Vérification root
if [[ $EUID -ne 0 ]]; then
    echo "Erreur : ce script doit être exécuté avec sudo."
    exit 1
fi

# Récupération des paramètres
while getopts ":i:n:p:h" opt; do
    case "$opt" in
        i) INTERFACE="$OPTARG" ;;
        n) NETWORK="$OPTARG" ;;
        p) FILE_PREFIX="$OPTARG" ;;
        h) usage ;;
        *) usage ;;
    esac
done

# Vérification des paramètres obligatoires
[[ -n "$INTERFACE" && -n "$NETWORK" && -n "$FILE_PREFIX" ]] || usage

# Validation interface
if [[ ! "$INTERFACE" =~ ^[a-zA-Z0-9._-]+$ ]]; then
    echo "Erreur : nom d'interface invalide."
    exit 1
fi

# Validation réseau IPv4/CIDR
if [[ ! "$NETWORK" =~ ^([0-9]{1,3}\.){3}[0-9]{1,3}/[0-9]{1,2}$ ]]; then
    echo "Erreur : adresse IPv4 invalide (ex: 192.168.55.20/24)."
    exit 1
fi


IP_BASE="${NETWORK%/*}"
CIDR="${NETWORK#*/}"


IFS='.' read -r OCTET1 OCTET2 OCTET3 OCTET4 <<< "$IP_BASE"

for octet in "$OCTET1" "$OCTET2" "$OCTET3" "$OCTET4"; do
    if (( 10#$octet > 255 )); then
        echo "Erreur : adresse IPv4 invalide."
        exit 1
    fi
done


# Validation préfixe fichier
if [[ ! "$FILE_PREFIX" =~ ^[0-9]{1,2}$ ]] ||
   (( 10#$FILE_PREFIX > 99 )); then
    echo "Erreur : préfixe fichier invalide (00 à 99)."
    exit 1
fi


# Vérification modèle
if [[ ! -f "$MODEL" ]]; then
    echo "Erreur : modèle introuvable : $MODEL"
    exit 1
fi

mkdir -p "$DEST_DIR"

# Construction de la configuration
IP="${IP_BASE}/${CIDR}"
DEST_FILE="${DEST_DIR}/${FILE_PREFIX}-host-only.yaml"

# Fichier temporaire
TMP_FILE=$(mktemp "$DEST_DIR/.host-only.XXXXXX")
trap 'rm -f "$TMP_FILE"' EXIT

# Personnalisation du modèle
sed \
    -e "s/^    ens32:/    ${INTERFACE}:/" \
    -e "s|192\.168\.1\.10/24|${IP}|" \
    "$MODEL" > "$TMP_FILE"

# Vérification des substitutions
if ! grep -qE "^    ${INTERFACE}:$" "$TMP_FILE" ||
   ! grep -qF "$IP" "$TMP_FILE"; then
    echo "Erreur : personnalisation du modèle impossible."
    exit 1
fi

# Déploiement avec les permissions Netplan
install -o root -g root -m 600 "$TMP_FILE" "$DEST_FILE"

echo
echo "======================================"
echo " Configuration Netplan déployée"
echo "======================================"
echo
echo "Fichier    : $DEST_FILE"
echo "Interface  : $INTERFACE"
echo "Adresse IP : $IP"
echo
echo "Contenu du fichier :"
echo "--------------------------------------"

cat "$DEST_FILE"

echo "--------------------------------------"
echo
echo "Déploiement terminé."

