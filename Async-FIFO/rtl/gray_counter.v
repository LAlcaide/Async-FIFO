`default_nettype none
module gray_counter #(parameter WIDTH = 4)(
    input  wire clk, reset,
    input  wire enable,
    output reg  [WIDTH-1:0] bin_count,
    output wire [WIDTH-1:0] gray_count
);

always @(posedge clk) begin
    if(reset)
        bin_count <= 0;
    else if(enable)
        bin_count <= bin_count + 1;
end

assign gray_count = bin_count ^ (bin_count >> 1);

endmodule
