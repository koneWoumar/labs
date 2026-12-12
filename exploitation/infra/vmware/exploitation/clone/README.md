# init-clone.sh

Script de réinitialisation d'une VM **Ubuntu** clonée depuis une machine de base (VMware).
Il rend le clone unique : nom d'hôte, `machine-id`, clés SSH, IP statique, nettoyage.

> À lancer **une seule fois**, juste après le clonage.

---

## Sommaire

1. [Ce que fait le script](#ce-que-fait-le-script)
2. [Prérequis](#prérequis)
3. [Installation sur la machine de base](#installation-sur-la-machine-de-base)
4. [Utilisation](#utilisation)
5. [Options](#options)
6. [Exemples](#exemples)
7. [Vérification](#vérification)
8. [Ajouter des interfaces réseau manuellement](#ajouter-des-interfaces-réseau-manuellement)
9. [Dépannage](#dépannage)

---

## Ce que fait le script

| # | Étape | Détail |
|---|-------|--------|
| 1 | Nom d'hôte | `hostnamectl set-hostname` + mise à jour de la ligne `127.0.1.1` dans `/etc/hosts` |
| 2 | machine-id | Supprime et régénère `/etc/machine-id` (utilisé par DHCP, journald…) |
| 3 | Clés SSH | Supprime `/etc/ssh/ssh_host_*`, les régénère et redémarre le service SSH |
| 4 | Réseau | Supprime les règles udev persistantes, désactive cloud-init, configure (optionnel) une IP statique via netplan |
| 5 | Nettoyage | Baux DHCP, graine aléatoire, journaux, historiques bash |
| 6 | Récapitulatif | Affiche hostname, machine-id, MAC et empreinte SSH, puis propose de redémarrer |

---

## Prérequis

- Ubuntu (testé dans l'esprit d'Ubuntu Server, avec netplan et systemd)
- Droits root (`sudo`)
- VM clonée avec VMware en **clone complet** (full clone), machine de base éteinte au moment du clonage
- Au premier démarrage du clone, si VMware demande « déplacée ou copiée », répondre **« I copied it »** (nouvelle adresse MAC)

---

## Installation sur la machine de base

À faire **une fois**, avant de cloner, pour que chaque clone embarque le script :

```bash
sudo cp init-clone.sh /usr/local/sbin/init-clone.sh
sudo chmod +x /usr/local/sbin/init-clone.sh
```

Conseil : laisse la machine de base en **DHCP**, pour éviter que tous les clones n'aient la même IP avant le passage du script.

---

## Utilisation

```bash
sudo init-clone.sh -n <nom_hote> [-a <ip/cidr>] [-g <passerelle>] [-d <dns1,dns2>] [-i <interface>]
```

Le script demande à la fin s'il doit redémarrer. Répondre `O` (ou Entrée) pour appliquer toute la configuration.

---

## Options

| Option | Obligatoire | Description |
|--------|:-----------:|-------------|
| `-n` | oui | Nouveau nom d'hôte (minuscules, chiffres et tirets uniquement) |
| `-a` | non | Adresse IP statique au format `IP/CIDR`, ex. `192.168.100.20/24`. Sans cette option, la configuration réseau n'est pas modifiée |
| `-g` | non | Passerelle par défaut (utile avec `-a`) |
| `-d` | non | Serveurs DNS séparés par des virgules (utile avec `-a`) |
| `-i` | non | Interface réseau à configurer. Par défaut : la première interface hors `lo` |
| `-h` | non | Affiche l'aide |

---

## Exemples

**Changer uniquement l'identité (réseau en DHCP) :**

```bash
sudo init-clone.sh -n servera
```

**Avec IP statique, sans passerelle ni DNS** (ex. client qui passe par un proxy) :

```bash
sudo init-clone.sh -n servera -a 192.168.100.20/24
```

**Avec IP statique, passerelle et DNS :**

```bash
sudo init-clone.sh -n serverb -a 192.168.100.10/24 -g 192.168.0.1 -d 1.1.1.1,9.9.9.9
```

**Machine à plusieurs cartes : choisir l'interface principale :**

```bash
sudo init-clone.sh -n servera -a 192.168.100.20/24 -i ens33
```

---

## Vérification

Après le redémarrage :

```bash
hostnamectl           # nom d'hôte
cat /etc/machine-id   # doit différer de la machine de base et des autres clones
ip -br a              # adresses IP
ip -br link           # adresses MAC (doivent être uniques)
```

Côté poste client, l'empreinte SSH a changé. Si SSH affiche `REMOTE HOST IDENTIFICATION HAS CHANGED` :

```bash
ssh-keygen -R <ip_ou_nom_de_la_vm>
```

---

## Ajouter des interfaces réseau manuellement

Le script ne configure **qu'une seule interface** (celle donnée par `-i`). Avec `-a`, il crée `/etc/netplan/01-lab.yaml` et déplace les autres fichiers netplan vers `/root/netplan-backup/`.

Pour ajouter d'autres interfaces **après** le script :

1. Ajouter la carte réseau dans VMware (Settings → Add → Network Adapter) et choisir le bon réseau.
2. Repérer son nom dans la VM : `ip -br link` (ex. `ens36`).
3. Créer un fichier séparé :

   ```bash
   sudo nano /etc/netplan/02-lan2.yaml
   ```

   ```yaml
   network:
     version: 2
     ethernets:
       ens36:
         dhcp4: false
         addresses: [10.10.10.20/24]
   ```

   Pas de passerelle sur les interfaces secondaires : une seule route par défaut doit exister.

4. Appliquer :

   ```bash
   sudo chmod 600 /etc/netplan/02-lan2.yaml
   sudo netplan try
   ```

> ⚠️ Ne relance pas `init-clone.sh` sur une VM déjà personnalisée : il déplacerait aussi tes fichiers `02-*.yaml`.

---

## Dépannage

| Problème | Cause probable | Solution |
|----------|----------------|----------|
| `Erreur : lance ce script avec sudo` | Lancé sans droits root | Utiliser `sudo` |
| `nom d'hôte invalide` | Majuscules, underscores, espaces | Utiliser `a-z`, `0-9` et `-` |
| `l'adresse doit être au format IP/CIDR` | Masque oublié | Écrire `192.168.100.20/24` et non `192.168.100.20` |
| Deux clones ont la même IP | Base en IP statique, script lancé sans `-a` | Relancer avec `-a` sur l'un des clones, ou mettre la base en DHCP |
| Le hostname revient à l'ancien au boot | cloud-init a repris la main | Vérifier que `/etc/cloud/cloud-init.disabled` existe |
| Une interface n'a plus d'IP après le script | Son fichier netplan a été déplacé | Récupérer-le dans `/root/netplan-backup/` ou le recréer (voir section précédente) |
| Perte de connexion SSH après `netplan apply` | Mauvaise IP ou passerelle | Utiliser `netplan try` ou la console VMware pour corriger |
| Une IP du DHCP est identique entre clones | Ancien bail conservé | Vérifier le `machine-id` et la MAC (`ip -br link`), puis redémarrer |

---

## Notes

- Ce script est pensé pour des **VM de lab**. Il désactive cloud-init, vide les historiques bash et supprime les journaux.
- La nouvelle IP statique s'applique **au redémarrage** (pas d'application immédiate, pour ne pas couper la session SSH en cours).
- Les anciens fichiers netplan sont sauvegardés dans `/root/netplan-backup/`.
