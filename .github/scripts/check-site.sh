#!/usr/bin/env bash
# Vérifie le site avant sa publication : syntaxe, liens, fichiers des applications et accord avec le README.
set -euo pipefail
cd "$(dirname "$0")/../.."

status=0
fail() {
    echo "✗ $*" >&2
    status=1
}

node --check site/app.js || status=1

# Fichiers locaux, et fichiers du dépôt désignés par un lien GitHub.
while read -r link; do
    case $link in
        https://github.com/hdg-zero/hdg-hyprland/blob/main/*) file=${link#*/blob/main/} ;;
        https://hdg-zero.github.io/hdg-hyprland/?*) file=site/${link#*/hdg-hyprland/} ;;
        http* | '#'*) continue ;;
        *) file=site/$link ;;
    esac
    [[ -e $file ]] || fail "lien sans cible : $link"
done < <(grep -oP '(?:(?:href|src)="|content="(?=https:))\K[^"]+' site/index.html)

# Chaque ancre et chaque identifiant employé par le script existe dans la page.
while read -r id; do
    grep -q "id=\"$id\"" site/index.html || fail "identifiant absent de la page : $id"
done < <({
    grep -oP 'href="#\K[^"]+' site/index.html
    grep -oP '\$\("\K[^"]+' site/app.js
} | sort -u)

# Chaque application a son icône, sa capture et son lien ; la liste est celle du README.
on_site=$(grep -oP 'data-app="\K[^"]+' site/index.html | sort)
in_readme=$(grep -oP '^\| \[\Khdg-[a-z]+(?=\]\(https://github\.com/hdg-zero/)' README.md | sort)
[[ $on_site == "$in_readme" ]] || fail "applications différentes entre le site et le README :"$'\n'"$(diff <(echo "$on_site") <(echo "$in_readme"))"
for app in $on_site; do
    [[ -e site/img/$app.svg && -e site/img/$app.webp ]] || fail "icône ou capture absente : $app"
    grep -q "href=\"https://hdg-zero.github.io/$app/\"" site/index.html || fail "lien vers le site absent : $app"
done

((status == 0)) && echo "Site vérifié."
exit "$status"
