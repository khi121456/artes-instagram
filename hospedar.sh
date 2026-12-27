#!/usr/bin/env bash
# Envia arquivos já aprovados e mostra o endereço público de cada um.
# Uso: ./hospedar.sh arte.jpg [video.mp4 ...]
set -euo pipefail
[ $# -gt 0 ] || { echo "Uso: $0 arquivo.jpg|arquivo.mp4 ..." >&2; exit 2; }
raiz=$(cd "$(dirname "$0")" && pwd); nomes=()
for f in "$@"; do
  tipo=$(file -b --mime-type "$f")
  case $tipo in image/jpeg) ext=jpg;; video/mp4) ext=mp4;; *) echo "$f é $tipo. A Meta só aceita JPEG e MP4." >&2; exit 1;; esac
  [ "$(stat -c %s "$f")" -lt 95000000 ] || { echo "$f passa de 95 MB, limite do GitHub." >&2; exit 1; }
  nome="artes/$(sha256sum "$f" | cut -c1-16).$ext"; mkdir -p "$raiz/artes"
  [ "$(realpath "$f")" = "$raiz/$nome" ] || cp "$f" "$raiz/$nome"
  nomes+=("$nome")
done
cd "$raiz"; git add -- "${nomes[@]}"
git diff --cached --quiet -- "${nomes[@]}" || git -c user.name=Claude -c user.email=noreply@anthropic.com commit -qm "Adiciona arte aprovada" -- "${nomes[@]}"
git push -q origin HEAD:main
repo=$(git remote get-url origin | sed -E 's#^.*github\.com[:/]##; s#\.git$##'); versao=$(git rev-parse HEAD)
for n in "${nomes[@]}"; do
  url="https://raw.githubusercontent.com/$repo/$versao/$n"; codigo=
  for _ in 1 2 3 4 5; do codigo=$(curl -sS -o /dev/null -w '%{http_code}' "$url" || true); [ "$codigo" = 200 ] && break; sleep 3; done
  [ "$codigo" = 200 ] || { echo "Enviado, mas o endereço respondeu $codigo. O repositório está público?" >&2; exit 1; }
  echo "$url"
done
