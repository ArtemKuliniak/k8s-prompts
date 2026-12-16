#!/usr/bin/env bash
# Generates yaml/<name>.yaml from prompts/<name>.txt with kubectl-ai.
# Usage: ./generate.sh            -> all prompts
#        ./generate.sh app-job    -> only the given names
set -uo pipefail
cd "$(dirname "$0")"

MODEL="${MODEL:-gemini-pro-latest}"
RETRIES="${RETRIES:-6}"
# Without this kubectl-ai wraps long lines at 80 columns and breaks the YAML.
export KUBECTL_AI_TERM_WIDTH=1000
SYSTEM="$(cat prompts/_system.txt)"
mkdir -p yaml

# kubectl-ai renders the answer as Markdown, and a yaml code block comes out
# indented and padded: strip ANSI colors, code fences, trailing padding,
# blank lines at the edges and the common left indent.
clean() {
  sed -e 's/\x1b\[[0-9;]*m//g' -e '/^[[:space:]]*```/d' -e 's/[[:space:]]*$//' |
  awk '
    { lines[NR] = $0 }
    NF { if (!first) first = NR; last = NR
         match($0, /^ */); if (min == "" || RLENGTH < min) min = RLENGTH }
    END { for (i = first; i <= last; i++) print substr(lines[i], min + 1) }'
}

if [ $# -gt 0 ]; then names=("$@"); else
  names=(); for f in prompts/app*.txt; do names+=("$(basename "$f" .txt)"); done
fi

failed=()
for name in "${names[@]}"; do
  ok=""
  for attempt in $(seq 1 "$RETRIES"); do
    echo "==> $name (attempt $attempt)"
    out="$(kubectl-ai --model "$MODEL" --quiet "$SYSTEM

Task: $(cat "prompts/$name.txt")" 2>/dev/null | clean)"
    if grep -q '^apiVersion:' <<<"$out" && ! grep -q '^Error' <<<"$out"; then
      printf '%s\n' "$out" > "yaml/$name.yaml"; ok=1; break
    fi
    [ "$attempt" -lt "$RETRIES" ] && sleep $((attempt * 15))
  done
  [ -n "$ok" ] || failed+=("$name")
done

echo "Generated: $(( ${#names[@]} - ${#failed[@]} ))/${#names[@]}"
if [ ${#failed[@]} -gt 0 ]; then
  echo "Failed: ${failed[*]}  (rerun: ./generate.sh ${failed[*]})"; exit 1
fi
