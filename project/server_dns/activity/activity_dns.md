# TP 1 : Prise en main de bind9

https://doc.ubuntu-fr.org/bind9 


##  About bind 9


### Les differentes abstractions


#### Domaine et zone

Un domaine est une branche de l'arbre DNS (lab.lan et tout ce qui est en dessous).
Une zone est la portion de cet arbre dont un serveur est responsable, décrite dans un fichier de zone.

Les deux coïncident souvent, mais pas toujours. Si vous déléguez dev.lab.lan à un autre serveur (par un enregistrement NS), dev.lab.lan devient une zone séparée : le domaine lab.lan contient toujours dev.lab.lan, mais la zone lab.lan ne le contient plus.


#### Serveur faisant autorité

Il répond avec le drapeau aa (authoritative answer), à partir de ses propres fichiers, sans interroger personne. Une zone a un serveur primaire (qui détient le fichier) et, en production, au moins un secondaire (qui copie la zone par transfert AXFR/IXFR et la numéro de série serial sert à détecter les changements). Pour ce TP, un primaire suffit.


#### Résolution inverse et direct

La résolution directe donne nom → IP. La résolution inverse donne IP → nom, utile pour les journaux, ssh, traceroute, la messagerie, etc.


#### Le fichier de zone

| Enregistrement | Rôle |
|---|---|
| **SOA** | Début de zone : serveur principal, contact, numéro de série (serial), durées (refresh, retry, expire, TTL négatif). |
| **NS** | Serveurs faisant autorité pour la zone. |
| **A / AAAA** | Associe un nom de domaine à une adresse IPv4 (A) ou IPv6 (AAAA). |
| **CNAME** | Alias : un nom de domaine pointe vers un autre nom. |
| **PTR** | Associe une adresse IP à un nom de domaine (résolution inverse). |
| **MX** | Définit les serveurs de messagerie chargés de recevoir les e-mails du domaine. |
| **TXT** | Contient des informations textuelles libres, notamment utilisées pour SPF, DKIM et la vérification de domaine. |




### Les differentes utilisations


Il existe differentes utilisations de bind9 :

#### Serveur de cache

Dans cette configuration, BIND9 va effectuer les requêtes DNS (en tant que recursif ou forwarder) et se rappeler de la réponse pour la prochaine requête

#### Serveur recursif

En tant que recursif, BIND9 interroger tour à tour les serveurs DNS nécessaires, à commencer par le Top Level Domaine, jusqu'à obtenir la réponse, et la transmettre à leur client.

#### Serveur forwarder

En tant que forwarder, le serveur DNS délègue la résolution du nom de domaine à un autre serveur DNS,qui lui est indiqué dans sa configuration.


#### Serveur primaire

Utilisé pour contenir les enregistrements officiel d'une zone.

#### Serveur secondaire

Un serveur secondaire est utilisé en complément à un serveur primaire, en servant de copie à la ou les zones configurées sur le serveur primaire. Les serveurs secondaires sont recommandés sur des gros réseaux. Ceux-ci assurent la disponibilité de la zone DNS, même si le serveur primaire est hors ligne. 





### Les differentes types d'enregistrement

 Il existe de nombreux type d'enregistrements DNS, mais certains sont plus communs : 


 - Enregistrement de type A (Address)

  C'est le type le plus courant. Cet enregistrement fait correspondre une adresse IP à un nom de machine. 

- Enregistrement de type CNAME (Alias)

Utilisé pour créer un alias depuis un enregistrement de type A. Il est possible de créer un enregistrement de type CNAME qui pointe vers un autre enregistrement CNAME : un alias sur un autre alias.

- Enregistrement NS (Name Server)

 Utilisé pour définir quels serveurs répondent pour cette zone. Cet enregistrement doit pointer vers un enregistrement de type A, non pas vers un enregistrement de type CNAME.

C'est ici que le serveur maître et les esclaves sont définis. Les serveurs furtifs sont intentionnellement omis. 

- Enregistrement MX (Mail Exchange)

Utilisé pour définir vers quel serveur de la zone un email à destination du domaine doit être envoyé, et avec quelle priorité.



## Application de quelques utilisation de bind9

- Installation de bind 9

```bash
sudo apt-get install bind9
sudo apt-get install dnsutils 
```

- Les fichiers de conf de bind 9

