#!/usr/bin/env bash
# flash.sh — 编译并下载 ROSArduinoBridge 到 Arduino Nano
#   ./flash.sh            # 自动找串口
#   ./flash.sh /dev/ttyUSB0
set -u

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SKETCH="$HERE/ROSArduinoBridge"
PORT="${1:-}"

command -v arduino-cli >/dev/null 2>&1 || {
  echo "缺少 arduino-cli。安装："
  echo "  curl -fsSL https://raw.githubusercontent.com/arduino/arduino-cli/master/install.sh | BINDIR=/usr/local/bin sh"
  exit 1
}

if [ -z "$PORT" ]; then
  PORT=$(arduino-cli board list 2>/dev/null | awk '/tty(USB|ACM)/ {print $1; exit}')
fi
if [ -z "$PORT" ]; then
  echo "找不到串口。检查 USB 线，或重新 usbipd attach。可用端口："
  ls -l /dev/ttyUSB* /dev/ttyACM* 2>&1
  exit 1
fi
echo "==> 端口: $PORT"

echo "==> 编译"
arduino-cli compile --fqbn arduino:avr:nano "$SKETCH" || {
  echo "编译失败，先解决上面的报错"; exit 1; }

# Nano 有两种 bootloader：新板 115200，老克隆板 57600，型号选错就会上传超时
for CPU in atmega328 atmega328old; do
  echo "==> 下载 (cpu=$CPU)"
  if arduino-cli upload -p "$PORT" --fqbn "arduino:avr:nano:cpu=$CPU" "$SKETCH"; then
    echo ""
    echo "==> 成功，bootloader 类型：$CPU"
    echo "    接着验证：/mnt/c/Users/Lenovo/WorkBuddy/2026-11-16-11-49-11/serial_diag.py $PORT 57600 --hexsend 620d"
    exit 0
  fi
  echo "==> $CPU 失败，换另一种 bootloader 再试"
done

echo ""
echo "两种都失败。按顺序检查："
echo "  1. L298N 的电机电源是否已断开（下载时电机转动会导致欠压复位）"
echo "  2. 手动按住 Nano 的 RESET 键，看到 '上传中' 时松开"
echo "  3. usbipd 是否还 attach 着（拔插后需要重新 attach）"
echo "  4. 换根 USB 线（很多线只能供电不能传数据）"
exit 1
