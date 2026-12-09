# Exemples reconstruits

Les fichiers de ce dossier sont des **exemples reconstruits**. Ils ne sont pas copiés depuis les serveurs de l'agence : ils ont été réécrits après le stage, à partir de ma documentation et de mes notes, pour montrer la démarche sans exposer d'information interne.

- Toutes les adresses sont fictives : réseaux `10.x` inventés et plages de documentation (`192.0.2.0/24`, `198.51.100.0/24`, `203.0.113.0/24`).
- Les noms de domaine sont en `.example`, les comptes sont inventés.
- Les secrets sont des emplacements à remplir (`<a-remplir>`), jamais des valeurs.
- Quand le format a changé depuis 2024 (par exemple `ipsec.conf` remplacé par `swanctl.conf` dans strongSwan), l'exemple utilise le format actuel et le signale en tête de fichier.

| Dossier | Contenu | Contrôle |
|---|---|---|
| `vpn/` | `swanctl.conf` de la passerelle centrale (un tunnel IKEv1, un tunnel IKEv2, PSK ou certificats), routage noyau, règles nftables | `nft -c` (dans un espace de noms réseau jetable) |
| `ldap-sssd/` | `sssd.conf`, réglage `sshd` qui lit les clés dans l'annuaire, LDIF d'un utilisateur fictif | relecture |
| `jenkins/` | `Jenkinsfile` : sauvegarde, mise à jour, vérification, retour arrière automatique, alerte SMS | relecture |
| `charge/` | `locustfile.py` : scénario de montée en charge avec verdict automatique | `python3 -m py_compile` |
| `chiffrement/` | `chiffrer.sh` : OpenSSL AES-256 et GPG, clé lue dans un fichier protégé | `bash -n`, `shellcheck` |

Ces fichiers servent d'illustration. Ils sont cohérents et syntaxiquement valides, mais ils n'ont pas été rejoués sur une infrastructure réelle depuis leur réécriture.
