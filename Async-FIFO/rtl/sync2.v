`default_nettype none
module sync2 #(parameter WIDTH = 4)(
    input  wire clk, reset,
    input  wire [WIDTH-1:0] async_in,
    output reg  [WIDTH-1:0] sync_out
);

  reg [WIDTH-1:0] sync_stage0;

  always @(posedge clk) begin
    if(reset)
        {sync_stage0, sync_out}<= 0;
    else begin
        sync_stage0 <= async_in;
        sync_out <= sync_stage0;
    end
  end

endmodule
