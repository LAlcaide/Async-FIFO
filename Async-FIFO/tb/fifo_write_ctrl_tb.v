`timescale 1ns/1ps
`default_nettype none
module fifo_write_ctrl_tb;
    parameter ADDR_WIDTH = 3;

    reg wr_clk, reset, wr_req, full;
    wire [ADDR_WIDTH:0] wr_bin, wr_gray;
    wire [ADDR_WIDTH-1:0] wr_addr;

    integer errors;

    fifo_write_ctrl #(.ADDR_WIDTH(ADDR_WIDTH)) DUT (
        .wr_clk(wr_clk), .reset(reset),
        .wr_req(wr_req), .full(full),
        .wr_bin(wr_bin), .wr_gray(wr_gray), .wr_addr(wr_addr)
    );

    task check;
        input condition;
        input [255:0] test_name;
        begin
            if(condition)
                $display("PASS %0s", test_name);
            else
                $display("FAIL %0s", test_name);
        end
    endtask

    always #10 wr_clk = ~wr_clk;

    initial begin
        wr_clk = 0;
        reset  = 1;
        wr_req = 0;
        full   = 0;
        repeat(3) @(posedge wr_clk);
        reset = 0;
        @(posedge wr_clk); #1;
        check(wr_bin == 0 && wr_addr == 0, "reset clears pointer and address");

        wr_req = 1;
        @(posedge wr_clk); #1;
        check(wr_bin == 1 && wr_addr == 1, "counts up when wr_req=1, full=0");

        @(posedge wr_clk); #1;
        check(wr_bin == 2 && wr_addr == 2, "continues counting");

        // full=1 should block counting entirely
        full = 1;
        @(posedge wr_clk); #1;
        check(wr_bin == 2 && wr_addr == 2, "counting blocked when full=1");

        @(posedge wr_clk); #1;
        check(wr_bin == 2 && wr_addr == 2, "still blocked");

        // Releasing full should resume counting from where it left off
        full = 0;
        @(posedge wr_clk); #1;
        check(wr_bin == 3 && wr_addr == 3, "resumes counting at full=0");

        // Confirm wr_addr correctly drops the lap (MSB) bit at wraparound
        // Count up to 2^ADDR_WIDTH (8) to force wr_bin to wrap the address bits
        repeat(5) @(posedge wr_clk);
        #1;
        check(wr_bin == 8, "wr_bin reaches 8");
        check(wr_addr == 0, "wr_addr correctly wraps to 0");
        $stop;
    end
endmodule
