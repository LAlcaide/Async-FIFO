`timescale 1ns/1ps
`default_nettype none
module gray_counter_tb;
    parameter WIDTH = 4;

    reg clk, reset, enable;
    wire [WIDTH-1:0] bin_count, gray_count;

    reg [WIDTH-1:0] prev_gray;
    integer i;

    gray_counter #(.WIDTH(WIDTH)) DUT (
        .clk(clk), .reset(reset), .enable(enable),
        .bin_count(bin_count), .gray_count(gray_count)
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

    // Count how many bits differ between two values
    function integer bit_diff_count;
        input [WIDTH-1:0] a, b;
        integer j;
        begin
            bit_diff_count = 0;
            for(j = 0; j < WIDTH; j = j + 1)
                if(a[j] != b[j])
                    bit_diff_count = bit_diff_count + 1;
        end
    endfunction

    always #10 clk = ~clk;

    initial begin
        clk    = 0;
        reset  = 1;
        enable = 0;
        repeat(3) @(posedge clk);
        reset = 0;
        @(posedge clk);

        // Check the first few known values against the hand-traced table
        enable = 1;
        @(posedge clk); #1;
        check(bin_count == 4'b0001 && gray_count == 4'b0001, "count=1 matches table");

        @(posedge clk); #1;
        check(bin_count == 4'b0010 && gray_count == 4'b0011, "count=2 matches table");

        @(posedge clk); #1;
        check(bin_count == 4'b0011 && gray_count == 4'b0010, "count=3 matches table");

        @(posedge clk); #1;
        check(bin_count == 4'b0100 && gray_count == 4'b0110, "count=4 matches table");

        // Now run through a full wraparound cycle, checking the one-bit-changes rule every step
        prev_gray = gray_count;
        for(i = 0; i < (1 << WIDTH) * 2; i = i + 1) begin
            @(posedge clk); #1;
            check(bit_diff_count(prev_gray, gray_count) == 1,
                  "gray code changes exactly one bit per step");
            prev_gray = gray_count;
        end

        // Confirm reset still works after all this counting
        reset = 1;
        @(posedge clk); #1;
        check(bin_count == 0 && gray_count == 0, "reset returns to zero");

        $stop;
    end
endmodule
