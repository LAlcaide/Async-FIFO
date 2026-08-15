`timescale 1ns/1ps
`default_nettype none
module async_fifo_tb;
    parameter DATA_WIDTH = 8;
    parameter ADDR_WIDTH = 3;
    parameter DEPTH = 1 << ADDR_WIDTH; 
    parameter NUM_ITEMS  = 500;

    reg wr_clk, rd_clk, reset;
    reg wr_req, rd_req;
    reg [DATA_WIDTH-1:0] wr_data;
    wire [DATA_WIDTH-1:0] rd_data;
    wire full, empty;

    // Circular expected-value buffer, same depth as the real FIFO
   reg [DATA_WIDTH-1:0] expected [0:DEPTH-1];
    integer exp_wr_idx, exp_rd_idx;

    integer wr_i, rd_i;

    async_fifo #(.DATA_WIDTH(DATA_WIDTH), .ADDR_WIDTH(ADDR_WIDTH)) DUT (
        .wr_clk(wr_clk), .reset(reset),
        .wr_req(wr_req), .wr_data(wr_data), .full(full),
        .rd_clk(rd_clk), .rd_req(rd_req), .rd_data(rd_data), .empty(empty)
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

    integer wr_half_period, rd_half_period;

    always
      #(wr_half_period) wr_clk = ~wr_clk;

    always
      #(rd_half_period) rd_clk = ~rd_clk;
      
    initial begin
      wr_clk = 0; rd_clk = 0; reset = 1;
      wr_half_period = 10;   // wr_clk starts SLOWER (20ns period)
      rd_half_period = 7;    // rd_clk starts FASTER (14ns period)
      repeat(3) @(posedge wr_clk);
      reset = 0;
    end

    // New: a separate block that flips the ratio partway through
    initial begin
      #(NUM_ITEMS * 15);   
      $display("[%0t] Swapping clock speeds: wr_clk now FASTER, rd_clk now SLOWER", $time);
      wr_half_period = 7;    // wr_clk becomes the faster clock
      rd_half_period = 10;   // rd_clk becomes the slower clock
    end

    // Writer: pushes NUM_ITEMS random bytes, waiting whenever full
    initial begin
        wr_req = 0; wr_data = 0; exp_wr_idx = 0;
        wait(reset == 0);
        for(wr_i = 0; wr_i < NUM_ITEMS; wr_i = wr_i + 1) begin
            @(posedge wr_clk);
            while(full) @(posedge wr_clk);
            expected[exp_wr_idx] = $random;
            wr_data = expected[exp_wr_idx];
            exp_wr_idx = (exp_wr_idx + 1) % DEPTH;
            wr_req  = 1;
            @(posedge wr_clk);
            wr_req  = 0;
        end
    end

    // Reader: pulls NUM_ITEMS bytes, waiting whenever empty, checks order
    initial begin
        rd_req = 0; exp_rd_idx = 0;
        wait(reset == 0);
        repeat(10) @(posedge rd_clk);
        for(rd_i = 0; rd_i < NUM_ITEMS; rd_i = rd_i + 1) begin
            @(posedge rd_clk);
            while(empty) @(posedge rd_clk);
            rd_req = 1;
            @(posedge rd_clk);
            #1;
            check(rd_data == expected[exp_rd_idx], "read matches write, in order");
            exp_rd_idx = (exp_rd_idx + 1) % DEPTH;
            rd_req = 0;
        end
        $stop;
    end

endmodule
