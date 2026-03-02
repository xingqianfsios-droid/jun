#!/bin/bash
#
# push.sh - Git push with optional build trigger
#
# Usage:
#   ./push.sh           普通 push，不触发构建
#   ./push.sh --apk     push + 构建 Android APK
#   ./push.sh --ipa     push + 构建 iOS IPA
#   ./push.sh --all     push + 同时构建 APK 和 IPA

set -e

PLATFORM=""

for arg in "$@"; do
  case "$arg" in
    --apk) PLATFORM="apk" ;;
    --ipa) PLATFORM="ipa" ;;
    --all) PLATFORM="all" ;;
    -h|--help)
      echo "Usage: ./push.sh [--apk | --ipa | --all]"
      echo ""
      echo "Options:"
      echo "  --apk   push 后构建 Android APK"
      echo "  --ipa   push 后构建 iOS IPA"
      echo "  --all   push 后同时构建 APK 和 IPA"
      echo "  -h      显示帮助"
      exit 0
      ;;
    *)
      echo "未知参数: $arg"
      echo "使用 ./push.sh --help 查看帮助"
      exit 1
      ;;
  esac
done

# Step 1: git push
echo "=> git push..."
git push

# Step 2: trigger build if platform specified
if [ -n "$PLATFORM" ]; then
  if ! command -v gh &> /dev/null; then
    echo "错误: 需要安装 GitHub CLI (gh)"
    echo "安装方式: brew install gh"
    exit 1
  fi

  echo "=> 触发构建: $PLATFORM"
  gh workflow run build.yml -f platform="$PLATFORM"
  echo "=> 构建已触发！可在 GitHub Actions 页面查看进度"
  echo "   gh run list --workflow=build.yml"
else
  echo "=> push 完成（未触发构建）"
fi
