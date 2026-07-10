# VS Code snippets for ROS 2

Language-scoped snippets that stub out a complete ROS 2 node:

| File | Prefix | Expands to |
| --- | --- | --- |
| `python.json` | `nodepy` | rclpy node class with `main()` (init/spin/shutdown) |
| `cpp.json` | `nodecpp` | rclcpp node class with `main()` (init/spin/shutdown) |

Type the prefix in a `.py` / `.cpp` file and accept the completion; tab
through the placeholders to name the class and the node.

## How to install

Copy the files into your VS Code user snippets directory:

```bash
# Linux
cp snippets/python.json snippets/cpp.json ~/.config/Code/User/snippets/
```

If you already have `python.json` or `cpp.json` there, merge the entries
instead of overwriting (each snippet is one top-level key in the JSON).

Alternatively, add them through the UI: `Ctrl+Shift+P` →
**Snippets: Configure Snippets** → pick `python` (or `cpp`) → paste the
snippet entries into the opened file.