```bash
lab@servera:~$ ls -rtl /etc/bind/
total 48
-rw-r--r-- 1 root root 1317 Aug 18  2025 zones.rfc1918
-rw-r--r-- 1 root bind  846 Aug 18  2025 named.conf.options
-rw-r--r-- 1 root bind  165 Aug 18  2025 named.conf.local
-rw-r--r-- 1 root bind  498 Aug 18  2025 named.conf.default-zones
-rw-r--r-- 1 root root  270 Aug 18  2025 db.local
-rw-r--r-- 1 root root  353 Aug 18  2025 db.empty
-rw-r--r-- 1 root root  237 Aug 18  2025 db.255
-rw-r--r-- 1 root root  271 Aug 18  2025 db.127
-rw-r--r-- 1 root bind  458 Aug 21  2025 named.conf
-rw-r--r-- 1 root root  255 Aug 21  2025 db.0
-rw-r--r-- 1 root root 2928 Oct 30 16:24 bind.keys
-rw-r----- 1 bind bind  100 Dec 15 21:55 rndc.key
lab@servera:~$ 
```

- Les fichiers utiles et leurs roles :

/etc/bind/named.conf : fichier principal de configuration. Il inclut les autres fichiers de configuration de BIND9.

/etc/bind/named.conf.local : permet de déclarer les zones DNS que le serveur doit héberger (zones directes, inverses, primaires, secondaires, etc.).

