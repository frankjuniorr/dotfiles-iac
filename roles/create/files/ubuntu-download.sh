#!/bin/bash
# Imprime a URL da ISO desktop da última versão LTS do Ubuntu.
# LTS = release de abril (XX.04) com ano par; pega o point release mais recente (ex.: 26.04.1).

set -euo pipefail

BASE="https://releases.ubuntu.com"
HTML=$(curl -fsSL "$BASE/")

# Candidatos: X.04 ou X.04.Y com ano par, do mais novo para o mais antigo
CANDIDATES=$(echo "$HTML" \
  | grep -oP '(?<=href=")[0-9]{2}\.04(\.[0-9]+)*(?=/")' \
  | awk -F. '$1 % 2 == 0' \
  | sort -Vru)

for VERSION in $CANDIDATES; do
  URL="${BASE}/${VERSION}/ubuntu-${VERSION}-desktop-amd64.iso"
  if curl -fsI "$URL" -o /dev/null; then
    echo "$URL"
    exit 0
  fi
done

echo "Nenhuma ISO desktop LTS encontrada em $BASE" >&2
exit 1
