#!/usr/bin/env bash
set -euo pipefail

if [[ $(uname -s) != Linux ]]; then
  printf '%s\n' 'Execute este teste no Linux para isolar os salvamentos com XDG_DATA_HOME.' >&2
  exit 1
fi

projeto=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
dados=$(mktemp -d)
trap 'rm -rf -- "$dados"' EXIT
mkdir "$dados/teclado" "$dados/toque" "$dados/trilha" "$dados/relogio" "$dados/chuva" "$dados/margem"
mkdir "$dados/porta-teclado" "$dados/porta-toque"
mkdir "$dados/baus-teclado" "$dados/baus-toque" "$dados/bau-versao-4" "$dados/bau-versao-5"
mkdir "$dados/passos-teclado" "$dados/passos-toque"
mkdir "$dados/brasa-toque" "$dados/mundo" "$dados/mundo-toque" "$dados/colisoes"

executar() {
  local fase=$1
  shift
  local saida
  if ! saida=$(CASTLE_TEST_DATA_HOME="$XDG_DATA_HOME" godot --headless --path "$projeto" --fixed-fps 60 --quit-after 10000 \
    --script res://tests/tutorial.gd -- "$fase" "$@" 2>&1); then
    printf '%s\n' "$saida" >&2
    return 1
  fi
  printf '%s\n' "$saida"
  [[ "$saida" == *"PASS $fase"* && "$saida" != *'SCRIPT ERROR:'* && "$saida" != *'ERROR:'* ]]
}

mkdir "$dados/propriedade"
export XDG_DATA_HOME="$dados/propriedade"
executar propriedade

export XDG_DATA_HOME="$dados/porta-teclado"
executar porta

export XDG_DATA_HOME="$dados/porta-toque"
executar porta --touch

export XDG_DATA_HOME="$dados/passos-teclado"
executar som_passos

export XDG_DATA_HOME="$dados/passos-toque"
executar som_passos --touch

export XDG_DATA_HOME="$dados/baus-teclado"
executar baus
executar baus_retomados
executar treinar
executar retomar

export XDG_DATA_HOME="$dados/baus-toque"
executar baus --touch
executar baus_retomados --touch

export XDG_DATA_HOME="$dados/bau-versao-4"
executar pegar
cp -a "$dados/bau-versao-4/." "$dados/bau-versao-5/"
executar formato_antigo 4
executar equipar

export XDG_DATA_HOME="$dados/bau-versao-5"
executar formato_antigo 5
executar equipar

export XDG_DATA_HOME="$dados/teclado"
for fase in pegar equipar som_espada treinar retomar nivel; do
  executar "$fase"
done

partida="$XDG_DATA_HOME/godot/app_userdata/Castle of Scales"
printf '[partida]\nversao=1\n' > "$partida/partida.cfg"
executar backup
printf '[partida]\nversao=1\n' > "$partida/partida.anterior.cfg"
executar invalido

export XDG_DATA_HOME="$dados/toque"
for fase in pegar equipar som_espada treinar retomar; do
  executar "$fase" --touch
done

# Um salvamento da Entrega 1 ainda abre e permite concluir a nova missão.
executar formato_antigo 1
for fase in trilha visao risco vencer trilha_salva; do
  executar "$fase" --touch
done

export XDG_DATA_HOME="$dados/trilha"
for fase in pegar equipar treinar retomar; do
  executar "$fase"
done
cp -a "$dados/trilha/." "$dados/mundo/"
cp -a "$dados/trilha/." "$dados/mundo-toque/"
executar trilha
cp -a "$dados/trilha/." "$dados/chuva/"
for fase in visao risco vencer trilha_salva; do
	executar "$fase"
done
cp -a "$dados/trilha/." "$dados/margem/"

export XDG_DATA_HOME="$dados/toque"
executar infusoes --touch
executar infusoes_retomadas --touch

export XDG_DATA_HOME="$dados/margem"
executar formato_antigo 3
for fase in infusoes infusoes_retomadas margem margem_retomada margem_apos_cheia; do
  executar "$fase"
done
cp -a "$dados/margem/." "$dados/brasa-toque/"
executar formato_antigo 6
executar brasa_espera
executar brasa_retomado

export XDG_DATA_HOME="$dados/brasa-toque"
executar brasa_espera --touch
executar brasa_retomado --touch

export XDG_DATA_HOME="$dados/relogio"
executar relogio
executar relogio_retomado

export XDG_DATA_HOME="$dados/chuva"
executar formato_antigo 2
executar chuva
executar chuva_retomada

export XDG_DATA_HOME="$dados/mundo"
executar mundo_continuo
executar mundo_retomado
executar formato_antigo 7
executar mundo_migrado

export XDG_DATA_HOME="$dados/mundo-toque"
executar mundo_continuo --touch
executar mundo_retomado --touch


export XDG_DATA_HOME="$dados/colisoes"
auditoria=$(CASTLE_TEST_DATA_HOME="$XDG_DATA_HOME" godot --headless --path "$projeto" \
  --fixed-fps 60 --quit-after 1800 --script res://tests/colisoes.gd 2>&1) || {
  printf '%s\n' "$auditoria" >&2
  exit 1
}
printf '%s\n' "$auditoria"
[[ "$auditoria" == *"PASS colisoes"* && "$auditoria" != *'SCRIPT ERROR:'* && "$auditoria" != *'ERROR:'* ]]

# Infraestrutura e migração do formato 8 para 9, isoladas dos demais saves.
mkdir "$dados/infraestrutura"
export XDG_DATA_HOME="$dados/infraestrutura"
infra=$(CASTLE_TEST_DATA_HOME="$XDG_DATA_HOME" godot --headless --path "$projeto" \
  --fixed-fps 60 --quit-after 1800 --script res://tests/infraestrutura_mapa.gd 2>&1) || {
  printf '%s\n' "$infra" >&2
  exit 1
}
printf '%s\n' "$infra"
[[ "$infra" == *"PASS infraestrutura_mapa"* && "$infra" != *'SCRIPT ERROR:'* && "$infra" != *'ERROR:'* ]]
