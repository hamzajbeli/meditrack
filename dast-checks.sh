#!/usr/bin/env bash
# Test DAST (boite noire) des 4 failles : on attaque l'application qui tourne.
# Usage : dast-checks.sh vulnerable|fixed
#   variables : DAST_USER (patient1), DAST_PASSWORD, BASE_URL (defaut http://localhost:8081)
#   vulnerable : le test REUSSIT si les 4 attaques aboutissent
#   fixed      : le test REUSSIT si aucune attaque n'aboutit
MODE="${1:?usage: dast-checks.sh vulnerable|fixed}"
BASE="${BASE_URL:-http://localhost:8081}"
U="${DAST_USER:?DAST_USER manquant}"; P="${DAST_PASSWORD:?DAST_PASSWORD manquant}"

# F1 : UNION SELECT qui lit la table des comptes (empreintes bcrypt)
curl -sG -u "$U:$P" --data-urlencode "nom=zzz' UNION SELECT id, username, password FROM app_user -- " \
  "$BASE/api/me/recherche" | grep -q '\$2a\$' && f1=1 || f1=0
# F2 : patient1 lit le dossier numero 2 (propriete de patient2)
curl -s -u "$U:$P" "$BASE/api/me/dossiers/2" | grep -q '"ownerUsername":"patient2"' && f2=1 || f2=0
# F3 : /actuator/env sans aucune authentification
[ "$(curl -s -o /dev/null -w '%{http_code}' "$BASE/actuator/env")" = "200" ] && f3=1 || f3=0
# F4 : lecture de /etc/passwd par traversee de chemin
curl -s -u "$U:$P" "$BASE/api/me/document?nom=../../etc/passwd" | grep -q 'root:x:0:0' && f4=1 || f4=0

[ "$MODE" = "vulnerable" ] && attendu=1 || attendu=0
ko=0
printf '%-20s%-14s%-12s%s\n' Faille Exploitable Attendu Test
i=0
for nom in "F1 Injection SQL" "F2 IDOR" "F3 Actuator" "F4 Path Traversal"; do
  i=$((i+1)); v=$(eval echo \$f$i)
  [ "$v" = "$attendu" ] && r=OK || { r=ECHEC; ko=1; }
  printf '%-20s%-14s%-12s%s\n' "$nom" "$([ "$v" = 1 ] && echo oui || echo non)" "$([ "$attendu" = 1 ] && echo oui || echo non)" "$r"
done
exit $ko
