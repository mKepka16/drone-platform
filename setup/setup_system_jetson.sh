#!/usr/bin/env bash
# Sets up the system-level dependencies on the production companion computer:
# NVIDIA Jetson with JetPack 6.x (Ubuntu 22.04, aarch64).
#   - ROS 2 Humble (ros-base) + rqt for on-device debugging
#   - eProsima Micro-XRCE-DDS-Agent installed as `MicroXRCEAgent`
#   - tmux, to keep sessions running after SSH disconnects
#   - mosh, for a connection that survives Wi-Fi drops and roaming
#   - web_video_server, to view ROS 2 image topics in a browser
#
# No PX4 SITL and no Gazebo here - the real flight controller talks to the
# agent over UART. Versions are pinned to match px4_msgs (release/1.15) and
# the tested setup. The script is idempotent: each step is skipped if already
# satisfied.
set -euo pipefail

XRCE_AGENT_DIR="${XRCE_AGENT_DIR:-$HOME/Micro-XRCE-DDS-Agent}"
XRCE_AGENT_REPO="https://github.com/eProsima/Micro-XRCE-DDS-Agent.git"
XRCE_AGENT_TAG="v2.4.3"

log()  { echo -e "\e[1;32m[setup]\e[0m $*"; }
warn() { echo -e "\e[1;33m[setup]\e[0m $*" >&2; }
die()  { echo -e "\e[1;31m[setup]\e[0m $*" >&2; exit 1; }

# ---------------------------------------------------------------- preflight
source /etc/os-release
[[ "${VERSION_ID:-}" == "22.04" ]] || die "Ubuntu 22.04 required (JetPack 6.x), found: ${PRETTY_NAME:-unknown}"

if [[ -f /etc/nv_tegra_release ]]; then
    log "Jetson detected: $(head -n1 /etc/nv_tegra_release)"
else
    warn "This does not look like a Jetson (/etc/nv_tegra_release missing) - continuing anyway."
fi

# ------------------------------------------------------------- ROS 2 Humble
if [[ -d /opt/ros/humble ]]; then
    log "ROS 2 Humble already installed in /opt/ros/humble"
else
    log "Installing ROS 2 Humble (ros-base)..."
    sudo apt-get update
    sudo apt-get install -y software-properties-common curl locales
    sudo locale-gen en_US en_US.UTF-8
    sudo update-locale LC_ALL=en_US.UTF-8 LANG=en_US.UTF-8
    sudo add-apt-repository -y universe

    # ROS 2 apt source (replaces the old manually-managed ros.key)
    ROS_APT_SOURCE_VERSION="$(curl -fsSL https://api.github.com/repos/ros-infrastructure/ros-apt-source/releases/latest | grep -F '"tag_name"' | awk -F'"' '{print $4}')"
    curl -fsSL -o /tmp/ros2-apt-source.deb \
        "https://github.com/ros-infrastructure/ros-apt-source/releases/download/${ROS_APT_SOURCE_VERSION}/ros2-apt-source_${ROS_APT_SOURCE_VERSION}.${VERSION_CODENAME}_all.deb"
    sudo dpkg -i /tmp/ros2-apt-source.deb
    rm -f /tmp/ros2-apt-source.deb

    sudo apt-get update
    sudo apt-get install -y ros-humble-ros-base ros-dev-tools
fi

# ----------------------------------------------------- workspace build tools
log "Installing workspace build tools..."
sudo apt-get install -y \
    build-essential \
    cmake \
    git \
    python3-colcon-common-extensions \
    python3-rosdep \
    python3-vcstool

# rqt for on-device debugging when a monitor is attached to the Jetson
log "Installing rqt..."
sudo apt-get install -y ros-humble-rqt ros-humble-rqt-common-plugins

# tmux: keeps long-running sessions (agent, nodes) alive across SSH disconnects
log "Installing tmux..."
sudo apt-get install -y tmux

# mosh: the Jetson is often reached over flaky Wi-Fi (e.g. tethered near a
# drone during field tests), where plain SSH stalls on packet loss and dies
# on a roamed/changed IP - mosh keeps the session responsive and reconnects
# automatically instead of leaving a frozen terminal
log "Installing mosh..."
sudo apt-get install -y mosh

# web_video_server: streams ROS 2 image topics over HTTP, so the camera can be
# watched from a laptop on the tailnet without a monitor on the Jetson
log "Installing web_video_server..."
sudo apt-get install -y ros-humble-web-video-server

if [[ ! -f /etc/ros/rosdep/sources.list.d/20-default.list ]]; then
    log "Initializing rosdep..."
    sudo rosdep init
fi
rosdep update

# ------------------------------------------------------- Micro XRCE-DDS Agent
if command -v MicroXRCEAgent >/dev/null; then
    log "MicroXRCEAgent already installed ($(command -v MicroXRCEAgent))"
else
    if [[ ! -d "$XRCE_AGENT_DIR/.git" ]]; then
        log "Cloning Micro-XRCE-DDS-Agent $XRCE_AGENT_TAG into $XRCE_AGENT_DIR..."
        git clone --branch "$XRCE_AGENT_TAG" "$XRCE_AGENT_REPO" "$XRCE_AGENT_DIR"
    fi
    log "Building Micro-XRCE-DDS-Agent..."
    cmake -S "$XRCE_AGENT_DIR" -B "$XRCE_AGENT_DIR/build" -DCMAKE_BUILD_TYPE=Release
    cmake --build "$XRCE_AGENT_DIR/build" -j"$(nproc)"
    log "Installing MicroXRCEAgent (sudo required)..."
    sudo cmake --install "$XRCE_AGENT_DIR/build"
    sudo ldconfig /usr/local/lib/
fi

# ------------------------------------------------------------------ summary
log "Done."
log "  ROS 2 Humble:   /opt/ros/humble"
log "  MicroXRCEAgent: $(command -v MicroXRCEAgent)"
log ""
log "Bring the flight stack up, e.g.:"
log "  ros2 launch <project>_bringup real.launch.py"
log ""
log "Stream camera topics to a browser:"
log "  ros2 run web_video_server web_video_server"
log "  then open http://<jetson-tailscale-hostname>:8080/"
log ""
log "See docs/tools.md for tmux, mosh, and web_video_server usage."
