# Setting up a developer machine

Guide for provisioning a development PC for drone work and simulation.

## Assumptions

- Ubuntu 22.04 installed natively (ROS 2 Humble targets exactly this release)
- A regular user account with sudo rights
- Working internet connection

## 1. Run the setup script

Clone this repo and run the dev setup script (as your regular user, not with
sudo — the script escalates itself where needed):

```bash
git clone https://github.com/mKepka16/drone-platform.git ~/drone-platform
~/drone-platform/setup/setup_system_dev.sh
```

The script installs:

- **ROS 2 Humble** (`ros-humble-desktop` — includes rqt and rviz2) plus
  colcon, rosdep and vcstool
- **Gazebo Harmonic** with the ROS bridge (`ros-humble-ros-gzharmonic`)
- **PX4-Autopilot v1.15.4** cloned to `~/PX4-Autopilot` (override with
  `PX4_AUTOPILOT_DIR`), with the PX4 toolchain and a `px4_sitl_default` build
- **Micro-XRCE-DDS-Agent v2.4.3** built from source and installed as
  `MicroXRCEAgent`

Expect it to take a while on the first run — it builds PX4 SITL and the XRCE
agent from source. The script is idempotent: if it fails partway (network
hiccup, wrong password), just re-run it and it picks up where it left off.

> **Note:** the script has not been fully tested end-to-end on a fresh
> machine yet. If a step fails, fix it, re-run, and update the note in the
> script header once a clean run succeeds.

## 2. Source ROS in your shell

```bash
echo "source /opt/ros/humble/setup.bash" >> ~/.bashrc
source ~/.bashrc
```

## 3. Create a ROS 2 workspace

```bash
mkdir -p ~/ros_workspaces/ros2_ws_<project>/src
```

Workspaces are scoped **per project**, not shared across all of them — if you
work on more than one club project, each gets its own workspace under
`~/ros_workspaces/`. See [ros2-workspace.md](ros2-workspace.md) for why and
for the layout and build conventions.

## 4. Verify

```bash
gz sim --version          # Gazebo Harmonic
MicroXRCEAgent --help     # XRCE agent on PATH
ros2 doctor               # ROS 2 environment sanity check
```

The machine is now ready for project-specific setup — clone project repos
into `~/ros_workspaces/ros2_ws_<project>/src` and follow their READMEs.
