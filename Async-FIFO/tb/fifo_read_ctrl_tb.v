`timescale 1ns/1ps
`default_nettype none
module fifo_read_ctrl_tb;
    parameter ADDR_WIDTH = 3;

    reg rd_clk, reset, rd_req, empty;
    wire [ADDR_WIDTH:0] rd_bin, rd_gray;
    wire [ADDR_WIDTH-1:0] rd_addr;

    fifo_read_ctrl #(.ADDR_WIDTH(ADDR_WIDTH)) DUT (
        .rd_clk(rd_clk), .reset(reset),
        .rd_req(rd_req), .empty(empty),
        .rd_bin(rd_bin), .rd_gray(rd_gray), .rd_addr(rd_addr)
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

    always #10 rd_clk = ~rd_clk;

    initial begin
        rd_clk = 0;
        reset  = 1;
        rd_req = 0;
        empty  = 0;
        repeat(3) @(posedge rd_clk);
        reset = 0;
        @(posedge rd_clk); #1;
        check(rd_bin == 0 && rd_addr == 0, "reset clears pointer and address");

        //Normal counting: rd_req=1, empty=0
        rd_req = 1;
        @(posedge rd_clk); #1;
        check(rd_bin == 1 && rd_addr == 1, "counts up when rd_req=1, empty=0");

        @(posedge rd_clk); #1;
        check(rd_bin == 2 && rd_addr == 2, "continues counting");

        //empty=1 should block counting entirely
        empty = 1;
        @(posedge rd_clk); #1;
        check(rd_bin == 2 && rd_addr == 2, "counting blocked when empty=1");

        @(posedge rd_clk); #1;
        check(rd_bin == 2 && rd_addr == 2, "still blocked");

        //Releasing empty should resume counting from where it left off
        empty = 0;
        @(posedge rd_clk); #1;
        check(rd_bin == 3 && rd_addr == 3, "resumes counting");

        //Confirm rd_addr correctly drops the lap (MSB) bit at wraparound
        repeat(5) @(posedge rd_clk);
        #1;
        check(rd_bin == 8, "rd_bin reaches 8");
        check(rd_addr == 0, "rd_addr correctly wraps to 0");
        
        $stop;
    end
endmodule

