`default_nettype none
module fifo_memory #(
    parameter DATA_WIDTH = 8,
    parameter ADDR_WIDTH = 3 
)(
    input  wire wr_clk, rd_clk, wr_enable,
    input  wire [ADDR_WIDTH-1:0] wr_addr, rd_addr,
    input  wire [DATA_WIDTH-1:0] wr_data,
    output reg  [DATA_WIDTH-1:0] rd_data
);

  localparam DEPTH = 1 << ADDR_WIDTH;

  reg [DATA_WIDTH-1:0] mem [0:DEPTH-1];

  always @(posedge wr_clk) begin
    if (wr_enable)
        mem[wr_addr] <= wr_data;
  end

  always @(posedge rd_clk) begin
    rd_data <= mem[rd_addr];
  end

endmodule
