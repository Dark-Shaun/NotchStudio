#!/usr/bin/env bash
# Creates a free, self-signed code-signing certificate in your login Keychain, used only to sign
# Notch Studio on this Mac. With it, every build keeps the same identity, so macOS remembers the
# permissions you gave (Calendar, Music) across rebuilds and updates. No Apple account needed.
# Safe to run twice (it does nothing if the certificate exists). Remove it in Keychain Access.
set -euo pipefail

name="Notch Studio Local Signing"
keychain="$HOME/Library/Keychains/login.keychain-db"

if security find-certificate -c "$name" "$keychain" >/dev/null 2>&1; then
  echo "'$name' already exists. Nothing to do."
  exit 0
fi

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT   # the private key never stays on disk outside the Keychain
cat > "$work/cert.cnf" <<CNF
[req]
distinguished_name = dn
prompt = no
x509_extensions = ext
[dn]
CN = $name
[ext]
basicConstraints = critical, CA:false
keyUsage = critical, digitalSignature
extendedKeyUsage = critical, codeSigning
CNF

openssl req -x509 -newkey rsa:2048 -nodes -days 3650 -config "$work/cert.cnf" \
  -keyout "$work/key.pem" -out "$work/cert.pem" 2>/dev/null
password="$(openssl rand -hex 16)"
openssl pkcs12 -export -inkey "$work/key.pem" -in "$work/cert.pem" -name "$name" \
  -out "$work/identity.p12" -passout "pass:$password" 2>/dev/null
security import "$work/identity.p12" -k "$keychain" -P "$password" -T /usr/bin/codesign >/dev/null
echo "Created '$name' in your login Keychain."
