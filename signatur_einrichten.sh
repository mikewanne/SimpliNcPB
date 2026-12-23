#!/bin/bash
# Einmalig je Mac: legt ein eigenes Zertifikat nur zum Unterschreiben dieser App an. Ohne feste Unterschrift ist jeder Bau für macOS ein
# neues Programm, und es fragt jedes Mal wieder nach Dokumente, Downloads und Wechsellaufwerken. build.sh benutzt es, wenn es da ist.
# Der Schlüssel liegt in einem eigenen Schlüsselbund, dessen zufälliges Kennwort im Anmelde-Schlüsselbund. Am Vertrauen des Systems
# ändert sich nichts: Das Zertifikat gilt nirgends als vertrauenswürdig, es macht nur die Bauten untereinander wiedererkennbar.
set -euo pipefail
[ "$(uname)" = Darwin ] || { echo "Nur für macOS."; exit 1; }
DIENST=simplinc-pb-signatur
BUND="$HOME/Library/Keychains/$DIENST.keychain-db"
[ -e "$BUND" ] && { echo "Gibt es schon: $BUND"; exit 0; }
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT; chmod 700 "$T"
cat > "$T/c.cnf" <<'E'
[req]
distinguished_name=dn
x509_extensions=v3
prompt=no
[dn]
CN=SimpliNC PB (eigener Bau)
[v3]
basicConstraints=critical,CA:false
keyUsage=critical,digitalSignature
extendedKeyUsage=critical,codeSigning
E
P=$(/usr/bin/openssl rand -hex 24)
/usr/bin/openssl req -x509 -newkey rsa:2048 -nodes -days 7300 -config "$T/c.cnf" -keyout "$T/k.pem" -out "$T/c.pem" 2>/dev/null
/usr/bin/openssl pkcs12 -export -inkey "$T/k.pem" -in "$T/c.pem" -out "$T/p.p12" -passout "pass:$P" 2>/dev/null
security add-generic-password -U -a "$DIENST" -s "$DIENST" -w "$P"
security create-keychain -p "$P" "$BUND"
security set-keychain-settings -lut 600 "$BUND"
security unlock-keychain -p "$P" "$BUND"
security import "$T/p.p12" -k "$BUND" -P "$P" -T /usr/bin/codesign >/dev/null
security set-key-partition-list -S apple-tool:,apple:,codesign: -s -k "$P" "$BUND" >/dev/null 2>&1
security lock-keychain "$BUND"
echo "Fertig. Ab dem nächsten ./build.sh trägt die App eine feste Unterschrift. macOS fragt danach noch einmal nach den Ordnern."
