<p align="center">
  <img src="symulator/assets/icon/icon.svg" width="128" alt="Drone Simulator icon">
</p>

<h1 align="center">Drone Simulator</h1>

<p align="center">Write Python flight code for a DJI Tello and watch it fly in 3D, no hardware needed.</p>

<p align="center">
  <img src="https://img.shields.io/badge/Godot-4.6-478CBF?logo=godot-engine&logoColor=white" alt="Godot 4.6">
  <img src="https://img.shields.io/badge/Platform-Windows%20%7C%20Linux-lightgrey" alt="Windows and Linux">
  <img src="https://img.shields.io/badge/License-GPL%202.0-blue" alt="GPL 2.0">
</p>

![A drone flying through the rings, with its camera view in the corner](screenshots/single.webp)

![Six drones flying and flipping in formation](screenshots/swarm.webp)

Drone Simulator runs `easytello`-style scripts in a 3D arena with obstacles, collision detection and a measured flight trail. It is an educational tool for learning drone programming before flying a real Tello.

## Features

- **Python scripts**: variables, lists, arithmetic, `for` / `while` loops, `if` / `elif` / `else` and the flight commands listed below. No Python installation is needed.
- **Live validation**: errors are reported as you type and the offending line is highlighted.
- **Collision detection**: fly through the rings cleanly; touching a rim or a pole stops a script. Under keyboard control it is only reported.
- **Step mode**: execute one command at a time.
- **Keyboard control**: fly the drone by hand.
- **Drone camera**: a live first-person preview, like the Tello video stream.
- **Telemetry**: battery, height, speed, yaw and flight time.
- **Swarm mode**: fly up to 6 drones at once on a separate 16×16 grid.
- **Tello limits**: a warning when a real Tello would reject a command, for example a move shorter than 20 cm or one before `takeoff()`.
- **Flight trail**: every segment is drawn with its direction and length in centimeters.
- **Split view**: edit the code next to the 3D scene and drag the divider to resize or collapse either side.
- **Configurable arena**: 8×8 or 16×16 numbered fields, optional obstacles, helipads, dimensions and decorations.

## Download

