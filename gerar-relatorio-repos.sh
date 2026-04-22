#!/usr/bin/env bash
set -euo pipefail

AUTHOR_NAME="C1351057 FRANCISCO EMANNUEL ARAUJO DE MORAIS"
START_DATE="2026-04-01 00:00:00"
END_DATE="2026-04-21 23:59:59"

PROJECTS_BASE="/c/Users/C1351057/Desenvolvimento/BACK"
OUTPUT_BASE="/c/Users/C1351057/OneDrive - Banco do Brasil S.A/OF"

IGNORE_REGEX='(^|/)(package\.json|package-lock\.json|CHANGELOG\.md)$'

# JS -> arquivos .ts entram como JS
# TS -> usa os códigos específicos de TS
TS_MODE="JS"

TS_ALTA_THRESHOLD=30

ANO="$(date -d "$START_DATE" +%Y)"
MES="$(date -d "$START_DATE" +%m)"
OUTPUT_DIR="${OUTPUT_BASE}/${ANO}/${MES}"

mkdir -p "$OUTPUT_DIR"

sanitizarMensagemCommit() {
  local mensagem="$1"
  mensagem="${mensagem//$'\n'/ }"
  echo "${mensagem//;/,}"
}

extrairTarefa() {
  local mensagem="$1"

  if [[ "$mensagem" =~ \[(TAREFA_[0-9]+)\] ]]; then
    echo "${BASH_REMATCH[1]}"
    return
  fi

  echo ""
}

deveIgnorarArquivo() {
  local arquivo="$1"
  [[ "$arquivo" =~ $IGNORE_REGEX ]]
}

resolverArquivoFinal() {
  local status="$1"
  local arquivoOrigem="$2"
  local arquivoDestino="$3"

  if [[ "$status" == R* ]]; then
    echo "$arquivoDestino"
    return
  fi

  echo "$arquivoOrigem"
}

contarLinhasAlteradas() {
  local repoPath="$1"
  local hash="$2"
  local arquivo="$3"

  git -C "$repoPath" diff --numstat "${hash}^!" -- "$arquivo" | awk '
    function normalizar(valor) {
      return valor ~ /^[0-9]+$/ ? valor : 0
    }
    {
      adicionadas += normalizar($1)
      removidas += normalizar($2)
    }
    END {
      print adicionadas + removidas + 0
    }
  '
}

detectarCategoria() {
  local arquivo="$1"
  local mensagemCommit="$2"
  local arquivoLower
  local mensagemLower

  arquivoLower="$(echo "$arquivo" | tr '[:upper:]' '[:lower:]')"
  mensagemLower="$(echo "$mensagemCommit" | tr '[:upper:]' '[:lower:]')"

  if [[ "$arquivoLower" =~ (^|/)(__tests__|tests?|__mocks__)(/|$) ]] \
    || [[ "$arquivoLower" =~ \.(spec|test)\.(ts|tsx|js|jsx)$ ]]; then
    echo "TESTE"
    return
  fi

  if [[ "$arquivoLower" =~ (^|/)(swagger|openapi|api-docs?|docs/api)(/|$) ]] \
    || [[ "$arquivoLower" =~ \.(swagger|openapi)\.(json|ya?ml)$ ]] \
    || [[ "$mensagemLower" =~ swagger|openapi ]]; then
    echo "SWAGGER"
    return
  fi

  if [[ "$arquivoLower" =~ \.(json|xml)$ ]]; then
    echo "JSON"
    return
  fi

  if [[ "$arquivoLower" =~ \.(ts|tsx)$ ]]; then
    echo "TS"
    return
  fi

  if [[ "$arquivoLower" =~ \.(js|jsx)$ ]]; then
    echo "JS"
    return
  fi

  echo "OUTRO"
}

resolverArquivoSaida() {
  local repoPath="$1"
  local status="$2"
  local arquivo="$3"
  local mensagemCommit="$4"
  local hash="$5"
  local categoria
  local linhasAlteradas

  categoria="$(detectarCategoria "$arquivo" "$mensagemCommit")"

  case "$categoria" in
    TESTE)
      if [[ "$status" == A ]]; then
        echo "51018"
        return
      fi

      if [[ "$status" == M || "$status" == R* ]]; then
        echo "51021"
        return
      fi
      ;;
    SWAGGER)
      if [[ "$status" == A ]]; then
        echo "5258"
        return
      fi

      if [[ "$status" == M || "$status" == R* ]]; then
        echo "5259"
        return
      fi
      ;;
    JSON)
      if [[ "$status" == A ]]; then
        echo "5107"
        return
      fi

      if [[ "$status" == M || "$status" == R* ]]; then
        echo "5108"
        return
      fi
      ;;
    TS)
      if [[ "$TS_MODE" == "JS" ]]; then
        if [[ "$status" == A ]]; then
          echo "5105"
          return
        fi

        if [[ "$status" == M || "$status" == R* ]]; then
          echo "5106"
          return
        fi
      fi

      if [[ "$status" == A ]]; then
        echo "51513"
        return
      fi

      if [[ "$status" == M || "$status" == R* ]]; then
        linhasAlteradas="$(contarLinhasAlteradas "$repoPath" "$hash" "$arquivo")"

        if (( linhasAlteradas >= TS_ALTA_THRESHOLD )); then
          echo "51514_ALTA"
          return
        fi

        echo "51514_BAIXA"
        return
      fi
      ;;
    JS)
      if [[ "$status" == A ]]; then
        echo "5105"
        return
      fi

      if [[ "$status" == M || "$status" == R* ]]; then
        echo "5106"
        return
      fi
      ;;
  esac

  echo ""
}

