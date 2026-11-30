# ABOUT DNS

## Why using a proxy serveur





## TP to explore proxy usage


### 1 - Architecture generale

Dans ce tp, on met en exergue les notions de route, route par defaut.

Soit cette architecture suivantes. Notre objectif est de permettre au client d'envoyer des paquets sur internet.


Architecture mis en exergue pour la comm avec deux reseau different
```text
                         INTERNET
                            │
                         ┌─────┐
                         │ BOX │
                         └──┬──┘
                            │
                    192.168.1.0/24
                            │
              ┌─────────────┴─────────────┐
              │                           │
          Ton PC                     servera
                                      ens192
                                  192.168.1.132
                                      │
                                      │
                               ens32 / Host-only
                                  192.168.2.10
                                      │
                                      │
                                  192.168.2.0/24
                                      │
                                      │
                                   client
                                  192.168.2.20
```

### 2 - Configuration des reseaux

Pour la configuration reseau, nous utilisons netplan pour generer la configuration des interfaces reseaux.

- Le pc et sera sont dans le reseau brigde avec VMware, donc ils reçoivent directement leur adressage de l'interface lié à la boxe via les services du dhcp

- Le servera est configuré comme suite pour son adressage avec l'interface lié au reseau host-only :

```YAML
network:
  version: 2

  ethernets:
    ens32:
      dhcp4: false
      addresses:
        - 192.168.2.10/24
          #match:
          #macaddress: 00:0c:29:95:c2:cb
          #set-name: ens32

      nameservers:
        addresses:
          - 192.168.1.132
            #search:
          #- arrow.local
            #routes:
            #- to: 192.168.1.0/24
            #via: 192.168.2.11
```
Application de la configuragtion :

```bash
sudo netplan generate
sudo netplan apply
```

Verification de la configuration :

```bash
# la commande 'ip a' donne :

3: ens32: <BROADCAST,MULTICAST,UP,LOWER_UP> mtu 1500 qdisc fq_codel state UP group default qlen 1000
    link/ether 00:0c:29:95:c2:cb brd ff:ff:ff:ff:ff:ff
    altname enp2s0
    inet 192.168.2.20/24 brd 192.168.2.255 scope global ens32
       valid_lft forever preferred_lft forever
    inet6 fe80::20c:29ff:fe95:c2cb/64 scope link 
       valid_lft forever preferred_lft forever

# la commande "ip route" donne
lab@client:~$ ip route
default via 192.168.2.10 dev ens32 proto static 
192.168.2.0/24 dev ens32 proto kernel scope link src 192.168.2.20 
```
On voit bien qu'il y'a la route par defaut qui est defini automatiquement par l'adressage.



- Le client est configuré comme suite pour son adressage avec l'interface lié au reseau host-only :

```YAML
network:
  version: 2
  ethernets:
    ens32:
      dhcp4: false
      addresses:
        - 192.168.2.20/24
      nameservers:
        addresses:
          - 192.168.1.132
        search:
          - arrow.local
      routes:
        - to: default
          via: 192.168.2.10
```

Pour appliquer ces configuration, on fait :

```bash
sudo netplan generate
sudo netplan apply
```

On verifie la configuration :

```bash
3: ens32: <BROADCAST,MULTICAST,UP,LOWER_UP> mtu 1500 qdisc fq_codel state UP group default qlen 1000
    link/ether 00:0c:29:95:c2:cb brd ff:ff:ff:ff:ff:ff
    altname enp2s0
    inet 192.168.2.20/24 brd 192.168.2.255 scope global ens32
       valid_lft forever preferred_lft forever
    inet6 fe80::20c:29ff:fe95:c2cb/64 scope link 
       valid_lft forever preferred_lft forever
lab@client:~$ ip route
default via 192.168.2.10 dev ens32 proto static 
192.168.2.0/24 dev ens32 proto kernel scope link src 192.168.2.20 
lab@client:~$ 
```
ON voit que la route par defaut est bien defini automatiquement.


