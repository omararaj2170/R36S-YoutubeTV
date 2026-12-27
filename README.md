# R36S-YoutubeTV

## Support
If this project helped you get YouTube TV running on your R36S, you can support my work on Ko-fi:
- [![Ko-fi](https://shields.io)](https://ko-fi.com/omararaj2170)


A lightweight native C + WebKitGTK wrapper that runs the 10-foot **YouTube TV** (`https://youtube.com`) interface on the **R36S** (RK3326 / ArkOS) with full gamepad navigation, 480p H.264/AAC video playback, and interactive SD1/SD2 swap setup.

---

## Features
- **True 10-Foot Leanback UI:** Uses a Smart TV User-Agent (`SmartHub / SmartTV`) and injects ES2022+ JavaScript polyfills so `https://youtube.com` runs smoothly on ArkOS's WebKitGTK 2.28 without redirecting to desktop/mobile YouTube.
- **Smooth 480p H.264 Video Playback:** Filters out VP9, AV1, WebM, and Opus streams at the `MediaSource` layer so GStreamer (`gstreamer1.0-libav`) decodes standard **480p H.264 (`avc1`) + AAC (`mp4a`)** streams cleanly on the 640×480 display.
- **Full R36S Hardware Controls (`gptokeyb`):**
  - **D-Pad:** Navigate menus and video rows
  - **A / Start:** OK / Select
  - **B / Select:** Return / Back
  - **X:** Play / Pause
  - **L1 / R1:** Seek backward / forward
  - **Reset Button:** Return to EmulationStation
- **RK3326 Performance & Memory Optimizations:**
  - Interactive installer option to create a **1 GB, 2 GB, or 4 GB swapfile** on either **SD1** or **SD2**.
  - Locks the CPU governor to `performance` while watching videos and restores `ondemand` on exit.
  - Disables CSS transitions/animations and caches web assets in `~/.cache/yt-tv` for faster repeat launches.
  - Configures Xorg `modesetting` + `ShadowFB` to prevent Mali X11 EGL crashes.

---

## Controls

| R36S Button | Action in YouTube TV |
| :--- | :--- |
| **D-Pad** | Move highlight (Up / Down / Left / Right) |
| **A** or **Start** | OK / Select |
| **B** or **Select** | Return / Back |
| **X** | Play / Pause |
| **L1** / **R1** | Rewind / Fast-Forward |
| **Reset Button** | Return to EmulationStation |

---

## Installation (via SSH on ArkOS)

1. Connect your R36S to Wi-Fi (or USB tethering) and SSH into it (`user: ark`, `password: ark`).
2. Clone this repository and run the installer:
   ```bash
   git clone https://github.com
   cd R36S-YoutubeTV
   bash install.sh
   ```
3. During installation, choose whether to create a swapfile on **SD1** or **SD2** (recommended on 1 GB RAM devices to prevent browser crashes).
4. Once EmulationStation restarts, launch **Options → Tools → YouTubeTV**.
   > **Note:** When you run `YouTubeTV.sh`, it will briefly return to the EmulationStation menu—**wait 5–10 seconds** for it to stop EmulationStation and boot into YouTube TV.
   > **Returning to EmulationStation:** Click the physical **Reset** button on your R36S to return to the main menu.

---

## Files
- `install.sh` — Automated dependency, Xorg, interactive SD1/SD2 swapfile & binary installer
- `yt_tv.c` — GTK3 + WebKitGTK fullscreen Smart TV wrapper
- `youtubetv.gptk` — `gptokeyb` controller mapping for R36S
- `YouTubeTV.sh` — ArkOS Tools launcher with CPU `performance` governor & clean exit trap

---

## Troubleshooting
- **App briefly returns to the menu right after launching:** Do not press anything—wait **5–10 seconds** while `YouTubeTV.sh` stops EmulationStation and initializes Xorg/WebKitGTK.
- **Returning to EmulationStation:** Click the **Reset** button on the R36S.
- **Wi-Fi disconnects shortly after connecting:** Check that your USB-C OTG adapter has a snug physical connection and connect to a **2.4 GHz** network (most R36S USB dongles do not support 5 GHz).
- **Video looks low resolution on first play:** Press **Down → Settings Gear → Quality** inside the YouTube player and verify it is set to **480p** (or **360p** for 60fps videos).
- **Manual emergency cleanup over SSH:**
  ```bash
  sudo killall -9 yt-tv WebKitWebProcess WebKitNetworkProcess matchbox-window-manager gptokeyb Xorg xinit 2>/dev/null; sudo rm -f /tmp/.X0-lock /tmp/.X11-unix/X0; sudo systemctl start emulationstation
  ```

---

## License
Released under the [MIT License](LICENSE).
