#!/bin/bash

: "${CONFIG_FILE:?CONFIG_FILE 未设置}"
: "${MAKEFILE:?MAKEFILE 未设置}"

declare -a KCFG_HIDDEN=()

kcfg_set() {
  local val="$1"
  local key="${val%%=*}"
  if grep -qF "${key}=" "$CONFIG_FILE" || grep -qF "# ${key} is not set" "$CONFIG_FILE"; then
    VAL="$val" awk -v key="$key" '
      $0 == "# " key " is not set" || index($0, key "=") == 1 { print ENVIRON["VAL"]; next }
      { print }
    ' "$CONFIG_FILE" > "${CONFIG_FILE}.tmp" && mv "${CONFIG_FILE}.tmp" "$CONFIG_FILE" || rm -f "${CONFIG_FILE}.tmp"
  else
    printf '%s\n' "$val" >> "$CONFIG_FILE"
  fi
}

kcfg_set_hidden() {
  local val="$1"
  local key="${val%%=*}"
  kcfg_set "$val"
  KCFG_HIDDEN+=("$key")
}

kcfg_inject_fake() {
  [ "${#KCFG_HIDDEN[@]}" -eq 0 ] && return 0
  echo "CONFIG_FAKE_DISABLE=${KCFG_HIDDEN[*]}" >> "$GITHUB_ENV"
}
# [v5] gendwarfksyms 需要完整 DWARF：开 DEBUG_KERNEL/DEBUG_INFO，关精简/拆分/压缩
kcfg_set "CONFIG_DEBUG_KERNEL=y"
kcfg_set "CONFIG_DEBUG_INFO=y"
kcfg_set "CONFIG_DEBUG_INFO_DWARF5=y"
kcfg_set "CONFIG_DEBUG_INFO_REDUCED=n"
kcfg_set "CONFIG_DEBUG_INFO_SPLIT=n"
# 显式选择“不压缩调试信息”，并关闭 zlib/zstd 两种压缩，避免 runner libdw 解压失败
kcfg_set "CONFIG_DEBUG_INFO_COMPRESSED_NONE=y"
kcfg_set "CONFIG_DEBUG_INFO_COMPRESSED_ZLIB=n"
kcfg_set "CONFIG_DEBUG_INFO_COMPRESSED_ZSTD=n"