### 3 - Comment permettre au client d'aller sur la boxe ?

L'architecture simplifie de notre tp se presente comme suite :


```text
                    servera
             ┌──────────────────┐
             │                  │
client ─────►│ ens32            │
192.168.2.20 │ 192.168.2.10     │
             │                  │
             │ IP forwarding    │
             │ NAT              │
             │                  │
             │ ens192           │
             │ 192.168.1.132    │
             └────────┬─────────┘
                      │
                      ▼
                     BOX
                      │
                      ▼
                  INTERNET
```

Le client doit envoyer des paquets à un équipement qui n'ai pas dans son reseau, pour cela il transmet ces paquet à l'interface indiqué par sa route par defaut et les paquets arrivent à sa getway. Les paquet arrivent sur le servera.
Le servera joue exactement le role de router ici, il doit permetra à deux reseaux differents de communiquer. Ce servera etant un server linux, il faut alors : 

Activer le routage qui par defaut est desactivé et qui permet d'acheminer des paquets.
Activer le NAT qui permet la transmission de paquet entre deux interface du router( servera ici)

- Verification de l'etat du routage

```bash
sysctl net.ipv4.ip_forward
```

- Activer le routage

```bash
sudo sysctl -w net.ipv4.ip_forward=1
```


- Activer le routage

```bash
sudo sysctl -w net.ipv4.ip_forward=1

#rendre le routage perment
sudo nano /etc/sysctl.d/99-router.conf
net.ipv4.ip_forward=1

#appliquer le changement:
sudo sysctl --system
```


- Activer le NAT

```bash

# Test de l'etat du NATl
sudo iptables -t nat -A POSTROUTING -s 192.168.2.0/24 -o ens192 -j MASQUERADE

#Puis autorise le forwarding :
sudo iptables -A FORWARD -i ens32 -o ens192 -s 192.168.2.0/24 -j ACCEPT

# Et le trafic retour :
sudo iptables -A FORWARD -i ens192 -o ens32 -d 192.168.2.0/24 -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT



```

### Pour resumer


On voulais arriver ici :

```text
                         INTERNET
                            ▲
                            │
                       ┌────┴────┐
                       │   BOX   │
                       │192.168.1.1
                       └────┬────┘
                            │
                 192.168.1.0/24
                            │
                       192.168.1.132
                       ┌────┴─────┐
                       │ SERVERA  │
                       │          │
                       │ ROUTAGE  │
                       │   + NAT  │
                       │          │
                       └────┬─────┘
                       192.168.2.10
                            │
                 192.168.2.0/24
                            │
                       192.168.2.20
                       ┌────┴─────┐
                       │  CLIENT  │
                       └──────────┘
```

il fallait faire :

```text
SERVERA
   │
   ├── IP forwarding = 1
   │
   ├── FORWARD ens32 → ens192
   │
   └── MASQUERADE 192.168.2.0/24 → ens192
```



### Definition des notion

Définir une route IP statique est pertinent dès que votre machine doit communiquer avec un autre réseau que le sien, mais qu'elle ne peut pas (ou ne doit pas) passer par sa passerelle Internet par défaut

Voici les 3 situations principales où l'ajout d'une route IP est indispensable :

1. Interconnecter des réseaux privés isolés (Votre cas actuel)

C'est exactement la configuration de votre laboratoire VMware.Votre VM 192.168.2.20 est dans un réseau Host-Only isolé. Elle n'a pas d'accès direct au réseau 192.168.1.0/24.Pour qu'elle puisse lui parler, vous devez lui donner un "chemin" : la route IP lui dit explicitement : "Si tu veux envoyer un paquet vers le réseau 1, donne-le d'abord à la VM 192.168.2.10, c'est elle qui sait comment y aller".

2. Segmenter le trafic (Sécurité et Performance)

