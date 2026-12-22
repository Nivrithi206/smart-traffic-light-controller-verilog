# Smart Traffic Light Controller (Verilog)

A synthesizable FSM traffic light controller with latched pedestrian crossing requests and emergency vehicle preemption (`2'b01` NS, `2'b10` EW) with safe yellow clearance.

## Files
- `traffic_controller.v` — Main FSM design
- `tb_traffic_controller.v` — Testbench with safety assertions
- `Screenshot 2026-12-22 112345.png` — ModelSim waveform capture

## Quick Run
Simulate `tb_traffic_controller` as the top module in ModelSim, Xilinx ISE, Vivado, or Icarus Verilog (`run -all` or `500 ns`).
