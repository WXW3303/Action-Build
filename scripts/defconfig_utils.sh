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

# [v6] FAST 路径只叠 gki_defconfig，不叠产品 oem_defconfig；裸 gki 下 DEBUG_KERNEL/DEBUG_INFO 默认被门控关闭，
# olddefconfig 会把 GENDWARFKSYMS 丢弃、落到 GENKSYMS。这里显式强制 n，切回源码型 genksyms（只解析预处理源码，
# 不依赖 DWARF），绕开 gendwarfksyms 在 runner 上读不到对象 DWARF 的报错。
kcfg_set "CONFIG_DEBUG_KERNEL=n"
kcfg_set "CONFIG_DEBUG_INFO=n"
kcfg_set "CONFIG_GENDWARFKSYMS=n"
