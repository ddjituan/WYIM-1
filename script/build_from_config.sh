#!/usr/bin/env bash

# If invoked via `sh`, re-exec with bash because this script uses bash features.
if [[ -z "${BASH_VERSION:-}" ]]; then
  exec bash "$0" "$@"
fi

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
IM_DEMO_DIR="$REPO_ROOT/im_demo"
CONFIG_FILE="$SCRIPT_DIR/config.json"
OUTPUT_DIR="$SCRIPT_DIR/build"

if [[ ! -f "$CONFIG_FILE" ]]; then
  echo "配置文件不存在: $CONFIG_FILE"
  exit 1
fi

if ! command -v flutter >/dev/null 2>&1; then
  echo "未找到 flutter 命令，请先配置 Flutter 环境"
  exit 1
fi

if ! command -v ruby >/dev/null 2>&1; then
  echo "未找到 ruby 命令，macOS 默认应内置 ruby"
  exit 1
fi

mkdir -p "$OUTPUT_DIR"

parse_pairs() {
  ruby -rjson -e '
    data = JSON.parse(File.read(ARGV[0]))
    unless data.is_a?(Array)
      STDERR.puts "config.json 顶层必须是数组"
      exit 2
    end
    data.each_with_index do |item, idx|
      unless item.is_a?(Hash)
        STDERR.puts "第#{idx + 1}项必须是对象"
        exit 2
      end
      branch = item["branch"]
      output = item["output"]
      if branch.to_s.strip.empty? || output.to_s.strip.empty?
        STDERR.puts "第#{idx + 1}项缺少 branch 或 output"
        exit 2
      end
      puts "#{branch}\t#{output}"
    end
  ' "$CONFIG_FILE"
}

read_build_number() {
  local version_line raw build_num normalized

  version_line="$(grep -E '^version:' "$IM_DEMO_DIR/pubspec.yaml" | head -n 1 || true)"
  if [[ -z "$version_line" ]]; then
    echo "无法从 pubspec.yaml 读取 version 字段"
    exit 1
  fi

  raw="${version_line#version:}"
  raw="$(echo "$raw" | tr -d '[:space:]')"
  build_num="${raw#*+}"

  if [[ "$build_num" == "$raw" || -z "$build_num" ]]; then
    echo "version 字段缺少 build 数，例如 1.0.0+062101"
    exit 1
  fi

  normalized="$(echo "$build_num" | sed 's/^0*//')"
  if [[ -z "$normalized" ]]; then
    normalized="0"
  fi

  echo "$normalized"
}

package_ipa() {
  local output_base="$1"
  local build_number="$2"
  local app_file ipa_name tmp_dir payload_dir

  app_file="$(find "$IM_DEMO_DIR/build/ios/iphoneos" -maxdepth 1 -type d -name '*.app' | head -n 1 || true)"
  if [[ -z "$app_file" ]]; then
    echo "未找到 iOS .app 产物，请检查 iOS 构建输出"
    exit 1
  fi

  ipa_name="${output_base}-${build_number}.ipa"
  tmp_dir="$(mktemp -d)"
  payload_dir="$tmp_dir/Payload"

  mkdir -p "$payload_dir"
  cp -R "$app_file" "$payload_dir/"

  (
    cd "$tmp_dir"
    /usr/bin/zip -rq "$ipa_name" Payload
  )

  mv "$tmp_dir/$ipa_name" "$OUTPUT_DIR/$ipa_name"
  rm -rf "$tmp_dir"

  echo "$OUTPUT_DIR/$ipa_name"
}

copy_apk() {
  local output_base="$1"
  local build_number="$2"
  local apk_source apk_name

  apk_source="$IM_DEMO_DIR/build/app/outputs/flutter-apk/app-release.apk"
  if [[ ! -f "$apk_source" ]]; then
    echo "未找到 APK 产物: $apk_source"
    exit 1
  fi

  apk_name="${output_base}-${build_number}.apk"
  cp "$apk_source" "$OUTPUT_DIR/$apk_name"

  echo "$OUTPUT_DIR/$apk_name"
}

run_build_with_retry() {
  local attempt=1

  while true; do
    echo "开始构建，第 ${attempt} 次尝试"

    flutter clean
    sleep 3

    flutter build ios --release &
    local ios_pid=$!

    flutter build apk --release &
    local apk_pid=$!

    local ios_ret=0
    local apk_ret=0

    wait "$ios_pid" || ios_ret=$?
    wait "$apk_pid" || apk_ret=$?

    if [[ "$ios_ret" -eq 0 && "$apk_ret" -eq 0 ]]; then
      echo "构建成功，第 ${attempt} 次尝试完成"
      break
    fi

    echo "构建失败: ios=$ios_ret apk=$apk_ret，5 秒后重试"
    attempt=$((attempt + 1))
    sleep 5
  done
}

build_one_branch() {
  local branch="$1"
  local output_base="$2"

  echo "========================================"
  echo "开始处理分支: $branch"
  echo "输出前缀: $output_base"

  git -C "$REPO_ROOT" reset --hard HEAD
  git -C "$REPO_ROOT" clean -fd
  git -C "$REPO_ROOT" checkout "$branch"

  run_build_with_retry

  local build_number ipa_path apk_path
  build_number="$(read_build_number)"
  ipa_path="$(package_ipa "$output_base" "$build_number")"
  apk_path="$(copy_apk "$output_base" "$build_number")"

  echo "分支 $branch 完成"
  echo "IPA: $ipa_path"
  echo "APK: $apk_path"
}

main() {
  local pairs_text branch output

  if [[ ! -d "$IM_DEMO_DIR" ]]; then
    echo "目录不存在: $IM_DEMO_DIR"
    exit 1
  fi
  cd "$IM_DEMO_DIR"

  pairs_text="$(parse_pairs)"
  if [[ -z "$pairs_text" ]]; then
    echo "config.json 为空，没有可处理项"
    exit 1
  fi

  while IFS=$'\t' read -r branch output; do
    [[ -z "${branch:-}" ]] && continue
    build_one_branch "$branch" "$output"
  done <<< "$pairs_text"

  echo "========================================"
  echo "全部分支构建完成，输出目录: $OUTPUT_DIR"
}

main "$@"
