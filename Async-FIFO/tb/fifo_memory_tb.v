`timescale 1ns/1ps
`default_nettype none
module fifo_memory_tb;
    parameter DATA_WIDTH = 8;
    parameter ADDR_WIDTH = 3;

    reg wr_clk, rd_clk, wr_enable;
    reg [ADDR_WIDTH-1:0] wr_addr, rd_addr;
    reg [DATA_WIDTH-1:0] wr_data;
    wire [DATA_WIDTH-1:0] rd_data;

    fifo_memory #(.DATA_WIDTH(DATA_WIDTH), .ADDR_WIDTH(ADDR_WIDTH)) DUT (
        .wr_clk(wr_clk), .wr_enable(wr_enable),
        .wr_addr(wr_addr), .wr_data(wr_data),
        .rd_clk(rd_clk), .rd_addr(rd_addr), .rd_data(rd_data)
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

    // Two independent, unrelated clocks ? different periods, not phase-aligned
    always #10 wr_clk = ~wr_clk;   // 20ns period
    always #7  rd_clk = ~rd_clk;   // 14ns period, deliberately unrelated to wr_clk

    initial begin
        {wr_clk, rd_clk, wr_enable, wr_addr, rd_addr, wr_data} = 0;

        // Write a known pattern into every slot
        @(posedge wr_clk);
        wr_enable = 1;
        wr_addr = 0; wr_data = 8'hA5; @(posedge wr_clk);
        wr_addr = 1; wr_data = 8'h3C; @(posedge wr_clk);
        wr_addr = 2; wr_data = 8'hFF; @(posedge wr_clk);
        wr_addr = 3; wr_data = 8'h00; @(posedge wr_clk);
        wr_addr = 4; wr_data = 8'h7E; @(posedge wr_clk);
        wr_enable = 0;
        @(posedge wr_clk);

        // Read each slot back on the independent read clock
        rd_addr = 0; @(posedge rd_clk); @(posedge rd_clk); #1;
        check(rd_data == 8'hA5, "slot 0 read back correctly");

        rd_addr = 1; @(posedge rd_clk); @(posedge rd_clk); #1;
        check(rd_data == 8'h3C, "slot 1 read back correctly");

        rd_addr = 2; @(posedge rd_clk); @(posedge rd_clk); #1;
        check(rd_data == 8'hFF, "slot 2 read back correctly");

        rd_addr = 3; @(posedge rd_clk); @(posedge rd_clk); #1;
        check(rd_data == 8'h00, "slot 3 read back correctly");

        rd_addr = 4; @(posedge rd_clk); @(posedge rd_clk); #1;
        check(rd_data == 8'h7E, "slot 4 read back correctly");

        // Confirm wr_enable=0 correctly blocks a write
        wr_addr = 0; wr_data = 8'hDE; wr_enable = 0;
        @(posedge wr_clk); @(posedge wr_clk);
        rd_addr = 0; @(posedge rd_clk); @(posedge rd_clk); #1;
        check(rd_data == 8'hA5, "write correctly blocked when wr_enable=0, old data preserved");

        $stop;
    end
endmodule
