#!/bin/bash

set -e

# ==========================================
# Configuration
# ==========================================

REPO_URL="https://github.com/koneWoumar/labs.git"
BRANCH="master"

# Répertoire exploitation
PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "=========================================="
echo " Mise à jour du projet LAB / EXPLOITATION"
echo "=========================================="

# Vérification de Git
if ! command -v git &> /dev/null; then
    echo "Erreur : Git n'est pas installé."
    exit 1
fi

# ==========================================
# Initialisation si nécessaire
# ==========================================

if [ ! -d "$PROJECT_DIR/.git" ]; then

    echo "[INFO] Initialisation du dépôt Git..."

    git -C "$PROJECT_DIR" init

    git -C "$PROJECT_DIR" remote add origin "$REPO_URL"

    git -C "$PROJECT_DIR" sparse-checkout init --cone

    git -C "$PROJECT_DIR" sparse-checkout set exploitation

    git -C "$PROJECT_DIR" fetch origin "$BRANCH"

    git -C "$PROJECT_DIR" checkout -B "$BRANCH" "origin/$BRANCH"

else

    echo "[INFO] Vérification de la configuration..."

    git -C "$PROJECT_DIR" remote set-url origin "$REPO_URL"

    git -C "$PROJECT_DIR" sparse-checkout init --cone

    git -C "$PROJECT_DIR" sparse-checkout set exploitation

    echo "[INFO] Récupération des dernières modifications..."

    git -C "$PROJECT_DIR" pull origin "$BRANCH"

fi

echo ""
echo "=========================================="
echo " Mise à jour terminée avec succès !"
echo "=========================================="

