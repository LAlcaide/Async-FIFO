# ==========================================================
# ASYNC FIFO TIMING CONSTRAINTS
# ==========================================================

# ----------------------------------------------------------
# CLOCKS
# ----------------------------------------------------------

# Arduino write clock
# 16 MHz
create_clock -name wr_clk \
    -period 62.500 \
    [get_ports wr_clk]

# FPGA #2 read clock
# 50 MHz
create_clock -name rd_clk \
    -period 20.000 \
    [get_ports rd_clk]


# ----------------------------------------------------------
# ASYNCHRONOUS CLOCK DOMAINS
# ----------------------------------------------------------

set_clock_groups -asynchronous \
    -group [get_clocks wr_clk] \
    -group [get_clocks rd_clk]


# ----------------------------------------------------------
# ARDUINO -> FPGA #1
# ----------------------------------------------------------

# Assumed ATmega328P GPIO output delay:
# minimum = 9.7 ns
# maximum = 15.7 ns

set_input_delay -clock wr_clk \
    -min 9.700 \
    [get_ports {wr_req wr_data[*]}]

set_input_delay -clock wr_clk \
    -max 15.700 \
    [get_ports {wr_req wr_data[*]}]


# ----------------------------------------------------------
# FPGA #2 -> FPGA #1
# rd_req
# ----------------------------------------------------------

# Assumed FPGA #2:
#   tCO(min) = 1 ns
#   tCO(max) = 3 ns
#   PCB delay = 1 ns

set_input_delay -clock rd_clk \
    -min 1.000 \
    [get_ports rd_req]

set_input_delay -clock rd_clk \
    -max 4.000 \
    [get_ports rd_req]


# ----------------------------------------------------------
# FPGA #1 -> FPGA #2
# rd_data
# ----------------------------------------------------------

# Assumed FPGA #2:
#   setup time = 2 ns
#   PCB delay = 1 ns

set_output_delay -clock rd_clk \
    -max 3.000 \
    [get_ports {rd_data[*]}]

# Assumed hold requirement = 1 ns.
set_output_delay -clock rd_clk \
    -min -1.000 \
    [get_ports {rd_data[*]}]


# ----------------------------------------------------------
# FIFO STATUS
# ----------------------------------------------------------

# full -> Arduino
#
# Assume Arduino samples full on wr_clk and has
# approximately 2 ns input setup requirement plus
# 1 ns interconnect delay.

set_output_delay -clock wr_clk \
    -max 3.000 \
    [get_ports full]

set_output_delay -clock wr_clk \
    -min -1.000 \
    [get_ports full]


# empty -> FPGA #2
#
# Assume FPGA #2 has 2 ns input setup + 1 ns PCB delay.

set_output_delay -clock rd_clk \
    -max 3.000 \
    [get_ports empty]

set_output_delay -clock rd_clk \
    -min -1.000 \
    [get_ports empty]


# ----------------------------------------------------------
# ASYNCHRONOUS RESET
# ----------------------------------------------------------

set_false_path -from [get_ports reset]