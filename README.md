# Volleyball Trainer

A small Godot 4 prototype for learning volleyball serve-receive positioning.

## Open and run

1. Install the standard Godot 4 Windows build (GDScript; the .NET edition is not needed).
2. Launch Godot and choose **Import**.
3. Select this folder's `project.godot`, then press **F6** or **F5** to run.

## Current prototype

- 3D court, net, position labels and opposing stand-ins.
- Drag the six teal players around your half of the court.
- **Check rotation rules** checks front/back and lateral order at the hypothetical serve contact.
- **Reset starting positions** restores a legal starting rotation.

The rules checker is a teaching prototype, not a complete referee implementation. It uses each player's ground position and a small tolerance. Rule validation and drill design are the next iteration.
