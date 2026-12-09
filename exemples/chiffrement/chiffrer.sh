#!/usr/bin/env bash
# EXEMPLE RECONSTRUIT : chiffrement et déchiffrement de fichiers sensibles.
#   - symétrique (OpenSSL, AES-256) pour les gros fichiers locaux et les sauvegardes ;
#   - asymétrique (GPG) pour les fichiers échangés avec une autre équipe.
#
# Usage :
#   chiffrer.sh aes-chiffrer   <fichier>                 -> <fichier>.enc
#   chiffrer.sh aes-dechiffrer <fichier>.enc             -> <fichier>
#   chiffrer.sh gpg-chiffrer   <fichier> <destinataire>  -> <fichier>.gpg
#   chiffrer.sh gpg-dechiffrer <fichier>.gpg             -> <fichier>
#
# La phrase de passe AES est lue dans un fichier (chmod 600) désigné par
# CLE_AES_FICHIER, jamais passée en argument (elle serait visible dans ps).
set -euo pipefail

CLE_AES_FICHIER="${CLE_AES_FICHIER:-/etc/chiffrement/cle-aes}"

usage() { sed -n '2,13p' "$0"; exit 2; }

verifier_cle() {
    [[ -r "$CLE_AES_FICHIER" ]] || { echo "Clé introuvable : $CLE_AES_FICHIER" >&2; exit 1; }
    local droits
    droits=$(stat -c '%a' "$CLE_AES_FICHIER")
    [[ "$droits" == "600" || "$droits" == "400" ]] || { echo "Droits trop larges sur la clé ($droits)" >&2; exit 1; }
}

aes_chiffrer() {
    verifier_cle
    openssl enc -aes-256-cbc -salt -pbkdf2 -iter 200000 \
        -in "$1" -out "$1.enc" -pass "file:$CLE_AES_FICHIER"
    sha256sum "$1.enc" > "$1.enc.sha256"
    echo "Chiffré : $1.enc"
}

aes_dechiffrer() {
    verifier_cle
    sha256sum -c "$1.sha256"
    openssl enc -d -aes-256-cbc -pbkdf2 -iter 200000 \
        -in "$1" -out "${1%.enc}" -pass "file:$CLE_AES_FICHIER"
    echo "Déchiffré : ${1%.enc}"
}

gpg_chiffrer() {
    gpg --batch --yes --encrypt --sign --recipient "$2" --output "$1.gpg" "$1"
    echo "Chiffré pour $2 : $1.gpg"
}

gpg_dechiffrer() {
    gpg --batch --yes --decrypt --output "${1%.gpg}" "$1"
    echo "Déchiffré : ${1%.gpg}"
}

[[ $# -ge 2 ]] || usage
action="$1"; fichier="$2"
[[ -f "$fichier" ]] || { echo "Fichier introuvable : $fichier" >&2; exit 1; }

case "$action" in
    aes-chiffrer)   aes_chiffrer "$fichier" ;;
    aes-dechiffrer) aes_dechiffrer "$fichier" ;;
    gpg-chiffrer)   [[ $# -eq 3 ]] || usage; gpg_chiffrer "$fichier" "$3" ;;
    gpg-dechiffrer) gpg_dechiffrer "$fichier" ;;
    *) usage ;;
esac
