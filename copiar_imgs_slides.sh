#!/usr/bin/env bash
# Copia a slides/ad/imgs/ las imágenes que usan las presentaciones de slides/ad/*.md,
# tomándolas de docs/ad/imgs/. Solo copia las que faltan o han cambiado.
#
# Uso (desde la raíz del repo, sox o sin):
#   ./copiar_imgs_slides.sh            copia
#   ./copiar_imgs_slides.sh --simular  solo muestra qué haría

set -u
SIMULAR=0
[ "${1:-}" = "--simular" ] && SIMULAR=1

SLIDES=slides/ad
ORIGEN=docs/ad

if [ ! -d "$SLIDES" ] || [ ! -d "$ORIGEN" ]; then
  echo "Ejecuta el script desde la raíz del repo (no encuentro $SLIDES o $ORIGEN)." >&2
  exit 1
fi

copiadas=0; iguales=0; faltan=0

# Rutas del tipo imgs/... dentro de src="..." o (...) en los .md de las slides
for img in $(grep -ohE 'imgs/[^")[:space:]]+' "$SLIDES"/*.md | sort -u); do
  src="$ORIGEN/$img"
  dst="$SLIDES/$img"
  if [ ! -f "$src" ]; then
    if [ -f "$dst" ]; then
      iguales=$((iguales+1))            # existe solo en slides (p. ej. SVG propios)
    else
      echo "FALTA   $img (no está en $ORIGEN ni en $SLIDES)"
      faltan=$((faltan+1))
    fi
    continue
  fi
  if [ -f "$dst" ] && cmp -s "$src" "$dst"; then
    iguales=$((iguales+1))
    continue
  fi
  echo "COPIAR  $img"
  if [ $SIMULAR -eq 0 ]; then
    mkdir -p "$(dirname "$dst")"
    cp "$src" "$dst"
  fi
  copiadas=$((copiadas+1))
done

echo
[ $SIMULAR -eq 1 ] && echo "(simulación: no se ha copiado nada)"
echo "Copiadas: $copiadas · Ya estaban: $iguales · No encontradas: $faltan"
