`default_nettype none
module async_fifo #(
    parameter DATA_WIDTH = 8,
    parameter ADDR_WIDTH = 3
)(
    input  wire wr_clk, reset, wr_req,
    input  wire [DATA_WIDTH-1:0] wr_data,
    output wire full,

    input  wire rd_clk, rd_req,
    output wire [DATA_WIDTH-1:0] rd_data,
    output wire empty
);

    wire [ADDR_WIDTH:0] wr_bin, wr_gray;
    wire [ADDR_WIDTH-1:0] wr_addr;
    wire [ADDR_WIDTH:0] rd_bin, rd_gray;
    wire [ADDR_WIDTH-1:0] rd_addr;
    wire [ADDR_WIDTH:0] rd_gray_sync;
    wire [ADDR_WIDTH:0] wr_gray_sync;

    fifo_write_ctrl #(.ADDR_WIDTH(ADDR_WIDTH)) WR_CTRL (
        .wr_clk(wr_clk), .reset(reset),
        .wr_req(wr_req), .full(full),
        .wr_bin(wr_bin), .wr_gray(wr_gray), .wr_addr(wr_addr)
    );

    fifo_read_ctrl #(.ADDR_WIDTH(ADDR_WIDTH)) RD_CTRL (
        .rd_clk(rd_clk), .reset(reset),
        .rd_req(rd_req), .empty(empty),
        .rd_bin(rd_bin), .rd_gray(rd_gray), .rd_addr(rd_addr)
    );

    sync2 #(.WIDTH(ADDR_WIDTH+1)) SYNC_RDPTR_TO_WR (
        .clk(wr_clk), .reset(reset),
        .async_in(rd_gray), .sync_out(rd_gray_sync)
    );

    sync2 #(.WIDTH(ADDR_WIDTH+1)) SYNC_WRPTR_TO_RD (
        .clk(rd_clk), .reset(reset),
        .async_in(wr_gray), .sync_out(wr_gray_sync)
    );

    fifo_memory #(.DATA_WIDTH(DATA_WIDTH), .ADDR_WIDTH(ADDR_WIDTH)) MEM (
        .wr_clk(wr_clk), .wr_enable(wr_req && !full),
        .wr_addr(wr_addr), .wr_data(wr_data),
        .rd_clk(rd_clk), .rd_addr(rd_addr), .rd_data(rd_data)
    );

    assign empty = (rd_gray == wr_gray_sync);
    assign full  = (wr_gray == {~rd_gray_sync[ADDR_WIDTH:ADDR_WIDTH-1], rd_gray_sync[ADDR_WIDTH-2:0]});

endmodule
