#!/bin/bash
sudo systemd-run --collect /bin/bash -c '
exec > /tmp/yttv_boot.log 2>&1
set -x

cleanup() {
    echo ondemand | tee /sys/devices/system/cpu/cpu*/cpufreq/scaling_governor >/dev/null 2>&1
    killall -9 yt-tv WebKitWebProcess WebKitNetworkProcess matchbox-window-manager gptokeyb Xorg xinit yttv-exit 2>/dev/null
    sleep 1
    rm -f /tmp/.X0-lock /tmp/.X11-unix/X0
    systemctl start emulationstation
}
trap cleanup EXIT INT TERM

killall -9 yt-tv WebKitWebProcess WebKitNetworkProcess matchbox-window-manager gptokeyb Xorg xinit yttv-exit 2>/dev/null
rm -f /tmp/.X0-lock /tmp/.X11-unix/X0

echo performance | tee /sys/devices/system/cpu/cpu*/cpufreq/scaling_governor >/dev/null 2>&1

for s in /mnt/sd2_external/swapfile /roms2/swapfile /roms/swapfile /swapfile; do
    [ -f "$s" ] && swapon "$s" 2>/dev/null
done

systemctl stop emulationstation
sleep 1
chmod 666 /dev/uinput

GPTOKEYB="$(which gptokeyb 2>/dev/null || echo /opt/inttools/gptokeyb)"
$GPTOKEYB -k "yt-tv" -c "/roms/tools/youtubetv.gptk" &
/usr/local/bin/yttv-exit &

xinit /bin/bash -c "DISPLAY=:0 matchbox-window-manager -use_titlebar no & DISPLAY=:0 GST_PLUGIN_FEATURE_RANK=mppvideodec:NONE JavaScriptCoreUseJIT=0 WEBKIT_DISABLE_COMPOSITING_MODE=1 WEBKIT_DISABLE_SANDBOX_THIS_IS_DANGEROUS=1 /usr/local/bin/yt-tv" -- :0 vt1
'
