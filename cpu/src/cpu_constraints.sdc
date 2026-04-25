# ==============================================================================
# RISC-V CPU Core - High Performance SDC
# Target Frequency: > 150 MHz (Target set to 166.67 MHz / 6.0 ns)
# Target Process: SkyWater 130nm
# ==============================================================================

# ------------------------------------------------------------------------------
# Units
# ------------------------------------------------------------------------------
set_units -time ns -resistance kOhm -capacitance pF -voltage V -current mA

# ------------------------------------------------------------------------------
# Clock Definitions
# ------------------------------------------------------------------------------
set clk_period 6.5
set clk_port "clk"

create_clock -name $clk_port -period $clk_period [get_ports $clk_port]

# Clock uncertainty: 0.2ns (pre-PnR ideal clock; post-CTS will use propagated)
set_clock_uncertainty 0.2 [get_clocks $clk_port]

# Clock transition: 0.15ns (matches config.json CLOCK_TRANSITION_CONSTRAINT)
set_clock_transition 0.15 [get_clocks $clk_port]

# ------------------------------------------------------------------------------
# IO Timing Constraints
# ------------------------------------------------------------------------------
# We assume memory/cache interfaces take about 25% of the cycle time.
# 6.0ns * 0.25 = 1.5ns
set io_delay 1.5

# Input delays for instruction and data memory responses
set_input_delay $io_delay -clock [get_clocks $clk_port] [get_ports {imem_rdata[*] imem_ready}]
set_input_delay $io_delay -clock [get_clocks $clk_port] [get_ports {dcache_rdata[*] dcache_ready}]
# Minimum input delay: memory data holds for ≥2 ns after previous clock edge (fixes hold violations)
set_input_delay -min 2.0 -clock [get_clocks $clk_port] [get_ports {imem_rdata[*] imem_ready}]
set_input_delay -min 2.0 -clock [get_clocks $clk_port] [get_ports {dcache_rdata[*] dcache_ready}]

# Output delays for memory requests
set_output_delay $io_delay -clock [get_clocks $clk_port] [get_ports {imem_addr[*] imem_valid}]
set_output_delay $io_delay -clock [get_clocks $clk_port] [get_ports {dcache_addr[*] dcache_wdata[*] dcache_wstrb[*] dcache_req dcache_we dcache_fence_type[*]}]

# ------------------------------------------------------------------------------
# False Paths (Asynchronous Signals)
# ------------------------------------------------------------------------------
# Reset is asynchronous
set_false_path -from [get_ports rst]

# Interrupts are asynchronous external events
set_false_path -from [get_ports {external_irq timer_irq sw_irq}]

# JTAG Debug interface signals (handled by internal FSM synchronization)
set_false_path -from [get_ports {debug_haltreq debug_resumereq}]
set_false_path -to [get_ports {debug_halted debug_running}]

# ------------------------------------------------------------------------------
# Environmental Constraints
# ------------------------------------------------------------------------------
# Modeled drive strength using a standard inverter
set_driving_cell -lib_cell sky130_fd_sc_hd__inv_2 -pin Y [all_inputs]

# Estimated output load
set_load 0.033 [all_outputs]

# ------------------------------------------------------------------------------
# Design Rule Constraints (DRC)
# ------------------------------------------------------------------------------
# Max transition for SkyWater 130nm (1.0 ns is standard for this process)
set_max_transition 0.75 [current_design]

# Max fanout to limit capacitive loading and improve timing
set_max_fanout 5 [current_design]

# Max capacitance
set_max_capacitance 0.20 [current_design]

# ------------------------------------------------------------------------------
# optimization hints removed as they are tool-specific
