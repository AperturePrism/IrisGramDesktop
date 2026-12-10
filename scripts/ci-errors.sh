#!/usr/bin/env bash
# 从 GitHub Actions 日志里提取编译错误，便于批量修复适配问题。
#
# 用法:
#   ./scripts/ci-errors.sh              # 最近一次 run 的错误
#   ./scripts/ci-errors.sh <run-id>     # 指定 run
#   ./scripts/ci-errors.sh --list       # 列出所有 run
set -euo pipefail

REPO="${IRISGRAM_REPO:-AperturePrism/IrisGramDesktop}"
RUN_ID="${1:-}"

if [[ "${1:-}" == "--list" ]]; then
  gh run list --repo "$REPO" --limit 15 \
    --json databaseId,status,conclusion,displayTitle,createdAt \
    --jq '.[] | "\(.databaseId)  \(.status)/\(.conclusion // "-")  \(.createdAt)  \(.displayTitle)"'
  exit 0
fi

if [[ -z "$RUN_ID" ]]; then
  RUN_ID=$(gh run list --repo "$REPO" --limit 1 --json databaseId -q '.[0].databaseId')
fi

echo "== run $RUN_ID =="
gh run view "$RUN_ID" --repo "$REPO" --json status,conclusion,jobs \
  -q '"status: " + .status + "  conclusion: " + (.conclusion // "-")' || exit 1
echo

echo "== 步骤 =="
gh run view "$RUN_ID" --repo "$REPO" --json jobs \
  -q '[.jobs[0].steps[]? | "  \(.conclusion // .status) | \(.name)"] | join("\n")' || exit 1
echo

echo "== 编译错误 =="
LOG=$(gh run view "$RUN_ID" --repo "$REPO" --log-failed 2>/dev/null || true)
if [[ -z "$LOG" ]]; then
  echo "(无失败日志；run 可能仍在进行或步骤未失败)"
  exit 0
fi

echo "$LOG" | grep -E "error:|fatal error:|undefined reference|Undefined symbols|ld: " \
  | sed -E 's/^[^ ]+ //' \
  | sort -u \
  | head -120

echo
echo "== 错误文件分布（前 25） =="
echo "$LOG" | grep -oE "[A-Za-z0-9_/.-]+\.(cpp|mm|h|m):[0-9]+:[0-9]+: error:" \
  | sed -E 's/:[0-9]+:[0-9]+: error:$//' | sort | uniq -c | sort -rn | head -25
