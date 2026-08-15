`default_nettype none
module fifo_read_ctrl #(
    parameter ADDR_WIDTH = 3
)(
    input  wire rd_clk,reset, rd_req, empty,
    output wire [ADDR_WIDTH:0] rd_bin, rd_gray,
    output wire [ADDR_WIDTH-1:0] rd_addr
);

    gray_counter #(.WIDTH(ADDR_WIDTH+1)) RD_COUNTER (
        .clk(rd_clk),
        .reset(reset),
        .enable(rd_req && !empty),
        .bin_count(rd_bin),
        .gray_count(rd_gray)
    );

    assign rd_addr = rd_bin[ADDR_WIDTH-1:0];

endmodule
