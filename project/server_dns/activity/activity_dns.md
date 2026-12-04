# TP 1 : Prise en main de bind9

https://doc.ubuntu-fr.org/bind9 

##  About bind 9

### Les differentes utilisations


Il existe differentes utilisations de bind9 :

- Serveur de cache

Dans cette configuration, BIND9 va effectuer les requêtes DNS et se rappeler de la réponse pour la prochaine requête

- Serveur primaire

Utilisé pour contenir les enregistrements officiel d'une zone.

- Serveur secondaire

Un serveur secondaire est utilisé en complément à un serveur primaire, en servant de copie à la ou les zones configurées sur le serveur primaire. Les serveurs secondaires sont recommandés sur des gros réseaux. Ceux-ci assurent la disponibilité de la zone DNS, même si le serveur primaire est hors ligne. 

- Servuer recursif

Les serveurs BIND9 peuvent être récursifs, c’est-à-dire interroger tour à tour les serveurs DNS nécessaires jusqu'à obtenir la réponse, et la transmettre à leur client. 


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

### Bind 9 : serveur cache




### Bind 9 : serveur autoritatif


Enregistrement A, alias, enregistrement Name Server




## TP 2 Zone deleguée


- Architecture avec deux serveurs pour 2 domaines
- L'un configurer ayant une les enregistrement d'un domine (domaine.com)
- L'autre ayant les enregistrements d'un sous-domaine (mysou.domaine.com)
- mise en oeuvre de la notion de zone, zone delegué, 

--> delegation de zone, enregistrement NS (Name Server)
--> Délégation du sous-domaine



### TP 3 : Domaine de recherche

mieux d'utiliser un dns simple à configurer ici.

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
