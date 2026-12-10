# Tilt Maze

CPE222 Digital Electronics and Logic Design final project. A maze game in Verilog for the Nexys A7-100T, shown on VGA 640x480 and played by tilting the board (ADXL362 accelerometer) or with the buttons.

## Group

| Name | Student ID | Part |
|---|---|---|
| Wilasinee Sornwilai | 68070503454 | Maze and movement |
| Ployvalanch Yensanit | 68070503477 | Integration, testbenches, GitHub, report, video |
| Chawakorn Rungrueng | 68070503486 | Game logic, timer, 7-segment, LEDs |
| Yanadet Somprasert | 68070503487 | Tilt and SPI |
| Supakrit Kositwiwat | 68070503491 | VGA and visuals |

## Folders

- `design/` Verilog source (top module: `top`)
- `constraints/` Nexys A7 pin file
- `sim/` testbenches
- `build_project.tcl` creates the Vivado project

## Build

In the Vivado Tcl Console:

```
cd <path to this folder>
source build_project.tcl
```

Then run Generate Bitstream.

## Controls

| Input | Use |
|---|---|
| SW0-1 | Level |
| SW2 | Tilt or buttons |
| SW3 | Dark mode |
| SW4 | Boy or girl |
| SW5 | Challenge mode (timer) or free mode |
| SW6 | Mute |
| BTNC | Start, next level, back to menu |
