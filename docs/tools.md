# On-device tools

Quick reference for the small utilities installed by
[setup_system_jetson.sh](../setup/setup_system_jetson.sh) that aren't part of
ROS 2 itself.

## tmux

Keeps sessions (the flight bringup launch, `web_video_server`, ...) running on
the Jetson after you disconnect the SSH session, and lets you reattach to see
their output later.

Install on its own:

```bash
sudo apt install tmux
```

### How it works

`tmux` runs a server in the background and hosts one or more named
**sessions**, each an independent terminal that keeps running whether or not
anyone is attached. SSH dropping just detaches you — it doesn't touch the
session.

Typical flow on the Jetson:

```bash
tmux new -s bringup        # start (or would create) a session named "bringup"
ros2 launch <project>_bringup real.launch.py
# Ctrl-b, then d          -> detach, the launch keeps running
```

Later, from the same or a different SSH connection:

```bash
tmux ls                    # list sessions
tmux attach -t bringup     # reattach to "bringup"
```

Other commands worth knowing:

| Command                       | Effect                               |
| ----------------------------- | ------------------------------------ |
| `tmux new -s <name>`          | create a named session               |
| `tmux attach -t <name>`       | reattach to it                       |
| `tmux ls`                     | list running sessions                |
| `tmux kill-session -t <name>` | stop it                              |
| `Ctrl-b` then `d`             | detach (inside tmux)                 |
| `Ctrl-b` then `c`             | new window in the same session       |
| `Ctrl-b` then `%` / `"`       | split pane vertically / horizontally |

A practical pattern for the Jetson is one session per long-running process —
e.g. `tmux new -s bringup` for `ros2 launch <project>_bringup real.launch.py`,
`tmux new -s cam` for `web_video_server` — so each can be attached to and
inspected independently.

## mosh

A drop-in replacement for `ssh` that survives Wi-Fi drops, roaming, and
high-latency links — the kind of connection the Jetson is often on when it's
tethered near a drone during field tests, where plain SSH stalls on packet
loss and dies outright if the IP changes. mosh keeps the local terminal
responsive (it echoes keystrokes locally and reconciles with the remote once
the connection catches up) and reconnects automatically instead of leaving a
frozen or dead session.

`setup_system_jetson.sh` installs the server side on the Jetson. mosh also
needs to be installed on the **client** — the machine you connect _from_ —
since the mosh client replaces the `ssh` command you'd normally run there.

Install on its own:

```bash
# Ubuntu client
sudo apt install mosh

# macOS client
brew install mosh
```

### How it works

Unlike SSH's single long-lived TCP connection, mosh opens the session over
SSH once to authenticate, then hands off to a lightweight UDP-based protocol
(State Synchronization Protocol) for the actual session. UDP tolerates packet
loss and IP changes far better than TCP, so a dropped Wi-Fi association or a
network switch (e.g. Wi-Fi to Tailscale over LTE) doesn't kill the session —
it just resumes.

Connect the same way you'd SSH:

```bash
mosh epas@<jetson-tailscale-hostname>
```

Notes:

- It needs a range of UDP ports open in addition to SSH's TCP 22 — by default
  UDP 60000–61000. Over Tailscale this is a non-issue (the tailnet handles
  routing/NAT between devices), but keep it in mind if connecting over a
  different network path with a firewall in between.
- It's a replacement for the connection only, not for persistence — sessions
  still end if the Jetson reboots. Pair it with [tmux](#tmux) for
  long-running processes that need to survive both a dropped connection and
  an intentional disconnect.

## web_video_server

Streams ROS 2 image topics over HTTP, so a camera feed can be viewed from a
browser on the tailnet without a monitor on the Jetson.

Install on its own:

```bash
sudo apt install ros-humble-web-video-server
```

### How it works

`web_video_server` is a ROS 2 node that acts as a small HTTP server. It
subscribes to `sensor_msgs/msg/Image` topics on demand, re-encodes each frame,
and serves the result as an HTTP stream — so any browser becomes a viewer,
with no ROS installed on the client side.

Run it on the Jetson (it listens on port 8080 by default; running it inside a
[tmux](#tmux) session is recommended so it survives disconnects):

```bash
source /opt/ros/humble/setup.bash
ros2 run web_video_server web_video_server
```

Then, from a machine on the tailnet:

- `http://<jetson-tailscale-hostname>:8080/` — index page listing every image
  topic currently being published, each one clickable.
- `http://<jetson-tailscale-hostname>:8080/stream?topic=/camera/image_raw` —
  MJPEG stream of a single topic, embeddable in an `<img>` tag.
- `http://<jetson-tailscale-hostname>:8080/snapshot?topic=/camera/image_raw` —
  one still frame as a JPEG.

Useful query parameters on `/stream`: `type` (`mjpeg`, `ros_compressed`,
`vp8`), `quality` (JPEG quality, 1–100), and `width`/`height` to downscale
before sending — worth using over a link where bandwidth is limited.

Two things to keep in mind:

- The node only subscribes while a browser is actually connected, so it costs
  nothing when nobody is watching.
- A topic shows up only if something is publishing it — start the camera node
  first, otherwise the index page will be empty.

To change the port:

```bash
ros2 run web_video_server web_video_server --ros-args -p port:=8181
```
