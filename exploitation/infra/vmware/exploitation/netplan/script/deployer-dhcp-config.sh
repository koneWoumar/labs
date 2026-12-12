#!/bin/sh

set -eu

MODEL="/home/lab/exploitation/netplan/modele/dhcp/dhcp-model.yaml"
DEST_DIR="/etc/netplan"

usage() {
    echo "Usage : $0 -i <interface> -p <prefixe>"
    echo
    echo "Options :"
    echo "  -i  Interface réseau (ex: ens55)"
    echo "  -p  Préfixe du fichier Netplan (ex: 20)"
    echo " exemple sudo ./deployer-dhcp-config.sh -i ens55 -p 20"
    echo "  -h  Affiche cette aide"
    exit 1
}

INTERFACE=""
FILE_PREFIX=""

if [ "$(id -u)" -ne 0 ]; then
    echo "Erreur : exécuter ce script avec sudo."
    exit 1
fi

while getopts "i:p:h" opt; do
    case "$opt" in
        i) INTERFACE="$OPTARG" ;;
        p) FILE_PREFIX="$OPTARG" ;;
        h) usage ;;
        *) usage ;;
    esac
done

if [ -z "$INTERFACE" ] || [ -z "$FILE_PREFIX" ]; then
    usage
fi

case "$INTERFACE" in
    *[!a-zA-Z0-9._-]*)
        echo "Erreur : interface invalide."
        exit 1
        ;;
esac

case "$FILE_PREFIX" in
    ''|*[!0-9]*)
        echo "Erreur : préfixe invalide."
        exit 1
        ;;
esac

if [ "${#FILE_PREFIX}" -gt 2 ] || [ "$FILE_PREFIX" -gt 99 ]; then
    echo "Erreur : préfixe compris entre 0 et 99."
    exit 1
fi

if [ ! -f "$MODEL" ]; then
    echo "Erreur : modèle introuvable : $MODEL"
    exit 1
fi

mkdir -p "$DEST_DIR"

DEST_FILE="${DEST_DIR}/${FILE_PREFIX}-dhcp.yaml"
TMP_FILE=$(mktemp "$DEST_DIR/.dhcp.XXXXXX")

trap 'rm -f "$TMP_FILE"' EXIT HUP INT TERM

sed "s/^    ens55:/    ${INTERFACE}:/" "$MODEL" > "$TMP_FILE"

if ! grep -q "^    ${INTERFACE}:$" "$TMP_FILE"; then
    echo "Erreur : personnalisation impossible."
    exit 1
fi

install -o root -g root -m 600 "$TMP_FILE" "$DEST_FILE"

echo
echo "======================================"
echo " Configuration DHCP déployée"
echo "======================================"
echo
echo "Fichier   : $DEST_FILE"
echo "Interface : $INTERFACE"
echo "Mode      : DHCP IPv4"
echo
echo "Contenu du fichier :"
echo "--------------------------------------"

cat "$DEST_FILE"

echo "--------------------------------------"
ls -l "$DEST_FILE"

echo
echo "Déploiement terminé."
