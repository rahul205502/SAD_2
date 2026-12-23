`timescale 1ns/1ps
module tb_trn_top;
    logic clk=0, rst_n=0, start=0;
    logic [4:0] profile_id=0;
    logic dem_wr_en=0, profile_wr_en=0;
    logic [10:0] dem_wr_addr=0;
    logic [9:0] profile_wr_addr=0;
    logic [31:0] dem_wr_data=0, profile_wr_data=0;
    logic busy, done;
    logic [4:0] best_dx, best_dy;
    logic [37:0] best_sad, second_sad, relief_total;
    logic [15:0] tie_count;
    logic [1:0] conf_level;
    logic ambiguous_flag;
    integer i;

    always #5 clk=~clk;

    trn_top dut (
        .clk, .rst_n, .start, .profile_id,
        .dem_wr_en, .dem_wr_addr, .dem_wr_data,
        .profile_wr_en, .profile_wr_addr, .profile_wr_data,
        .busy, .done, .best_dx, .best_dy, .best_sad, .second_sad,
        .tie_count, .conf_level, .ambiguous_flag, .relief_total
    );

    initial begin
        repeat (4) @(negedge clk);
        rst_n=1;

        // Example measured profile: load the first 32 DEM values.
        // Replace these values with the actual altimeter-derived profile.
        for (i=0; i<32; i=i+1) begin
            @(negedge clk);
            profile_wr_en=1;
            profile_wr_addr=i;
            profile_wr_data=dut.u_dem.mem[i];
        end
        @(negedge clk);
        profile_wr_en=0;
        start=1;
        @(negedge clk);
        start=0;

        wait(done);
        $display("TRN complete: best=(%0d,%0d), best SAD=%0d, second=%0d",
                 best_dx,best_dy,best_sad,second_sad);
        $display("ties=%0d relief=%0d confidence=%0d ambiguous=%0b",
                 tie_count,relief_total,conf_level,ambiguous_flag);
        repeat (3) @(negedge clk);
        $finish;
    end

    initial begin
        #50000000;
        $fatal(1,"Timeout waiting for TRN completion");
    end
endmodule