Dans les entreprises, on sépare souvent les types de trafic. Imaginez un ordinateur qui possède deux cartes réseaux :Carte A : Connectée à Internet via la passerelle par défaut.Carte B : Connectée à un réseau interne de serveurs de sauvegarde ou de base de données (ex: 10.50.0.0/16).Sans route spécifique, si l'ordinateur essaie de contacter le serveur de base de données, il va envoyer la demande sur Internet (Carte A) et cela va échouer. En définissant une route statique, vous forcez l'ordinateur à utiliser la Carte B uniquement lorsqu'il veut joindre le réseau 10.50.0.0/16.

3. Accéder à un réseau distant via un VPN ou un Routeur spécifique

Si votre entreprise possède un site à Paris (192.168.2.0/24) et un site à Lyon (192.168.3.0/24), reliés par un routeur VPN dédié :Les ordinateurs de Paris ont besoin d'une route IP locale leur indiquant que pour joindre Lyon (192.168.3.0), ils doivent envoyer leurs paquets à l'adresse IP locale du routeur VPN, et non à leur box Internet classique.



## TP 1 : Serveur Proxy


Un proxy peut notamment permettre de :

🔒 Contrôler les accès : autoriser ou bloquer certains sites.
🛡️ Ajouter une couche de sécurité : filtrer certaines requêtes.
📊 Journaliser les connexions : savoir quels sites sont consultés et quand.
🚫 Appliquer des règles : par exemple, bloquer les réseaux sociaux depuis certains postes.
⚡ Mettre en cache certaines ressources afin de réduire les téléchargements répétitifs.
🌐 Centraliser les sorties Internet : les postes clients passent par un point de contrôle commun.

Attention : proxy et routeur/NAT ne sont pas exactement la même chose. Pour ton TP, on va volontairement faire un vrai proxy HTTP/HTTPS plutôt que simplement transformer ServerA en routeur.



### 1 - Architecture generale du tp

```text
                         INTERNET
                       Internet
                          |
                    [NAT vmnet8]
                          |
 Host ──[host-only vmnet1]── B (ens33 + ens37)
  .1       192.168.100.0/24    .20
              |
              └────────────── A (ens33)
                               .10   (aucune sortie directe)
```

VM	Carte 1	Carte 2
servera	Host-only, 192.168.100.10	aucune
serverb	Host-only, 192.168.100.20	NAT (DHCP)

Dans le Virtual Network Editor (sudo vmware-netcfg), configurez vmnet1 en Host-only avec le sous-réseau 192.168.100.0, masque 255.255.255.0. Vous pouvez désactiver son DHCP, les VM auront des IP fixes. Le host aura l'adresse 192.168.100.1.

Ajoutez les cartes dans les réglages de chaque VM (VM éteinte), puis démarrez.



### 2 - Configuration du serveur a

Les noms d'interface (ens33, ens37) peuvent varier, vérifiez avec ip -br a.
servera (/etc/netplan/01-lab.yaml), sans passerelle ni DNS :


- Config de l'interface host-only

```yaml
network:
  version: 2
  ethernets:
    ens33:
      dhcp4: false
      addresses: [192.168.100.10/24]
```



### 3 - Configuration du serveur b

serverb, host-only en statique et NAT en DHCP :


- Config de l'interface host-only

```yaml
network:
  version: 2
  ethernets:
    ens33:
      dhcp4: false
      addresses: [192.168.100.20/24]
    ens37:
      dhcp4: true
```

Puis sudo netplan apply sur chaque VM. Depuis le host, ssh utilisateur@192.168.100.10 doit fonctionner.


- Proxy Squid sur serverb

```bash
sudo apt install squid
echo -e 'acl lab_a src 192.168.100.10/32\nhttp_access allow lab_a\nhttp_port 3128' | sudo tee /etc/squid/conf.d/lab.conf
sudo systemctl restart squid
```