/etc/bind/named.conf.options : permet de définir les options générales du serveur DNS (options de sécurité, récursion, redirecteurs DNS (forwarders), interfaces d'écoute, etc.).


### Bind 9 : serveur recursif (résolution depuis les serveurs racine)

- Modification de la conf `/etc/bind/named.conf.options`

```text
acl "clients_lab" {
    127.0.0.0/8;
    192.168.101.0/24;
};

options {
    directory "/var/cache/bind";

    // N'écouter que sur loopback et réseau du lab (pas sur le bridge)
    listen-on { 127.0.0.1; 192.168.101.10; };
    listen-on-v6 { none; };

    // Récursion réservée aux clients du lab
    recursion yes;
    allow-query       { clients_lab; };
    allow-recursion   { clients_lab; };
    allow-query-cache { clients_lab; };

    // Pas de forwarders : résolution depuis les serveurs racine
    dnssec-validation auto;
};
```

- Application
```bash
sudo systemctl restart named
```

- Test de la config
```bash
nslookup google.com servera
dig @servera google.com +trace
```

- Query les serveurs dns racines
```bash
# demander la liste des serveurs racine
dig @192.168.101.10 . NS +short
nslookup -type=ns . 192.168.101.10
```

- Query les serveurs dns d'un TLP
```bash
# demander la liste des serveurs du TLP com
# Ces serveurs sont necessairement recursifs ?
dig @192.168.101.10 com NS +short
nslookup -type=ns com 192.168.101.10
```

- Query les serveurs dns qui font authorités pour une zone
```bash
dig @192.168.101.10 wapday.com NS +short
nslookup -type=ns wapday.com 192.168.101.10
```


### Bind 9 : serveur forwarder(transmission à un résolveur amont)


- Modification de la conf `/etc/bind/named.conf.options`

```text
acl "clients_lab" {
    127.0.0.0/8;
    192.168.101.0/24;
};

options {
    directory "/var/cache/bind";

    // N'écouter que sur loopback et réseau du lab (pas sur le bridge)
    listen-on { 127.0.0.1; 192.168.101.10; };
    listen-on-v6 { none; };

    // Récursion réservée aux clients du lab
    recursion yes;
    allow-query       { clients_lab; };
    allow-recursion   { clients_lab; };
    allow-query-cache { clients_lab; };

    // Configuration du forwarding : résolution delegué à un serveur dns

    // forward only; : il ne s'adresse qu'aux forwarders. Si ceux-ci sont injoignables, la requête échoue (SERVFAIL).
    // forward first; : il essaie d'abord les forwarders, puis retombe sur la résolution récursive en cas d'échec

    forwarders {
        1.1.1.1;
        9.9.9.9;
        //192.168.1.1
    };
    forward only;

    // Activation de la verification de l'authenticité des resultats
    dnssec-validation auto;
};
```

- Application
```bash
sudo systemctl restart named
```

- Test de la config
```bash
nslookup google.com servera
dig @servera google.com +trace
```

- Query les serveurs dns racines
```bash
# demander la liste des serveurs racine
dig @192.168.101.10 . NS +short
nslookup -type=ns . 192.168.101.10
```

- Query les serveurs dns d'un TLP
```bash
# demander la liste des serveurs du TLP com
# Ces serveurs sont necessairement recursifs ?
dig @192.168.101.10 com NS +short
nslookup -type=ns com 192.168.101.10
```

- Query les serveurs dns qui font authorités pour une zone
```bash
dig @192.168.101.10 wapday.com NS +short
nslookup -type=ns wapday.com 192.168.101.10
```



### Bind 9 : serveur cache (reglage du ttl)


----


### Bind 9 : serveur autoritatif


#### Mise en place d'une zone directe

1. Déclarer la zone, dans /etc/bind/named.conf.local :

```conf
zone "lab.lan" {
    type primary;
    file "/etc/bind/zones/db.lab.lan";
    allow-transfer { none; };
};
```

2. Créer le fichier de zone

```bash
sudo mkdir -p /etc/bind/zones
sudo nano /etc/bind/zones/db.lab.lan
```

- Contenu

```text
$TTL 1h
@       IN  SOA servera.lab.lan. admin.lab.lan. (
                2026121801  ; serial
                1h          ; refresh
                15m         ; retry
                1w          ; expire
                1h )        ; TTL négatif

        IN  NS  servera.lab.lan.

servera IN  A   192.168.101.10
client1 IN  A   192.168.101.21
client2 IN  A   192.168.101.22
```

3. Vérifier et charger

```bash
sudo chown -R root:bind /etc/bind/zones
sudo named-checkzone labo.ce /etc/bind/zones/db.lab.lan
sudo named-checkconf
sudo rndc reload
```

3. Tester

```bash
nslookup google.com servera
dig @servera google.com +trace
```


#### Mise en place d'une zone inverse

Pour le réseau 192.168.101.0/24, la zone s'appelle 101.168.192.in-addr.arpa : les trois octets du réseau, écrits à l'envers. Dans cette zone, le dernier octet de l'hôte devient le nom de l'enregistrement : 10 désigne 192.168.101.10.

1. Déclarer la zone inverse, dans `/etc/bind/named.conf.local` :

```conf
zone "101.168.192.in-addr.arpa" {
    type primary;
    file "/etc/bind/zones/db.192.168.101";
    allow-transfer { none; };
};
```

2. Créer le fichier de zone inverse

```bash
vim /etc/bind/zones/db.192.168.101
```

- Contenu

```text
$TTL 1h
@       IN  SOA servera.lab.lan. admin.lab.lan. (
                2026121901  ; serial
                1h          ; refresh
                15m         ; retry
                1w          ; expire
                1h )        ; TTL négatif

        IN  NS  servera.lab.lan.

10      IN  PTR servera.lab.lan.
21      IN  PTR client1.lab.lan.
22      IN  PTR client2.lab.lan.
```

3. Vérifier et charger

```bash
sudo chown root:bind /etc/bind/zones/db.192.168.101
sudo named-checkzone 101.168.192.in-addr.arpa /etc/bind/zones/db.192.168.101
sudo named-checkconf
sudo rndc reload
```

3. Tester

```bash
dig @servera -x 192.168.101.21  | grep -E "flags|status|PTR"
dig @servera -x 192.168.101.21 +short
dig @servera -x 192.168.101.21  | grep -E "flags|status"
```



#### Mise en place d'un Alias CNAME




### TP 2 – Transfert de zone (DNS primaire et secondaire)


#### 1 - Architecture


```
             Client
                |
          +-----+-----+
          |           |
        DNS 1       DNS 2
       Primaire   Secondaire
          |           |
          +-----------+
          domaine.com
```

Le transfert de zone permet à deux serveurs DNS d'héberger la même zone. Les enregistrements sont déclarés uniquement dans le fichier de zone du serveur primaire, qui fait référence. Le serveur secondaire en obtient une copie grâce au mécanisme de transfert de zone (AXFR pour une copie complète, IXFR pour les seules différences), effectué en TCP sur le port 53.

À chaque modification, l'administrateur incrémente le numéro de série du SOA. Le primaire envoie alors une notification (NOTIFY) au secondaire, qui compare les serials et récupère la zone si celui du primaire est plus élevé. Sans notification, le secondaire interroge lui-même le primaire à intervalles réguliers (refresh).

Le secondaire est essentiel pour la disponibilité : si le primaire tombe en panne, il continue de répondre aux clients. Il répartit aussi la charge, et l'administration reste simple, puisque la zone ne se modifie qu'à un seul endroit.


#### 2 - Configuration du serveur primaire


1. Déclarer la zone dans `/etc/bind/named.conf.local` :

```conf
zone "lab.lan" {
    type primary;
    file "/etc/bind/zones/db.lab.lan";
    notify yes;
    also-notify    { 192.168.101.11; };
    allow-transfer { 192.168.101.11; };
};
```

2. Créer le fichier de zone

```bash
vim /etc/bind/zones/db.lab.lan
```

- Contenu

```text
$TTL 1h
@       IN  SOA servera.lab.lan. admin.lab.lan. (
                2026121901  ; serial
                1h          ; refresh
                15m         ; retry
                1w          ; expire
                1h )        ; TTL négatif

        IN  NS  servera.lab.lan.
        IN  NS  serverb.lab.lan.

servera IN  A   192.168.101.10
serverb IN  A   192.168.101.11
client1 IN  A   192.168.101.21
client2 IN  A   192.168.101.22
```

3. Vérifier et charger

```bash
sudo named-checkzone lab.lan /etc/bind/zones/db.lab.lan
sudo named-checkconf
sudo rndc reload
dig @127.0.0.1 lab.lan NS +short
```


3. Tester de la config

```bash
dig @192.168.101.10 lab.lan NS +short

# doit renvoyer la liste des serveur hebergeant la zone lab.lan
# ici servera et serverb
```


#### 2 - Configuration du serveur secondaire

Installation des package necessaires:

```bash
sudo apt install bind9 bind9-utils dnsutils
```


1. Configuration des options de base dans `/etc/bind/named.conf.options` :

```conf
options {
    directory "/var/cache/bind";
    listen-on { 127.0.0.1; 192.168.101.11; };
    listen-on-v6 { none; };
    recursion no;
    allow-query { 127.0.0.1; 192.168.101.0/24; };
};
```

2. Configuration de la zone

```conf
zone "lab.lan" {
    type secondary;
    file "/var/cache/bind/db.lab.lan";
    masterfile-format text;
    primaries { 192.168.101.10; };
    allow-notify { 192.168.101.10; };
    allow-transfer { none; };
};
```

3. Charger les configurations

```bash
sudo named-checkzone lab.lan /etc/bind/zones/db.lab.lan
sudo named-checkconf
sudo rndc reload
dig @127.0.0.1 lab.lan NS +short
```



#### 3 - Test de la configuration

1. Vérifier la synchronisation initiale

Sur le serverb :

```bash
sudo journalctl -u named --no-pager | grep -i "lab.lan" | tail -n 10
ls -l /var/cache/bind/db.lab.lan
```

2. Test et comparaison des resultats des deux serveurs

```bash
dig @192.168.101.10 lab.lan SOA +short
dig @192.168.101.11 lab.lan SOA +short
dig @192.168.101.11 servera.lab.lan | grep -E "flags|status"
```

Attendus : le même serial (2026121901) sur les deux, et pour la dernière commande NOERROR avec aa. Le secondaire est lui aussi faisant autorité.

3. Test de l'AXFR à la main (depuis serverb, qui est autorisé) :

```bash
dig @192.168.101.10 lab.lan AXFR
```

Il doit lister tous les enregistrements de la zone, du SOA au SOA. Refaites la même commande depuis une autre machine (par exemple un client) : elle doit échouer avec Transfer failed, ce qui prouve que allow-transfer fait son travail.
C'est le mecanisme par lequel le serveur secondaire recupère les enregistrements de la zone du du serveur primaire.


4. Test depuis le serveur client

Ce test doit echouer :

```bash
dig @192.168.101.10 lab.lan AXFR
```


#### 4 Test de disponibilité

- Configuration du client

```bash
dig @192.168.101.10 lab.lan AXFR
```


- Mise en HS du serveur primaire

```bash
dig @192.168.101.10 lab.lan AXFR
```


- Test sur le hostname du serveur secondaire

```bash
dig @192.168.101.10 lab.lan AXFR
```

- Test sur le hostname du serveur primaire

```bash
dig @192.168.101.10 lab.lan AXFR
```


## TP 3 Zone deleguée

Le principe de la délégation

Un sous-domaine peut être traité de deux façons :

dans la même zone : ses enregistrements sont dans le fichier de lab.lan ;
dans une zone déléguée : lab.lan ne contient plus qu'un panneau indicateur (un enregistrement NS) qui dit « pour tout ce qui finit par dev.lab.lan, adressez-vous à serverc ». C'est serverc qui détient la zone dev.lab.lan, avec son propre SOA, ses propres NS et ses propres enregistrements.

Dans cette section, nous allons créer la zone dev.lab.lan et la deleguée.


### Étape 1 : la zone dev.lab.lan sur serverc


Installation des package necessaires:

```bash
sudo apt install bind9 bind9-utils dnsutils
sudo mkdir -p /etc/bind/zones
```


1. Configuration des options de base dans `/etc/bind/named.conf.options` :

```text
options {
    directory "/var/cache/bind";
    listen-on { 127.0.0.1; 192.168.101.30; };
    listen-on-v6 { none; };
    recursion no;
    allow-query { 127.0.0.1; 192.168.101.0/24; };
};
```

2. Declaration de la zone

```text
zone "dev.lab.lan" {
    type primary;
    file "/etc/bind/zones/db.dev.lab.lan";
    allow-transfer { none; };
};
```

3. Création du fichier de zone


```text
$TTL 1h
@       IN  SOA serverc.lab.lan. admin.lab.lan. (
                2026122001  ; serial
                1h          ; refresh
                15m         ; retry
                1w          ; expire
                1h )        ; TTL négatif

        IN  NS  serverc.lab.lan.

web     IN  A   192.168.101.31
db      IN  A   192.168.101.32
```


4. Charger les configurations

```bash
sudo chown -R root:bind /etc/bind/zones
sudo named-checkzone dev.lab.lan /etc/bind/zones/db.dev.lab.lan
sudo named-checkconf
sudo systemctl restart named
dig @192.168.101.12 web.dev.lab.lan | grep -E "flags|status|ANSWER SECTION" -A1
```




### Étape 2 : la délégation sur servera et serverc (primaire de lab.lan)


1. Declaration de la zone deleguée dans `/etc/bind/zones/db.lab.lan` :

Dans `/etc/bind/zones/db.lab.lan, augmentez le serial (il doit dépasser l'actuel, par exemple 2026122001) et ajoutez :


```text
; Délégation du sous-domaine dev.lab.lan

dev     IN  NS  serverc.lab.lan.

serverc IN  A   192.168.101.12
```

L'enregistrement A de serverc est nécessaire pour que serverc.lab.lan soit résolvable. N'ajoutez rien d'autre sous dev.

2. Declaration de la zone deleguée dans `/etc/bind/named.conf.local` :


Il y'a deux solutions possibles ici :

- Ajouter une declaration pour la zone deleguée

```text
zone "dev.lab.lan" {
    type forward;
    forward only;
    forwarders { 192.168.101.12; };
};
```

- Mettre les bonnes configs dans les options :

Garder `recursion yes`,
Commenter toute la section `forwarders { 1.1.1.1; 9.9.9.9; };`
Commenter l'intruction `forward only`


3. Recharge de la configuration

```bash
sudo named-checkzone lab.lan /etc/bind/zones/db.lab.lan
sudo named-checkconf
sudo rndc reload
```

### Étape 3 : Configuration du serveur secondaire


Aucune manipulation sur serverb : le NOTIFY et le transfert de zone mis en place au TP précédent lui apportent la délégation tout seuls.
Il faudrait juste s'assurer d'augmenter le serial number pour que le mecanisme de Notify soit declenché pour transferer la configuration vers le serverb. 



### Étape 3 : tests



- Premier test 

```bash
# 1. La référence (le serveur n'est plus censé répondre lui-même)
dig @192.168.101.10 web.dev.lab.lan +norecurse
dig @192.168.101.20 web.dev.lab.lan +norecurse

# 2. La résolution complète, comme un client
dig @192.168.101.10 web.dev.lab.lan | grep -E "flags|status|ANSWER SECTION" -A1
```

- Deuxième Test

Test verificant que la resolution de web.dev.lab.lan de viens pas d'un serveur authoritative.


```bash
# test direct sur le serverc
# la rep doit etre authoritaire
nslookup web.dev.lab.lan serverc

# test direct sur le servera
# la rep doit etre non authoritaire
nslookup web.dev.lab.lan servera

```

A faire demaine : 

completer les modifs sur le serveur b : les bonnes config des options, 
completer les modifs sur le server c : zone inverse
sauvegarder les configurations



### TP 4 : Domaine de recherche

plus simple d'utiliser un dns simple à configurer ici.

- architecture: deux servurs et un client
- le client et chaque serveur sont dans deux reseaux distinct.
- ces deux reseaux doivre etre distincts.
(possible avec openstack , il faudrait verifier)
- sur chaque serveur, il y' a un dns publiant une zone.
- parametré le client pour chaque interface avec (root, dns et domaine de recherche)
- Tester 



### TP 5 : Top level domaine

- acheter un domaine
- creer une zone dans gcc
- enregistré ce domaine dans l'annuaire du tlp avec la zone créér
- sous terminal linux, faire une requete pour retrouver mon domaine dans le tlp
- faire une requete pour avoir les serveurs de dns de la zone ou des zones pointé par le domaine
- Repondre à la question suivante :
Si une zone est créér par un sous domaine, qu'est-ce qui est enregistré dans le registre ? 
-> simplement la zone du domaine de base ? c'est cette zone qui indiquera par delegation ou se trouve la zone du sous domaine  ?