Get the latest build from the [Releases](https://github.com/szymon-tulodziecki/Drone-Simulator/releases) page:

- **Windows**: download `DroneSimulator.exe` and run it. It is a single file with nothing to install.
- **Linux**: extract `DroneSimulator-linux.tar.gz` and run `./DroneSimulator.x86_64`.

A graphics card with Vulkan support is recommended. The builds are not code-signed, so Windows SmartScreen may show a warning on first launch.

> Releases up to v3 were published without the game data and do not start on their own. Use a newer release.

## Usage

### Writing a flight script

Open the **Code** or **Split** view and enter a script:

```python
from easytello import tello

my_drone = tello.Tello()

my_drone.takeoff()
my_drone.up(40)
for i in range(4):
    my_drone.forward(120)
    my_drone.ccw(90)
my_drone.land()
```

Click a field on the map in the sidebar, or drag the drone there, to set the start position and press **Run**. The numbers along the arena edges match the X and Y start position.

![Split view](screenshots/split.png)

### Supported commands

| Command | Arguments | Description |
|---|---|---|
| `takeoff()` | — | Lift off |
| `land()` | — | Land |
| `up(d)` / `down(d)` | cm | Vertical movement |
| `forward(d)` / `back(d)` | cm | Move along facing direction |
| `left(d)` / `right(d)` | cm | Strafe |
| `cw(deg)` / `ccw(deg)` | degrees | Rotate clockwise / counter-clockwise |
| `go(x, y, z, speed)` | cm, cm/s | Move to a relative point: x forward, y left, z up |
| `curve(x1, y1, z1, x2, y2, z2, speed)` | cm, cm/s | Fly an arc through the first relative point to the second, with the same axes as `go` |
| `set_speed(s)` | cm/s | Set flight speed |
| `flip(d)` | `'l'`, `'r'`, `'f'`, `'b'` | Flip left, right, forward or back |
| `rc_control(a, b, c, d)` | -100 to 100 | Set right, forward, up and clockwise speed, applied during `wait()` |
| `wait(t)` / `time.sleep(t)` | seconds | Wait |
| `streamon()` / `streamoff()` | — | Show / hide the drone camera |
| `emergency()` | — | Stop the motors and drop to the ground |

The state queries of `easytello`, such as `get_battery()`, are not available in scripts. The simulated battery drains over 13 minutes, the advertised flight time of the Tello.

### Flight trail

The trail shows the path of the drone, with the direction and length of every segment. The sidebar can hide it, hide the lengths or clear it.

![Flight trail around the obstacles](screenshots/trail.png)

### Drone camera

The preview is docked in the bottom right corner. Drag it anywhere over the scene, double-click it to dock it again, and use the buttons in its corner to enlarge or close it. The picture uses the 82.6° field of view of the Tello and leaves out the flight trail and floating labels. The field numbers painted on the floor stay visible.

### Swarm mode

Select **Swarm** in the sidebar, choose 2 to 6 drones and drag them to their fields on the sidebar map. **Large map and formations** opens a bigger map with ready formations. The active drone is the one shown in the telemetry and flown with the keyboard.

![Swarm position editor](screenshots/swarm.png)

```python
swarm.takeoff()
swarm.sync()
for i in range(len(drones)):
    drones[i].up(20 + i * 20)
swarm.sync()
drones[0].flip('l')
swarm.land()
```

- `swarm` sends a command to every drone, `drones[i]` to a single one.
- `name = tello.Tello()` assigns the next drone of the swarm to a variable.
- Drones fly at the same time. `swarm.sync()` makes them wait for each other.
- Drones that touch in the air stop, just like after hitting an obstacle.
- The flight trail and the camera preview are available only for a single drone.

`swarm`, `drones` and `sync()` belong to the simulator and are not part of `easytello`.

### Toolbar

| Control | Action |
|---|---|
| **Scene / Code / Split** | Switch the view |
| **Step mode** | Toggle step-by-step execution |
| **Next step** | Execute the next command immediately, without checking for collisions along the way |
| **Run** | Run the whole script. In step mode, load it and wait for **Next step** |
| **Reset** | Return the drone to its start position |

In the split view, drag the divider to resize the panes. Drag it to an edge to collapse a pane, or double-click it to restore equal halves.

### Keyboard control

Enable **Keyboard control** in the sidebar:

| Keys | Action |
|---|---|
| `W` / `S` | Forward / back |
| `A` / `D` | Left / right |
| `Q` / `E` | Rotate left / right |
| `Space` / `Shift` | Up / down |

### Camera

Drag with the **right mouse button** to orbit and use the **mouse wheel** to zoom.

## Development

1. Install [Godot 4.6](https://godotengine.org/download).
2. Clone the repository and open [`symulator/project.godot`](symulator/project.godot).
3. Press **F5** to run.

Run the tests from the `symulator` directory:

```bash
godot --headless --import
godot --headless --fixed-fps 60 --script res://tests/run_tests.gd
```

### Building

Install the export templates (**Editor → Manage Export Templates**), then run from `symulator`:

```bash
mkdir -p build
godot --headless --export-release "Windows Desktop" build/DroneSimulator.exe
godot --headless --export-release "Linux" build/DroneSimulator.x86_64
```

The presets embed the game data, so each build is a single file.

### Releasing

Pushing a tag such as `v4` runs the [release workflow](.github/workflows/release.yml), which tests the project, builds both platforms and publishes them.

### Project structure

```
symulator/
├── assets/            Icons, fonts, textures and 3D models
├── scenes/            Main scene and obstacles
├── scripts/
│   ├── core/          Arena dimensions, camera, mesh helpers
│   ├── drone/         Drone, swarm and flight trail
│   ├── environment/   Grid, obstacles, industrial yard, decorations
│   ├── interpreter/   Tokenizer, expressions and script execution
│   ├── network/       Optional UDP command listener (not in the main scene)
│   └── ui/            Toolbar, sidebar, code editor and theme
└── tests/             Automated tests
```

## Credits

- Textures from Poly Haven (CC0): [Concrete Floor Worn 001](https://polyhaven.com/a/concrete_floor_worn_001), [Asphalt 04](https://polyhaven.com/a/asphalt_04), [Box Profile Metal Sheet](https://polyhaven.com/a/box_profile_metal_sheet), [Red Brick](https://polyhaven.com/a/red_brick), [Painted Metal Shutter](https://polyhaven.com/a/painted_metal_shutter), [Worn Corrugated Iron](https://polyhaven.com/a/worn_corrugated_iron), [Green Metal Rust](https://polyhaven.com/a/green_metal_rust), [Rust Coarse 01](https://polyhaven.com/a/rust_coarse_01), [Rusty Metal 04](https://polyhaven.com/a/rusty_metal_04)
- Road barrier model: [Concrete Road Barrier](https://polyhaven.com/a/concrete_road_barrier) from Poly Haven (CC0)
- Traffic [cone](https://poly.pizza/m/aDIrUbMbW3) and [barrel](https://poly.pizza/m/VGvQupNGtK) models by Quaternius (CC0)
- Fonts: [Inter](https://github.com/rsms/inter) and [JetBrains Mono](https://github.com/JetBrains/JetBrainsMono) (SIL Open Font License)
- Engine: [Godot](https://godotengine.org/)

## License

Licensed under the **GNU General Public License v2.0**. See [`LICENSE`](LICENSE).
