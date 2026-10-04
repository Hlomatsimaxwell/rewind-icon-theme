#!/bin/bash
set -e

accent=$(gdbus call --session --dest org.freedesktop.portal.Desktop --object-path /org/freedesktop/portal/desktop --method org.freedesktop.portal.Settings.Read "org.freedesktop.appearance" "accent-color" | python3 -c "import sys, re; nums = [float(x) for x in re.findall(r'0\.\d+', sys.stdin.read())]; print('#' + ''.join(f'{int(round(n*255)):02X}' for n in nums))")

surface="#9cf"
shading="#036"

hex1=$accent
hex2=#111

rsync ./*.svg $hex1/

pushd $hex1
sed -i "s/$surface/$hex1/gI" *.svg
sed -i "s/$shading/$hex2/gI" *.svg
popd

exit 0

