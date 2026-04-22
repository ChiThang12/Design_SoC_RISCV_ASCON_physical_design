# ==============================================================================
# RISC-V CPU Core - Synopsys Design Constraints (SDC)
# Target Process: SkyWater 130nm (sky130_fd_sc_hd)
# ==============================================================================

# ------------------------------------------------------------------------------
# Units and Global Settings
# ------------------------------------------------------------------------------
set_units -time ns -resistance kOhm -capacitance pF -voltage V -current mA

# ------------------------------------------------------------------------------
# Clock Definitions
# ------------------------------------------------------------------------------
set clk_period 10.0
set clk_port "clk"

# Create main clock (100 MHz)
create_clock -name $clk_port -period $clk_period [get_ports $clk_port]

# Clock uncertainty (jitter + margin) - 0.25ns setup/hold
set_clock_uncertainty 0.25 [get_clocks $clk_port]

# Clock transition time (slew) - 0.15ns
set_clock_transition 0.15 [get_clocks $clk_port]

# ------------------------------------------------------------------------------
# Asynchronous/False Paths
# ------------------------------------------------------------------------------
# The reset signal is asynchronous, no need to time it against the clock
set_false_path -from [get_ports rst]

# Interrupts and debug signals are usually asynchronous or multi-cycle
set_false_path -from [get_ports {external_irq timer_irq sw_irq}]
set_false_path -from [get_ports {debug_haltreq debug_resumereq}]
set_false_path -to [get_ports {debug_halted debug_running}]

# ------------------------------------------------------------------------------
# Input Delays (setup time for inputs)
# ------------------------------------------------------------------------------
# Setting input delay to 30% of clock period (3ns) to account for SRAM/Cache access
set in_delay [expr $clk_period * 0.3]

set_input_delay $in_delay -clock [get_clocks $clk_port] [all_inputs]
# Reset input delay on clock port to avoid warnings/errors
set_input_delay 0.0 -clock [get_clocks $clk_port] [get_ports $clk_port]

# ------------------------------------------------------------------------------
# Output Delays (required time for outputs)
# ------------------------------------------------------------------------------
# Setting output delay to 30% of clock period (3ns) to ensure signals arrive early to SRAM/Cache
set out_delay [expr $clk_period * 0.3]

set_output_delay $out_delay -clock [get_clocks $clk_port] [all_outputs]

# ------------------------------------------------------------------------------
# Environmental Constraints (Operating Conditions)
# ------------------------------------------------------------------------------
# Driving cell for inputs (models the cell driving the input ports)
# Using a standard inverter from sky130_fd_sc_hd
set_driving_cell -lib_cell sky130_fd_sc_hd__inv_2 -pin Y [all_inputs]

# Output load (capacitance in pF). 0.033 pF is a reasonable default for internal SoC wiring
set_load 0.033 [all_outputs]

# ------------------------------------------------------------------------------
# Design Rule Constraints (DRC)
# ------------------------------------------------------------------------------
# Max transition time (slew rate) to prevent slow edges
set_max_transition 1.5 [current_design]

# Max fanout to prevent massive nets
set_max_fanout 20 [current_design]

# Max capacitance
set_max_capacitance 0.2 [current_design]
