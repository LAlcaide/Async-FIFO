`timescale 1ns/1ps
`default_nettype none
module sync2_tb;
    parameter WIDTH = 4;
    reg clk, reset;
    reg [WIDTH-1:0] async_in;
    wire [WIDTH-1:0] sync_out;

    sync2 #(.WIDTH(WIDTH)) DUT (
        .clk(clk), .reset(reset),
        .async_in(async_in), .sync_out(sync_out)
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

    always #10 clk = ~clk;

    initial begin
        clk      = 0;
        reset    = 1;
        async_in = 0;
        repeat(3) @(posedge clk);
        reset = 0;
        @(posedge clk); #1;
        check(sync_out == 0, "reset clears sync_out");

        // Change async_in, confirm it takes exactly 2 cycles to appear
        async_in = 4'b0001;
        @(posedge clk); #1;
        check(sync_out == 4'b0000, "sync_out unchanged");

        @(posedge clk); #1;
        check(sync_out == 4'b0001, "sync_out updated");

        // Feed a short sequence, confirm each value arrives 2 cycles later, in order
        async_in = 4'b0011; @(posedge clk); #1;
        async_in = 4'b0010; @(posedge clk); #1;
        check(sync_out == 4'b0011, "1st queued value arrives on time");

        async_in = 4'b0110; @(posedge clk); #1;
        check(sync_out == 4'b0010, "2nd queued value arrives on time");

        @(posedge clk); #1;
        check(sync_out == 4'b0110, "3rd queued value arrives on time");

        $stop;
    end
endmodule
