#!/usr/bin/env bash
# Test SAST des 4 failles avec Semgrep (regles dans .semgrep/).
# Usage : sast-check.sh vulnerable|fixed
#   vulnerable : le test REUSSIT si les 4 failles sont detectees
#   fixed      : le test REUSSIT si aucune faille n'est detectee
MODE="${1:?usage: sast-check.sh vulnerable|fixed}"
semgrep --metrics=off --config .semgrep --json --quiet src > semgrep.json || true
python3 - "$MODE" <<'PY'
import json, sys
mode = sys.argv[1]
trouvees = {r["check_id"].split(".")[-1] for r in json.load(open("semgrep.json"))["results"]}
failles = {
    "F1 Injection SQL":  ["meditrack-f1-sql-injection"],
    "F2 IDOR":           ["meditrack-f2-idor"],
    "F3 Actuator":       ["meditrack-f3-actuator-open", "meditrack-f3-actuator-properties"],
    "F4 Path Traversal": ["meditrack-f4-path-traversal"],
}
attendu = mode == "vulnerable"
ko = 0
print(f"{'Faille':<20}{'Detectee':<12}{'Attendu':<12}Test")
for nom, regles in failles.items():
    detectee = any(r in trouvees for r in regles)
    ok = detectee == attendu
    ko += 0 if ok else 1
    print(f"{nom:<20}{'oui' if detectee else 'non':<12}{'oui' if attendu else 'non':<12}{'OK' if ok else 'ECHEC'}")
sys.exit(1 if ko else 0)
PY
