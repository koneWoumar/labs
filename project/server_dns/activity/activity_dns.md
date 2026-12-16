# TP 1 : Prise en main de bind9

https://doc.ubuntu-fr.org/bind9 

##  About bind 9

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


```bash

```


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

``bash
sudo systemctl restart named
```

- Test de la config

``bash
nslookup google.com servera
dig @servera google.com +trace
```

- Commentaire






### Bind 9 : serveur forwarder(transmission à un résolveur amont)


- Modification de la conf `/etc/bind/named.conf.options`

```text

```

- Application

``bash

```

- Test de la config

``bash

```
- Commentaire




### Bind 9 : serveur cache (reglage du ttl)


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

``bash

```

- Test de la config

``bash

```
- Commentaire




### Bind 9 : serveur autoritatif


Enregistrement A, alias, enregistrement Name Server

Résolution DNS inverse	Comprendre les zones inverses et les PTR



### TP 2 – Transfert de zone (DNS primaire et secondaire)

C'est une notion fondamentale que tu n'abordes pas encore.

Objectif

Comprendre comment plusieurs serveurs DNS peuvent héberger une même zone et se synchroniser.

Architecture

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


Travail demandé

    Configurer un serveur DNS primaire.
    Configurer un serveur DNS secondaire.
    Configurer le transfert de zone (AXFR).
    Configurer les notifications DNS (NOTIFY).
    Modifier un enregistrement sur le serveur primaire.
    Vérifier la propagation de la modification sur le serveur secondaire.

Notions abordées :

    Primary / Secondary.
    AXFR et IXFR.
    NOTIFY.
    Serial Number.
    TSIG pour sécuriser les transferts.


## TP 3 Zone deleguée


- Architecture avec deux serveurs pour 2 domaines
- L'un configurer ayant une les enregistrement d'un domine (domaine.com)
- L'autre ayant les enregistrements d'un sous-domaine (mysou.domaine.com)
- mise en oeuvre de la notion de zone, zone delegué, 

--> delegation de zone, enregistrement NS (Name Server)
--> Délégation du sous-domaine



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

