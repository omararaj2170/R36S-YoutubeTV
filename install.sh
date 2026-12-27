#!/bin/bash
set -e

echo "=========================================="
echo "     R36S YouTube TV (ArkOS) Installer    "
echo "=========================================="

# 1. Ensure Ubuntu 19.10 (eoan) repositories resolve via old-releases if needed
if grep -q "https://ubuntu.com" /etc/apt/sources.list 2>/dev/null; then
    echo "[1/6] Updating ArkOS apt sources to https://ubuntu.com..."
    sudo sed -i 's|http://ubuntu.com|http://ubuntu.com|g' /etc/apt/sources.list
    sudo sed -i 's|http://ubuntu.com|http://ubuntu.com|g' /etc/apt/sources.list
fi

# 2. Install build tools, WebKitGTK, Xorg, and GStreamer H.264/AAC codecs
echo "[2/6] Installing dependencies (this may take a few minutes)..."
sudo apt-get update
sudo apt-get install -y --no-install-recommends \
    build-essential pkg-config libc6-dev linux-libc-dev \
    libglib2.0-dev libgtk-3-dev libwebkit2gtk-4.0-dev \
    xorg xinit matchbox-window-manager xserver-xorg-video-fbdev \
    gstreamer1.0-libav gstreamer1.0-plugins-good gstreamer1.0-plugins-bad
sudo apt-get clean

# 3. Interactive Swapfile Setup (SD1 vs SD2)
echo ""
echo "[3/6] Swapfile Setup (Recommended for 1 GB RAM devices)"
echo "Where would you like to create a swapfile?"
echo "  1) SD1 (Internal OS / ROMs card)"
echo "  2) SD2 (External second SD card - recommended)"
echo "  3) Skip (I already have swap or don't want to create one)"
read -rp "Select an option [1-3]: " SWAP_CHOICE

SWAP_TARGET=""
if [ "$SWAP_CHOICE" = "1" ]; then
    # Prefer /roms if it has space, otherwise /swapfile on root
    if mountpoint -q /roms 2>/dev/null; then
        SWAP_TARGET="/roms/swapfile"
    else
        SWAP_TARGET="/swapfile"
    fi
elif [ "$SWAP_CHOICE" = "2" ]; then
    if mountpoint -q /mnt/sd2_external 2>/dev/null; then
        SWAP_TARGET="/mnt/sd2_external/swapfile"
    elif mountpoint -q /roms2 2>/dev/null; then
        SWAP_TARGET="/roms2/swapfile"
    else
        echo "Warning: SD2 was not detected as mounted (/mnt/sd2_external or /roms2). Skipping swap creation."
    fi
fi

if [ -n "$SWAP_TARGET" ]; then
    echo "Select swapfile size:"
    echo "  1) 1 GB (Fastest to create)"
    echo "  2) 2 GB (Balanced)"
    echo "  3) 4 GB (Maximum headroom)"
    read -rp "Select size [1-3] (default 2): " SIZE_CHOICE
    case "$SIZE_CHOICE" in
        1) SWAP_MB=1024 ;;
        3) SWAP_MB=4096 ;;
        *) SWAP_MB=2048 ;;
    esac

    echo "Creating ${SWAP_MB} MB swapfile at $SWAP_TARGET (please wait)..."
    sudo swapoff "$SWAP_TARGET" 2>/dev/null || true
    sudo rm -f "$SWAP_TARGET"
    sudo dd if=/dev/zero of="$SWAP_TARGET" bs=1M count="$SWAP_MB" status=progress
    sudo chmod 600 "$SWAP_TARGET" 2>/dev/null || true
    sudo mkswap "$SWAP_TARGET"
    sudo swapon "$SWAP_TARGET"
    echo "Swapfile active at $SWAP_TARGET!"
fi

