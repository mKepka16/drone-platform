# Drone platform

Shared, project-independent foundation for our drone stack: documentation,
device provisioning, and developer tooling. 

## Structure

```
drone-platform/
  docs/
    jetson-setup.md       # flashing and provisioning a new Jetson, step by step
    ros2-workspace.md     # ROS 2 workspace layout and package conventions
  setup/
    setup_system_jetson.sh  # installs ROS 2 Humble + Micro XRCE-DDS Agent on a Jetson
  snippets/               # VS Code snippets for ROS 2 development
```

## Quick start

- Setting up a brand-new Jetson (flashing, network, system packages):
  [docs/jetson-setup.md](docs/jetson-setup.md)
- Workspace and package conventions for ROS 2 projects:
  [docs/ros2-workspace.md](docs/ros2-workspace.md)
- Editor snippets for creating ROS 2 nodes: [snippets/README.md](snippets/README.md)
