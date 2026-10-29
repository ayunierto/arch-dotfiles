# shellcheck shell=bash
# Helpers para instalar/desinstalar extras con bloques marcadores idempotentes.
#
# Cada bloque se identifica por un id y va delimitado por marcadores que usan el
# estilo de comentario propio del archivo (//, #, /* */):
#   >>> <id> >>>
#   ...contenido del bloque...
#   <<< <id> <<<
#
# module_block_add es idempotente (no-op si el bloque ya está) y module_block_del
# restaura el archivo byte a byte siempre que el bloque se inserte como líneas
# completas. El contenido de cada bloque vive en el install.sh del extra; el
# uninstall.sh solo necesita module_block_del.

module_block_installed() {
  local file="$1" id="$2"
  [[ -f "$file" ]] && rg -q -F ">>> ${id} >>>" "$file"
}

# module_preserve_meta <original> <copia>
#   Copia los permisos del original sobre la copia temporal. `mktemp` crea el
#   archivo en 600 y el `mv` final reemplaza el original con esa copia, así que
#   sin esto un `module install` pelaría el bit +x (rompió autostart/services).
module_preserve_meta() {
  chmod --reference="$1" "$2"
}

# module_block_add <archivo> <id> <ancla_regex> <bloque> [after|before]
#   Inserta <bloque> (multi-línea) tras la primera línea que cumpla <ancla_regex>
#   (o antes, con "before"). Muere si el archivo o el ancla no existen.
module_block_add() {
  local file="$1" id="$2" anchor="$3" block="$4" pos="${5:-after}"
  local tmp blk

  [[ -f "$file" ]] || die "module_block_add: no existe el archivo $file"
  module_block_installed "$file" "$id" && return 0

  rg -q -- "$anchor" "$file" \
    || die "module_block_add: ancla no encontrada en $file: $anchor"

  tmp="$(mktemp)"
  blk="$(mktemp)"
  printf '%s\n' "$block" >"$blk"

  if ! MOD_ANCHOR="$anchor" MOD_POS="$pos" MOD_BLOCK="$blk" awk '
    BEGIN {
      a = ENVIRON["MOD_ANCHOR"]
      p = ENVIRON["MOD_POS"]
      b = ENVIRON["MOD_BLOCK"]
      n = 0
      while ((getline line < b) > 0) blk[++n] = line
      close(b)
      done = 0
    }
    !done && $0 ~ a {
      if (p == "before")
        for (i = 1; i <= n; i++) print blk[i]
      print
      if (p == "after")
        for (i = 1; i <= n; i++) print blk[i]
      done = 1
      next
    }
    { print }
    END { if (!done) exit 1 }
  ' "$file" >"$tmp"; then
    rm -f "$tmp" "$blk"
    die "module_block_add: fallo al insertar el bloque '${id}' en $file"
  fi

  rm -f "$blk"
  module_preserve_meta "$file" "$tmp"
  mv "$tmp" "$file"
}

# module_block_del <archivo> <id>
#   Borra desde la línea con ">>> <id> >>>" hasta la línea con "<<< <id> <<<"
#   (incluidas). Idempotente: no-op si el bloque no está.
module_block_del() {
  local file="$1" id="$2" tmp

  [[ -f "$file" ]] || return 0
  module_block_installed "$file" "$id" || return 0

  tmp="$(mktemp)"
  if ! awk -v s=">>> ${id} >>>" -v e="<<< ${id} <<<" '
    {
      if (inblock) {
        if (index($0, e)) inblock = 0
        next
      }
      if (index($0, s)) {
        inblock = 1
        next
      }
      print
    }
    END { if (inblock) exit 1 }
  ' "$file" >"$tmp"; then
    rm -f "$tmp"
    die "module_block_del: bloque '${id}' sin cerrar en $file"
  fi

  module_preserve_meta "$file" "$tmp"
  mv "$tmp" "$file"
}