- Vérifiez aussi que B ne route pas lui-même les paquets (A ne doit passer que par le proxy) :

```bash
sysctl net.ipv4.ip_forward     # doit afficher 0 (valeur par défaut)
```

### 4 Utiliser le proxy sur servera

- Pour apt (fichier /etc/apt/apt.conf.d/95proxy) :


```conf
Acquire::http::Proxy "http://192.168.100.20:3128";
Acquire::https::Proxy "http://192.168.100.20:3128";
```


- Pour le shell et les autres outils (curl, wget, pip…), ajoutez dans /etc/environment :

```bash
http_proxy="http://192.168.100.20:3128"
https_proxy="http://192.168.100.20:3128"
no_proxy="localhost,127.0.0.1,192.168.100.0/24"
```


### 5 Test de fonctionnement du proxy

- Test ponctuel de passage par le proxy

```bash
curl -I -x http://192.168.100.10:3128 http://example.com
curl -I -x http://192.168.100.10:3128 https://example.com
```

- Pour la session :

```bash
curl -I -x http://192.168.100.10:3128 http://example.com
curl -I -x http://192.168.100.10:3128 https://example.com
```

- Pour atp permenante :

```bash
sudo tee /etc/apt/apt.conf.d/95proxy > /dev/null <<'EOF'
Acquire::http::Proxy "http://192.168.100.10:3128";
Acquire::https::Proxy "http://192.168.100.10:3128";
EOF
sudo apt update && sudo apt install -y tree
```

- Sur serverb, observe les requêtes en direct :


```bash
sudo tail -f /var/log/squid/access.log
```


### 6 : Filtrage depuis le proxy

- Filtrage par domaine

Cas d'usage : bloquer des sites interdits par la charte informatique.

```bash
sudo tee /etc/squid/sites_bloques.txt > /dev/null <<'EOF'
.facebook.com
.tiktok.com
.youtube.com
EOF
```

Dans squid.conf, ajoute la déclaration avec les ACL et la règle avant http_access allow reseau_lab

puis faire :

```bash
sudo squid -k parse && sudo systemctl reload squid
```

Dans le log de serverb, cherche TCP_DENIED/403.

💡 Le point avec . devant le domaine bloque aussi les sous-domaines (www., m.…).


- Filtrage par mot cle

Cas d'usage : bloquer selon le contenu de l'URL.

```bash
sudo tee /etc/squid/mots_interdits.txt > /dev/null <<'EOF'
casino
poker
torrent
EOF
```

Test : curl -I "http://example.com/casino" → 403.

❓ Question : pourquoi ce filtre ne marche-t-il pas sur le chemin d'une URL en HTTPS ? (Indice : en HTTPS, Squid voit la requête CONNECT hote:443, pas l'URL complète.)


- Filtrage par horraire

Cas d'usage : réseaux sociaux bloqués pendant les heures de travail, autorisés le midi ou le soir.

```bash
sudo tee /etc/squid/reseaux_sociaux.txt > /dev/null <<'EOF'
.instagram.com
.x.com
.twitter.com
EOF
```


```conf
acl reseaux_sociaux dstdomain "/etc/squid/reseaux_sociaux.txt"
acl heures_travail time MTWHF 08:00-18:00
http_access deny reseaux_sociaux heures_travail
```

Une règle http_access avec plusieurs ACL est un ET logique : bloqué = réseau social ET heures de travail.

Test : change l'heure de la plage (ex. mets l'heure actuelle dedans, puis hors plage) et recharge Squid pour constater la différence. Jours : M T W H F A S (H = jeudi, A = samedi)


### 7 : Authentification des clients sur le proxy

Cas d'usage : savoir qui navigue, et appliquer des droits différents selon l'utilisateur.

```bash
sudo htpasswd -c /etc/squid/passwd alice
sudo htpasswd /etc/squid/passwd bob
sudo chown proxy:proxy /etc/squid/passwd && sudo chmod 640 /etc/squid/passwd
```

