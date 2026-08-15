`default_nettype none
module fifo_write_ctrl #(
    parameter ADDR_WIDTH = 3
)(
    input wire wr_clk, reset, wr_req, full,
    output wire [ADDR_WIDTH:0] wr_bin, wr_gray,
    output wire [ADDR_WIDTH-1:0] wr_addr
);

    gray_counter #(.WIDTH(ADDR_WIDTH+1)) WR_COUNTER (
        .clk(wr_clk),
        .reset(reset),
        .enable(wr_req && !full),
        .bin_count(wr_bin),
        .gray_count(wr_gray)
    );

    assign wr_addr = wr_bin[ADDR_WIDTH-1:0];

endmodule