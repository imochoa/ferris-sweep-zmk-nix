#!/usr/bin/env bash
# Builds the BLE pad firmware inside the ZMK devcontainer. Called by this
# directory's justfile, not by hand.
#
#   build-in-devc.sh <debug|release> <stage-dir> <overlay> <bluetooth-name>
#
# <stage-dir>/src is the copy of 4key-macropad's ble-firmware/; the build goes
# to <stage-dir>/<mode>. The west workspace is only used for Zephyr and for
# ZMK's nice!nano board definition, as in 4key-macropad.
set -euxo pipefail

mode="$1"
stage="$2"
overlay="$3"
name="$4"

ws="$(west topdir)"

# Every west project except config/ and zephyr/. config/ is the ZMK config
# module; its Kconfig only makes sense inside a ZMK build.
modules=$(west list -f '{abspath}' | grep -v -x -e "$ws/config" -e "$ws/zephyr" | paste -sd ';' -)

args=(
  -DZEPHYR_MODULES="$modules"
  -DZEPHYR_EXTRA_MODULES="$ws/zmk/app/module"
  -DEXTRA_DTC_OVERLAY_FILE="$overlay"
  "-DCONFIG_BT_DEVICE_NAME=\"$name\""
)
snippet=()
if [[ "$mode" == debug ]]; then
  # Same console flags as 4key-macropad's build-ble.sh debug. Never add
  # CONFIG_LOG_MODE_IMMEDIATE: synchronous USB logging starves the radio.
  snippet=(-S cdc-acm-console)
  args+=(-DCONFIG_SERIAL=y -DCONFIG_CONSOLE=y -DCONFIG_LOG=y
         -DCONFIG_USB_DEVICE_INITIALIZE_AT_BOOT=y -DCONFIG_UART_LINE_CTRL=n)
fi

west build --pristine -s "$stage/src" -d "$stage/$mode" \
  -b nice_nano/nrf52840 "${snippet[@]}" -- "${args[@]}"