Dans squid.conf :

```conf
auth_param basic program /usr/lib/squid/basic_ncsa_auth /etc/squid/passwd
auth_param basic realm Proxy Entreprise
auth_param basic children 5
acl utilisateurs proxy_auth REQUIRED
```

Remplace http_access allow reseau_lab par :


```conf
http_access allow reseau_lab utilisateurs
```

### 8 : Journalisation et audit depuis le proxy


```bash
# Codes de résultat (HIT, MISS, DENIED, TUNNEL…)
sudo awk '{print $4}' /var/log/squid/access.log | sort | uniq -c | sort -rn

# Requêtes par client
sudo awk '{print $3}' /var/log/squid/access.log | sort | uniq -c | sort -rn

# Requêtes bloquées
sudo grep TCP_DENIED /var/log/squid/access.log

# Top des sites visités (HTTP et HTTPS)
sudo awk '{print $7}' /var/log/squid/access.log | sed -E 's#^[a-z]+://##; s#[/:].*##' | sort | uniq -c | sort -rn | head

# Timestamp lisible
sudo cat /var/log/squid/access.log | sudo -u proxy perl -pe 's/^\d+\.\d+/localtime($&)/e' | tail
```




## TP 2 : Serveur Proxy










Travail à faire en mont pour reformuler les autres tp:

quel types d'architecture sont utilisées avec bind9 et quelle lorsqu'il y'a a plusieurs domaine lié...



------------------------------------------------------------------------------------------------


### TP 1 : Prise en main de bind9

- Mise en place de bind9
- Comprension de ses abstractions : zone, delegation , dns recursif et autoritatif
- Mise en place d'une architecture client-serveur :
- le serveur bind9 avec deux domaines (basta.fr et nok.basta.fr)
- le client testera le resoudre des hostnames dejà enregistré sur le serveur.
- mise en oeuvre de la notion de zone, zone delegué, 
- Comprendre comment se materialise les notions de recursif et autoritatif , zone et zone deleguée




### TP 2 : Serveur DNS recursif et autoritatif

- Architecture avec deux serveurs pour 2 domaines
- L'un configurer en recursif et l'autre en autoritatif 



### TP 3 : Domaine de recherche

- architecture: deux servurs et un client
- le client et chaque serveur sont dans deux reseaux distinct.
- ces deux reseaux doivre etre distincts.
(possible avec openstack , il faudrait verifier)
- sur chaque serveur, il y' a un dns publiant une zone.
- parametré le client pour chaque interface avec (root, dns et domaine de recherche)
- Tester 


### TP 3 : Top level domaine

- acheter un domaine
- creer une zone dans gcc
- enregistré ce domaine dans l'annuaire du tlp avec la zone créér
- sous terminal linux, faire une requete pour retrouver mon domaine dans le tlp
- faire une requete pour avoir les serveurs de dns de la zone ou des zones pointé par le domaine
- Repondre à la question suivante :
Si une zone est créér par un sous domaine, qu'est-ce qui est enregistré dans le registre ? 
-> simplement la zone du domaine de base ? c'est cette zone qui indiquera par delegation ou se trouve la zone du sous domaine  ?


### TP 0 : Configuration Reseau

- Architecture : client + serveur(dns+dhcp)
- Les deux seront configuré au niveau reseau avec netplan
- Avec netplan, metre une config static (ip+route+dns) appliqué au client:
- observé ce qui se passe au niveau de network manager et systemd-networkd
- Refaire une config avec netplan pointé sur le serveur dhcp.
- demander les infos au dhcp et voir ce qui se passe à tous les niveaux 




Comment mettre en place un domaine entre plusieurs serveurs. en entreprise comment cela se passe avec openstack, virtualbox ...

Peut on executer des conteneurs linux leger sous vmware ?
