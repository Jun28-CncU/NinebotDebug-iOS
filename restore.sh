#!/bin/sh
# 从备份恢复：初始化 git 仓库 → 建/推仓库 → 等 CI → 下载 ipa
#
#   ./restore.sh <github_token> [repo_name] [owner]
#
# 前提：仓库要建成 public，否则免费账号跑不了 macOS 构建。
set -eu
cd "$(dirname "$0")"

if [ -z "${1:-}" ] && [ -z "${GITHUB_TOKEN:-}${GH_TOKEN:-}${NINEBOTDEBUG:-}" ]; then
  echo "用法: ./restore.sh <github_token> [repo_name] [owner]" >&2
  exit 2
fi

if [ ! -d .git ]; then
  echo "→ 初始化 git 仓库"
  git init -q
  git add -A
  git -c user.email=restore@local -c user.name=Restore commit -qm "restore from backup"
fi

echo "→ 交给 publish.sh：建库 / 推送 / 等 CI / 下载 ipa"
exec ./publish.sh "$@"
