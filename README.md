# Agence Togo Digital : sécuriser et automatiser une infrastructure publique

Étude de cas : VPN site à site entre trois organismes publics, authentification centralisée, pipelines Jenkins avec retour arrière, centralisation des journaux et tests de charge.

![Étude de cas](https://img.shields.io/badge/type-étude_de_cas-334155)
![strongSwan](https://img.shields.io/badge/VPN-strongSwan_IKEv2-0369A1)
![LDAP SSSD](https://img.shields.io/badge/identité-LDAP_+_SSSD-15803D)
![Jenkins](https://img.shields.io/badge/CI-Jenkins-D24939?logo=jenkins&logoColor=white)

![Topologie du VPN site à site](docs/diagrams/vpn-topologie.svg)

> **English summary.** Case study of a 17-week engineering internship (Aug to Dec 2024) in the infrastructure and security team of Agence Togo Digital, the public agency in charge of digitalising government services in Togo: site-to-site IPsec VPN (strongSwan, one IKEv1 and one IKEv2 tunnel) with two partner public bodies, centralised Linux authentication with LDAP and SSSD (SSH keys in the directory, password login disabled), Jenkins pipelines with automatic rollback and SMS alert, SSH logs centralised in Graylog, load tests with Locust and JMeter. Configuration files in `exemples/` are generic reconstructions with fictitious addresses.

## Vue d'ensemble

Mission de stage du cycle ingénieur ESEO (option Cloud, Systèmes et Sécurité), du 12/08/2024 au 06/12/2024 (17 semaines, Lomé), dans l'équipe infrastructure et sécurité de la Digital Factory de l'Agence Togo Digital, agence publique chargée de la transformation numérique de l'État togolais. Situation de départ :

- échanges de données avec d'autres organismes publics par Internet, sans tunnel dédié ;
- comptes locaux sur chaque serveur et connexions SSH par mot de passe ;
- déploiements et sauvegardes de plusieurs plateformes faits à la main ;
- journaux de connexion dispersés sur les serveurs.

Organisation par missions (outil de gestion de projet de l'agence), avec une documentation remise à l'équipe à la fin de chacune.

## Réalisations

- **VPN site à site** : étude des protocoles (PPTP, L2TP/IPsec, IKEv2/IPsec, OpenVPN, WireGuard), choix d'IKEv2/IPsec avec strongSwan, tunnels entre la passerelle de l'agence et celles de deux organismes partenaires (un en IKEv2, un en IKEv1). AES-256, intégrité SHA-256, pare-feu limité à UDP 500, UDP 4500 et ESP depuis les seules passerelles pairs, seules les machines déclarées passent dans le tunnel. Tests de tenue (perte d'adresse, reconfiguration réseau) et procédure d'ajout d'un site.
- **Authentification centralisée** : annuaire LDAP (groupes developers, datascientists, administrators, infrastructure), serveurs branchés par SSSD, clé SSH publique de chaque utilisateur stockée dans l'annuaire et lue par `sshd` via SSSD, connexion par mot de passe coupée sur tous les serveurs. Les accès se donnent et se retirent dans l'annuaire, plus serveur par serveur.
- **Accès SSH tracés** : Teleport pour centraliser les accès SSH et enregistrer les sessions, scénarios de test des permissions par rôle.
- **Pipelines Jenkins** : jobs de sauvegarde et de génération des certificats TLS de plusieurs instances d'une plateforme publique, pipelines de déploiement déclenchés par webhook (sauvegarde, mise à jour, redémarrage, vérification ; restauration et SMS en cas d'échec à n'importe quelle étape). Droits organisés par dossier de plateforme et rôles attribués par motif de dossier (plugin Role-based Authorization Strategy).
- **Journaux** : journaux de connexion SSH centralisés dans Graylog, filtres et vues sur les connexions et les actions des utilisateurs.
- **Chiffrement des données sensibles** : comparaison OpenSSL et GPG, scripts AES-256 avec OpenSSL pour les fichiers locaux et les sauvegardes, GPG pour les fichiers échangés entre équipes.
- **Environnements de développement** : Docker Compose (développement et préproduction : application, bases, files de messages, supervision) avec un script de pilotage (démarrer tout ou partie des services, vérifier leur santé, nettoyer).
- **Tests de charge** : scénarios Locust (comportements d'utilisateurs, montée progressive) et plans JMeter (volume de requêtes HTTP sur les API), rapport avec les points de saturation et les réglages proposés.
- **Étude Kubernetes** : étude écrite sur Kubernetes et ses alternatives plus légères (Cloud Run et autres services managés), architectures en grappe documentées pour trois applications de l'agence, dont un serveur d'identité Keycloak.

## Architecture

### VPN entre trois organismes

Topologie en tête de page : l'agence au centre, un tunnel par partenaire. Les deux partenaires ne communiquent pas entre eux par l'agence. Dans chaque tunnel, les sélecteurs de trafic et le pare-feu ne laissent passer que les serveurs qui doivent échanger, pas les réseaux entiers. Les versions d'IKE, algorithmes, sous-réseaux et règles de pare-feu sont fixés avec l'équipe de chaque partenaire, d'où deux versions d'IKE différentes. Plan d'adressage refait et fictif.

Exemple de configuration : [exemples/vpn/swanctl.conf](exemples/vpn/swanctl.conf) et [exemples/vpn/pare-feu.nft](exemples/vpn/pare-feu.nft).

### Authentification LDAP et SSSD

![Flux d'authentification LDAP et SSSD](docs/diagrams/ldap-sssd-flux.svg)

`sshd` ne lit plus de fichier `authorized_keys` local : par `AuthorizedKeysCommand`, il demande la clé à SSSD, qui la tire de l'annuaire et la garde en cache. Retirer quelqu'un du groupe dans l'annuaire suffit à lui couper l'accès à tous les serveurs. Exemple : [exemples/ldap-sssd/](exemples/ldap-sssd/).

### Pipeline Jenkins avec retour arrière

![Pipeline Jenkins](docs/diagrams/jenkins-pipeline.svg)

Ordre fixe : sauvegarde horodatée, mise à jour, nettoyage, redémarrage, vérification HTTP. Le retour arrière est dans le bloc `post { failure }` et ne dépend pas de l'étape qui a échoué. Les jobs planifiés (sauvegarde de nuit, renouvellement des certificats) réutilisent les mêmes étapes de sauvegarde et de vérification. Exemple : [exemples/jenkins/Jenkinsfile](exemples/jenkins/Jenkinsfile).

## Stack

| Domaine | Outils |
|---|---|
| Réseau et VPN | strongSwan (IKEv1, IKEv2, IPsec ESP), certificats X.509, UFW, Ubuntu Server |
| Identité et accès | LDAP, SSSD, OpenSSH par clé, Teleport |
| CI/CD | Jenkins (pipelines, webhooks, Role-based Authorization Strategy), Git |
| Journaux | Graylog (et un appui sur une pile ELK) |
| Chiffrement | OpenSSL (AES-256), GPG (RSA) |
| Conteneurs | Docker, Docker Compose ; Kubernetes en étude |
| Tests de charge | Locust, JMeter |
| Documentation | Markdown et Word, schémas draw.io |

## Structure du dépôt

```
.
├── README.md
├── docs/
│   └── diagrams/          sources Graphviz (.dot) et SVG générés
│       ├── vpn-topologie
│       ├── ldap-sssd-flux
│       └── jenkins-pipeline
└── exemples/              fichiers reconstruits, génériques (voir exemples/README.md)
    ├── vpn/               swanctl.conf, sysctl, nftables
    ├── ldap-sssd/         sssd.conf, sshd, LDIF d'exemple
    ├── jenkins/           Jenkinsfile avec retour arrière et alerte SMS
    ├── charge/            locustfile.py
    └── chiffrement/       chiffrer.sh (OpenSSL et GPG)
```

## Résultats

- Tunnels site à site entre l'agence et deux organismes publics, validés par des tests de coupure avant leur mise en service, et documentés pour l'ajout d'un nouveau site.
- Connexion SSH par mot de passe supprimée sur les serveurs concernés ; comptes et clés gérés dans un seul annuaire.
- Sauvegardes, certificats et déploiements de plusieurs plateformes passés dans Jenkins, avec retour arrière automatique et alerte SMS.
- Journaux de connexion SSH centralisés dans Graylog.
- 18 documents techniques remis à l'équipe.

## État du projet

- Code et configurations réels propriété de l'agence (adresses, noms d'organismes, secrets) : non publiés.
- Fichiers de `exemples/` reconstruits à partir de la documentation de stage, réécrits de façon générique et marqués comme tels en tête de fichier.
- Schémas refaits à partir des schémas d'origine, avec un plan d'adressage fictif. Aucun organisme partenaire n'est nommé.
- Pas de chiffres de performance : les rapports de tests de charge portent sur des plateformes de l'agence.

## Mon rôle

- Toutes les réalisations ci-dessus, conduites au sein de l'équipe infrastructure et sécurité.
- Pile ELK montée en parallèle par un autre stagiaire : appui ponctuel, hors de mon périmètre.

---

Tous droits réservés. Étude de cas publiée à titre de portfolio ; les exemples de configuration sont fournis à titre d'illustration.