# 4. Configure Xorg for RK3326 DRM/ShadowFB without Mali X11 EGL crashes
echo "[4/6] Configuring Xorg display driver..."
sudo sed -i 's/allowed_users=console/allowed_users=anybody/' /etc/X11/Xwrapper.config
sudo mkdir -p /etc/X11/xorg.conf.d
sudo tee /etc/X11/xorg.conf.d/10-rockchip.conf > /dev/null << 'EOF'
Section "Device"
    Identifier "RockchipDRM"
    Driver "modesetting"
    Option "kmsdev" "/dev/dri/card0"
    Option "AccelMethod" "none"
    Option "ShadowFB" "true"
EndSection
EOF

# 5. Write universal exit daemon (supports all R36S board revisions) & compile binaries
echo "[5/6] Compiling yt-tv and universal Start+Select exit daemon..."
cat << 'EOF' > /tmp/yttv_exit.c
#include <fcntl.h>
#include <glob.h>
#include <linux/input.h>
#include <poll.h>
#include <stdlib.h>
#include <unistd.h>

int main(void) {
    sleep(2);
    glob_t g;
    if (glob("/dev/input/event*", 0, NULL, &g) != 0) return 1;
    struct pollfd fds[32];
    int n = 0;
    for (size_t i = 0; i < g.gl_pathc && n < 32; i++) {
        int fd = open(g.gl_pathv[i], O_RDONLY | O_NONBLOCK);
        if (fd >= 0) { fds[n].fd = fd; fds[n].events = POLLIN; n++; }
    }
    globfree(&g);
    int k1 = 0, k28 = 0, k314 = 0, k315 = 0, k704 = 0, k705 = 0;
    struct input_event ev;
    while (poll(fds, n, -1) > 0) {
        for (int i = 0; i < n; i++) {
            if (fds[i].revents & POLLIN) {
                while (read(fds[i].fd, &ev, sizeof(ev)) == sizeof(ev)) {
                    if (ev.type == EV_KEY) {
                        if (ev.code == 1) k1 = (ev.value > 0);
                        if (ev.code == 28) k28 = (ev.value > 0);
                        if (ev.code == 314) k314 = (ev.value > 0);
                        if (ev.code == 315) k315 = (ev.value > 0);
                        if (ev.code == 704) k704 = (ev.value > 0);
                        if (ev.code == 705) k705 = (ev.value > 0);
                        if ((k1 && k28) || (k314 && k315) || (k704 && k705)) {
                            int r = system("killall -9 yt-tv WebKitWebProcess WebKitNetworkProcess matchbox-window-manager gptokeyb Xorg xinit 2>/dev/null");
                            (void)r;
                            return 0;
                        }
                    }
                }
            }
        }
    }
    return 0;
}
EOF
cp /tmp/yttv_exit.c src/yttv_exit.c

gcc src/yt_tv.c -o /tmp/yt-tv -I/usr/include/aarch64-linux-gnu -I/usr/include $(pkg-config --cflags --libs gtk+-3.0 webkit2gtk-4.0)
sudo mv /tmp/yt-tv /usr/local/bin/yt-tv

gcc src/yttv_exit.c -O2 -o /tmp/yttv-exit -I/usr/include/aarch64-linux-gnu -I/usr/include
sudo mv /tmp/yttv-exit /usr/local/bin/yttv-exit

# 6. Install controller mapping, launcher script, and persistent storage directories
echo "[6/6] Installing ArkOS Tools launcher and controller config..."
mkdir -p /home/ark/.local/share/yt-tv /home/ark/.cache/yt-tv
sudo chown -R ark:ark /home/ark/.local/share/yt-tv /home/ark/.cache/yt-tv

mkdir -p /roms/tools
cp config/youtubetv.gptk /roms/tools/youtubetv.gptk
cp scripts/YouTubeTV.sh /roms/tools/YouTubeTV.sh

if [ -d /roms2/tools ]; then
    cp config/youtubetv.gptk /roms2/tools/youtubetv.gptk
    cp scripts/YouTubeTV.sh /roms2/tools/YouTubeTV.sh
fi

sudo mkdir -p /opt/system/Tools
sudo cp scripts/YouTubeTV.sh /opt/system/Tools/YouTubeTV.sh
sudo chmod +x /opt/system/Tools/YouTubeTV.sh

echo "=== Installation complete! Restarting EmulationStation... ==="
sudo systemctl restart emulationstation
