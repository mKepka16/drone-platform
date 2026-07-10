#!/usr/bin/env bash
# Sets up a developer machine (Ubuntu 22.04, x86_64) for drone development
# and simulation:
#   - ROS 2 Humble (desktop, includes rqt/rviz) + workspace build tools
#   - Gazebo Harmonic with the ROS bridge (ros-humble-ros-gzharmonic)
#   - PX4-Autopilot (SITL) at $PX4_AUTOPILOT_DIR (default: ~/PX4-Autopilot)
#   - eProsima Micro-XRCE-DDS-Agent installed as `MicroXRCEAgent`
#
# Versions are pinned to match px4_msgs (release/1.15) and the tested setup.
# Run as a regular user, not with sudo - the script escalates itself where
# needed. The script is idempotent: each step is skipped if already satisfied.
#
# NOTE: this script has not been fully tested end-to-end on a fresh machine
# yet (it was assembled from an already-provisioned setup). If a step fails,
# fix it and re-run - and please update this note once a clean run succeeds.
set -euo pipefail

PX4_AUTOPILOT_DIR="${PX4_AUTOPILOT_DIR:-$HOME/PX4-Autopilot}"
PX4_REPO="https://github.com/PX4/PX4-Autopilot.git"
PX4_TAG="v1.15.4"

XRCE_AGENT_DIR="${XRCE_AGENT_DIR:-$HOME/Micro-XRCE-DDS-Agent}"
XRCE_AGENT_REPO="https://github.com/eProsima/Micro-XRCE-DDS-Agent.git"
XRCE_AGENT_TAG="v2.4.3"

log()  { echo -e "\e[1;32m[setup]\e[0m $*"; }
warn() { echo -e "\e[1;33m[setup]\e[0m $*" >&2; }
die()  { echo -e "\e[1;31m[setup]\e[0m $*" >&2; exit 1; }

# ---------------------------------------------------------------- preflight
[[ $EUID -ne 0 ]] || die "Run as a regular user, not root/sudo - the script escalates itself where needed."

source /etc/os-release
[[ "${VERSION_ID:-}" == "22.04" ]] || die "Ubuntu 22.04 required (ROS 2 Humble), found: ${PRETTY_NAME:-unknown}"

sudo apt-get update

# ------------------------------------------------------------- ROS 2 Humble
if [[ -d /opt/ros/humble ]]; then
    log "ROS 2 Humble already installed in /opt/ros/humble"
else
    log "Installing ROS 2 Humble (desktop)..."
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
    sudo apt-get install -y ros-humble-desktop ros-dev-tools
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

if [[ ! -f /etc/ros/rosdep/sources.list.d/20-default.list ]]; then
    log "Initializing rosdep..."
    sudo rosdep init
fi
rosdep update

# ------------------------------------------------------------------ Gazebo
if command -v gz >/dev/null && dpkg -s ros-humble-ros-gzharmonic >/dev/null 2>&1; then
    log "Gazebo Harmonic + ROS bridge already installed ($(gz sim --version 2>/dev/null | head -n1))"
else
    log "Installing Gazebo Harmonic + ROS bridge (ros-humble-ros-gzharmonic)..."
    sudo curl -fsSL https://packages.osrfoundation.org/gazebo.gpg -o /usr/share/keyrings/pkgs-osrf-archive-keyring.gpg
    echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/pkgs-osrf-archive-keyring.gpg] http://packages.osrfoundation.org/gazebo/ubuntu-stable ${VERSION_CODENAME} main" | \
        sudo tee /etc/apt/sources.list.d/gazebo-stable.list > /dev/null
    sudo apt-get update
    sudo apt-get install -y ros-humble-ros-gzharmonic
fi

# ------------------------------------------------------------------- PX4
if [[ -d "$PX4_AUTOPILOT_DIR/.git" ]]; then
    log "PX4-Autopilot already cloned at $PX4_AUTOPILOT_DIR ($(git -C "$PX4_AUTOPILOT_DIR" describe --tags --always))"
else
    log "Cloning PX4-Autopilot $PX4_TAG into $PX4_AUTOPILOT_DIR..."
    git clone --branch "$PX4_TAG" --recursive "$PX4_REPO" "$PX4_AUTOPILOT_DIR"
    log "Installing PX4 toolchain (Tools/setup/ubuntu.sh)..."
    bash "$PX4_AUTOPILOT_DIR/Tools/setup/ubuntu.sh" --no-nuttx
fi

PX4_BIN="$PX4_AUTOPILOT_DIR/build/px4_sitl_default/bin/px4"
if [[ -x "$PX4_BIN" ]]; then
    log "PX4 SITL already built ($PX4_BIN)"
else
    log "Building PX4 SITL (px4_sitl_default)..."
    make -C "$PX4_AUTOPILOT_DIR" px4_sitl_default
fi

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
log "  ROS 2 Humble:   /opt/ros/humble (desktop)"
log "  Gazebo:         $(gz sim --version 2>/dev/null | head -n1 || echo 'gz not on PATH - open a new shell')"
log "  PX4 SITL:       $PX4_BIN ($(git -C "$PX4_AUTOPILOT_DIR" describe --tags --always))"
log "  MicroXRCEAgent: $(command -v MicroXRCEAgent)"
