# Drone platform

Shared, project-independent foundation for our drone stack: documentation,
device provisioning, and developer tooling. 

## Structure

```
drone-platform/
  docs/
    jetson-setup.md       # flashing and provisioning a new Jetson, step by step
    dev-setup.md          # provisioning a developer PC (Ubuntu 22.04)
    ros2-workspace.md     # ROS 2 workspace layout and package conventions
    tools.md              # on-device tools: tmux, mosh, web_video_server
  setup/
    setup_system_jetson.sh  # installs ROS 2 Humble, Micro XRCE-DDS Agent, tmux, mosh, web_video_server on a Jetson
    setup_system_dev.sh     # dev PC (Ubuntu 22.04): ROS 2 desktop, Gazebo, PX4 SITL, XRCE agent
  snippets/               # VS Code snippets for ROS 2 development
```

## Quick start

- Setting up a brand-new Jetson (flashing, network, system packages):
  [docs/jetson-setup.md](docs/jetson-setup.md)
- Setting up a developer PC (ROS 2 desktop, Gazebo, PX4 SITL):
  [docs/dev-setup.md](docs/dev-setup.md)
- Workspace and package conventions for ROS 2 projects:
  [docs/ros2-workspace.md](docs/ros2-workspace.md)
- On-device tools (tmux, mosh, web_video_server): [docs/tools.md](docs/tools.md)
- Editor snippets for creating ROS 2 nodes: [snippets/README.md](snippets/README.md)
