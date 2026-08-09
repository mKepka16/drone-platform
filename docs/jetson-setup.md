# Setting up a new Jetson (Orin Nano Developer Kit)

End-to-end guide for bringing a factory-fresh NVIDIA Jetson Orin Nano
Developer Kit into service: flashing JetPack, getting it on the network, and
installing the system packages.

## What you need

- The Jetson Orin Nano Developer Kit (official NVIDIA kit)
- A host PC running **Ubuntu 22.04 natively** (no Docker, no VM — SDK Manager
  needs direct USB access)
- USB-C cable (host PC ↔ Jetson) for flashing and the serial console
- Monitor + keyboard (needed once, for the Wi-Fi setup)
- Tailscale account

## 1. Flash JetPack 6.x with SDK Manager

1. On the host PC, install [NVIDIA SDK Manager](https://developer.nvidia.com/sdk-manager)
   (native install on Ubuntu 22.04).
2. Launch SDK Manager and select **JetPack 6.x**.
   - JetPack 5 and 7 are **not** natively compatible with ROS 2 Humble
     (Humble targets Ubuntu 22.04, which is what JetPack 6 ships) — do not
     pick them.
3. Follow the SDK Manager instructions to flash the device.
4. When prompted for the system user, set **username and password to `epas`**.

## 2. First boot: Wi-Fi

Connect a monitor and keyboard to the Jetson and configure Wi-Fi. This is the
only step that needs a display — everything after this is remote.

## 3. Serial console

You can now unplug the monitor and keyboard. Connect to the Jetson from the
host PC over the USB-C serial console:

```bash
screen /dev/ttyACM0 115200
```

Log in as `epas`.

## 4. VPN (Tailscale)

Over the serial connection, install and start Tailscale:

```bash
curl -fsSL https://tailscale.com/install.sh | sh
sudo tailscale up
```

Log in to your Tailscale account when prompted (the command prints a login
URL — open it on the host PC).

Then, from another machine on the tailnet, verify you can reach the Jetson:

```bash
ping <jetson-tailscale-hostname>
ssh epas@<jetson-tailscale-hostname>
```

From this point on, do everything over SSH — the serial console and the
monitor are no longer needed.

## 5. System packages (ROS 2 Humble + Micro XRCE-DDS Agent + tools)

Over SSH, clone this repo and run the setup script (as the `epas` user, not
with sudo — the script escalates itself where needed):

```bash
git clone https://github.com/mKepka16/drone-platform.git /home/epas/drone-platform
/home/epas/drone-platform/setup/setup_system_jetson.sh
```

This takes a while (it builds the XRCE agent from source). The script is
idempotent — safe to re-run if it gets interrupted.

Besides ROS 2 and the XRCE agent, it installs `tmux`, `mosh`, and
`ros-humble-web-video-server` — see [tools.md](tools.md) for what they're for
and how to use them.

## 6. ROS 2 workspace

Create the workspace, named after the project this Jetson flies:

```bash
mkdir -p /home/epas/ros_workspaces/ros2_ws_<project>/src
```

Workspaces are scoped per project, not per device — see
[ros2-workspace.md](ros2-workspace.md) for why and for the full conventions.
A device that only flies one project just ends up with one workspace.

The Jetson is now ready for project-specific setup.