obterQuantidadeRegistros() {
  local arquivoTmp="$1"
  wc -l < "$arquivoTmp" | tr -d '[:space:]'
}

escreverBlocoSeTiverConteudo() {
  local arquivoTmp="$1"
  local cabecalhoSemColchete="$2"
  local arquivoSaida="$3"
  local quantidade

  if [[ ! -s "$arquivoTmp" ]]; then
    return
  fi

  quantidade="$(obterQuantidadeRegistros "$arquivoTmp")"

  echo "[${cabecalhoSemColchete} | Quantidade=${quantidade}]" >> "$arquivoSaida"
  cat "$arquivoTmp" >> "$arquivoSaida"
  echo "" >> "$arquivoSaida"
}

processarRepositorio() {
  local repoPath="$1"
  local repoName
  local outputFile
  local possuiCommit

  repoName="$(basename "$repoPath")"
  outputFile="${OUTPUT_DIR}/relatorio_${repoName}_${START_DATE:0:10}_a_${END_DATE:0:10}.txt"

  possuiCommit="$(
    git -C "$repoPath" log \
      --all \
      --since="$START_DATE" \
      --until="$END_DATE" \
      --author="$AUTHOR_NAME" \
      --pretty=format:'%H' \
      | head -n 1 || true
  )"

  if [[ -z "$possuiCommit" ]]; then
    return
  fi

  local tmp5105 tmp5106 tmp5107 tmp5108 tmp51018 tmp51021 tmp5258 tmp5259 tmp51513 tmp51514Baixa tmp51514Alta
  declare -A registrosJaExportados

  tmp5105="$(mktemp)"
  tmp5106="$(mktemp)"
  tmp5107="$(mktemp)"
  tmp5108="$(mktemp)"
  tmp51018="$(mktemp)"
  tmp51021="$(mktemp)"
  tmp5258="$(mktemp)"
  tmp5259="$(mktemp)"
  tmp51513="$(mktemp)"
  tmp51514Baixa="$(mktemp)"
  tmp51514Alta="$(mktemp)"

  > "$tmp5105"
  > "$tmp5106"
  > "$tmp5107"
  > "$tmp5108"
  > "$tmp51018"
  > "$tmp51021"
  > "$tmp5258"
  > "$tmp5259"
  > "$tmp51513"
  > "$tmp51514Baixa"
  > "$tmp51514Alta"
  > "$outputFile"

  while IFS=$'\t' read -r hash mensagemCommit; do
    [[ -z "${hash:-}" ]] && continue

    local shortHash
    local mensagemTratada
    local tarefa

    tarefa="$(extrairTarefa "$mensagemCommit")"
    [[ -z "$tarefa" ]] && continue

    shortHash="${hash:0:10}"
    mensagemTratada="$(sanitizarMensagemCommit "$mensagemCommit")"

    while IFS=$'\t' read -r status arquivoOrigem arquivoDestino; do
      [[ -z "${status:-}" ]] && continue

      local arquivoFinal
      local codigoSaida
      local chaveDedupe

      arquivoFinal="$(resolverArquivoFinal "$status" "$arquivoOrigem" "$arquivoDestino")"

      if deveIgnorarArquivo "$arquivoFinal"; then
        continue
      fi

      codigoSaida="$(resolverArquivoSaida "$repoPath" "$status" "$arquivoFinal" "$mensagemCommit" "$hash")"
      [[ -z "$codigoSaida" ]] && continue

      chaveDedupe="${codigoSaida}|${tarefa}|${arquivoFinal}"

      if [[ -n "${registrosJaExportados[$chaveDedupe]:-}" ]]; then
        continue
      fi

      registrosJaExportados["$chaveDedupe"]=1

      case "$codigoSaida" in
        5105)
          echo "${repoName}/${arquivoFinal}#${shortHash};${mensagemTratada}" >> "$tmp5105"
          ;;
        5106)
          echo "${repoName}/${arquivoFinal}#${shortHash};${mensagemTratada}" >> "$tmp5106"
          ;;
        5107)
          echo "${repoName}/${arquivoFinal}#${shortHash};${mensagemTratada}" >> "$tmp5107"
          ;;
        5108)
          echo "${repoName}/${arquivoFinal}#${shortHash};${mensagemTratada}" >> "$tmp5108"
          ;;
        51018)
          echo "${repoName}/${arquivoFinal}#${shortHash};${mensagemTratada}" >> "$tmp51018"
          ;;
        51021)
          echo "${repoName}/${arquivoFinal}#${shortHash};${mensagemTratada}" >> "$tmp51021"
          ;;
        5258)
          echo "${repoName}/${arquivoFinal}#${shortHash};${mensagemTratada}" >> "$tmp5258"
          ;;
        5259)
          echo "${repoName}/${arquivoFinal}#${shortHash};${mensagemTratada}" >> "$tmp5259"
          ;;
        51513)
          echo "${repoName}/${arquivoFinal}#${shortHash};${mensagemTratada}" >> "$tmp51513"
          ;;
        51514_BAIXA)
          echo "${repoName}/${arquivoFinal}#${shortHash};${mensagemTratada}" >> "$tmp51514Baixa"
          ;;
        51514_ALTA)
          echo "${repoName}/${arquivoFinal}#${shortHash};${mensagemTratada}" >> "$tmp51514Alta"
          ;;
      esac

    done < <(git -C "$repoPath" diff-tree --root --no-commit-id --name-status -r -M "$hash")

  done < <(
    git -C "$repoPath" log \
      --all \
      --reverse \
      --no-merges \
      --since="$START_DATE" \
      --until="$END_DATE" \
      --author="$AUTHOR_NAME" \
      --pretty=format:$'%H\t%s'
  )

  escreverBlocoSeTiverConteudo \
    "$tmp5105" \
    "5.10.5 | CRIAR_JS | Criação de JS | Implementação de Software | Plataforma Distribuída | Criação de JavaScript" \
    "$outputFile"

  escreverBlocoSeTiverConteudo \
    "$tmp5106" \
    "5.10.6 | ALT_JS | Alteração de JS | Implementação de Software | Plataforma Distribuída | Alteração de JavaScript" \
    "$outputFile"

  escreverBlocoSeTiverConteudo \
    "$tmp5107" \
    "5.10.7 | CRIAR_JSON | Criação json/xml | Implementação de Software | Plataforma Distribuída | Criação de arquivo chave/valor ou tipo XML" \
    "$outputFile"

  escreverBlocoSeTiverConteudo \
    "$tmp5108" \
    "5.10.8 | ALT_JSON | Alteração json/xml | Implementação de Software | Plataforma Distribuída | Alteração de arquivo chave/valor ou tipo XML" \
    "$outputFile"

  escreverBlocoSeTiverConteudo \
    "$tmp51018" \
    "5.10.18 | CRIAR_TESTE | Criação de teste | Implementação de Software | Plataforma Distribuída | Criação de objeto de teste automatizado" \
    "$outputFile"

  escreverBlocoSeTiverConteudo \
    "$tmp51021" \
    "5.10.21 | ALT_TESTE | Alteração de teste | Implementação de Software | Plataforma Distribuída | Alteração de objeto de teste automatizado" \
    "$outputFile"

  escreverBlocoSeTiverConteudo \
    "$tmp5258" \
    "5.25.8 | CRIAR_SWAGGER | Criação Swagger | Implementação de Software | Design de API | Elaborar documento Swagger" \
    "$outputFile"

  escreverBlocoSeTiverConteudo \
    "$tmp5259" \
    "5.25.9 | ALT_SWAGGER | Alteração Swagger | Implementação de Software | Design de API | Alteração de documento Swagger" \
    "$outputFile"

  if [[ "$TS_MODE" == "TS" ]]; then
    escreverBlocoSeTiverConteudo \
      "$tmp51513" \
      "5.15.13 | CRIAR_TS | Criação de arquivo .ts | Implementação de Software | Software de Infraestrutura | Definição e criação de objetos de integração e negócio Node.js/GoLang/Kotlin;" \
      "$outputFile"

    escreverBlocoSeTiverConteudo \
      "$tmp51514Baixa" \
      "5.15.14 | ALT_TS_BAIXA | Alteração de arquivo .ts (baixa) | Implementação de Software | Software de Infraestrutura | Alteração de objetos de integração e negócio Node.js/GoLang/Kotlin;" \
      "$outputFile"

    escreverBlocoSeTiverConteudo \
      "$tmp51514Alta" \
      "5.15.14 | ALT_TS_ALTA | Alteração de arquivo .ts (alta) | Implementação de Software | Software de Infraestrutura | Alteração de objetos de integração e negócio Node.js/GoLang/Kotlin;" \
      "$outputFile"
  fi

  rm -f \
    "$tmp5105" \
    "$tmp5106" \
    "$tmp5107" \
    "$tmp5108" \
    "$tmp51018" \
    "$tmp51021" \
    "$tmp5258" \
    "$tmp5259" \
    "$tmp51513" \
    "$tmp51514Baixa" \
    "$tmp51514Alta"

  if [[ ! -s "$outputFile" ]]; then
    rm -f "$outputFile"
    return
  fi

  echo "Relatório gerado: $outputFile"
}

while IFS= read -r -d '' gitDir; do
  repoPath="$(dirname "$gitDir")"
  processarRepositorio "$repoPath"
done < <(find "$PROJECTS_BASE" -type d -name ".git" -print0)

echo "Concluído. Relatórios salvos em: $OUTPUT_DIR"
