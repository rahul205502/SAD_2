module trn_top #(
    parameter int DEM_DEPTH = 1960,
    parameter int DEM_STRIDE = 40,
    parameter int PROFILE_COUNT = 32,
    parameter int PROFILE_LEN = 32,
    parameter int DEM_ADDR_W = $clog2(DEM_DEPTH),
    parameter int PROF_DEPTH = PROFILE_COUNT*PROFILE_LEN,
    parameter int PROF_ADDR_W = $clog2(PROF_DEPTH),
    parameter DEM_INIT = "data/dem_memory.mem",
    parameter PROFILE_INIT = "data/profile_memory.mem"
) (
    input logic clk, rst_n, start,
    input logic [4:0] profile_id,
    input logic dem_wr_en,
    input logic [DEM_ADDR_W-1:0] dem_wr_addr,
    input logic [31:0] dem_wr_data,
    input logic profile_wr_en,
    input logic [PROF_ADDR_W-1:0] profile_wr_addr,
    input logic [31:0] profile_wr_data,
    output logic busy, done,
    output logic [4:0] best_dx, best_dy,
    output logic [37:0] best_sad,
    output logic [37:0] second_sad,
    output logic [15:0] tie_count,
    output logic [1:0] conf_level,
    output logic ambiguous_flag,
    output logic [37:0] relief_total
);
    typedef enum logic [2:0] {IDLE, ISSUE, WAIT_MEM, CALC, ACCUM, NEXT_SAMPLE, FINISH} state_t;
    state_t state;
    logic [4:0] row, col, k;
    logic [10:0] dem_addr;
    logic [9:0] profile_addr;
    logic [31:0] dem_data, profile_data;
    logic dem_rd_valid, profile_rd_valid;
    logic dem_rd_en, profile_rd_en;
    logic [32:0] dem_abs_unused, profile_abs_grad;
    logic signed [32:0] grad_d, grad_g;
    logic grad_d_valid, grad_g_valid;
    logic [32:0] error_value;
    logic [37:0] error_sum, relief_sum;
    logic [37:0] margin;
    logic [4:0] cand_dx, cand_dy;
    logic selector_clear, accum_clear, accum_enable, selector_update;
    logic [37:0] best_score_int, second_score_int;
    logic [15:0] tie_count_int;
    logic have_best;
    logic [31:0] dem_data_hold, profile_data_hold;
    logic [37:0] candidate_score_hold;
    logic [37:0] candidate_relief_hold;
    logic first_sample;

    address_generator #(.DEM_STRIDE(DEM_STRIDE),.ADDR_W(11)) u_addr (
        .row(row), .col(col), .k(k), .dem_addr(dem_addr)
    );
    assign profile_addr = (profile_id * PROFILE_LEN) + k;

    dem_bram #(.DEPTH(DEM_DEPTH),.ADDR_W(DEM_ADDR_W),.INIT_FILE(DEM_INIT)) u_dem (
        .clk, .wr_en(dem_wr_en), .wr_addr(dem_wr_addr), .wr_data(dem_wr_data),
        .rd_en(dem_rd_en), .rd_addr(dem_addr[DEM_ADDR_W-1:0]),
        .rd_data(dem_data), .rd_valid(dem_rd_valid)
    );
    profile_memory #(.PROFILE_COUNT(PROFILE_COUNT),.PROFILE_LEN(PROFILE_LEN),
        .ADDR_W(PROF_ADDR_W),.INIT_FILE(PROFILE_INIT)) u_profile (
        .clk, .wr_en(profile_wr_en), .wr_addr(profile_wr_addr), .wr_data(profile_wr_data),
        .rd_en(profile_rd_en), .rd_addr(profile_addr), .rd_data(profile_data),
        .rd_valid(profile_rd_valid)
    );

    dem_gradient u_dem_grad (
        .clk, .rst_n, .clear(accum_clear), .sample_valid(state==CALC),
        .first_sample(k==0), .dem_sample(dem_data), .grad_valid(grad_d_valid), .grad_d(grad_d)
    );
    profile_gradient u_profile_grad (
        .clk, .rst_n, .clear(accum_clear), .sample_valid(state==CALC),
        .first_sample(k==0), .profile_sample(profile_data), .grad_valid(grad_g_valid), .grad_g(grad_g)
    );
    gradient_error u_err (
        .grad_g, .grad_d, .error_value, .abs_grad_g(profile_abs_grad)
    );
    error_accumulator u_err_acc (
        .clk, .rst_n, .clear(accum_clear), .enable(accum_enable),
        .error_value, .sum(error_sum)
    );
    relief_accumulator u_relief_acc (
        .clk, .rst_n, .clear(accum_clear), .enable(accum_enable),
        .abs_grad_g(profile_abs_grad), .relief(relief_sum)
    );
    candidate_selector u_select (
        .clk, .rst_n, .clear(selector_clear), .update(selector_update),
        .candidate_score(error_sum), .candidate_dx(col), .candidate_dy(row),
        .best_score(best_score_int), .second_score(second_score_int),
        .best_dx, .best_dy, .tie_count(tie_count_int), .have_best
    );
    confidence_logic u_conf (
        .best_score(best_score_int), .second_score(second_score_int),
        .tie_count(tie_count_int), .relief(candidate_relief_hold),
        .have_best, .conf_level, .ambiguous_flag, .margin
    );

    assign best_sad = best_score_int;
    assign second_sad = second_score_int;
    assign tie_count = tie_count_int;
    assign relief_total = candidate_relief_hold;

    always_comb begin
        dem_rd_en = (state == ISSUE);
        profile_rd_en = (state == ISSUE);
        accum_clear = (state == IDLE && start) || (state == NEXT_SAMPLE && k == 31);
        accum_enable = (state == ACCUM);
        selector_clear = (state == IDLE && start);
        selector_update = (state == NEXT_SAMPLE && k == 31);
        first_sample = (k == 0);
    end

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= IDLE; row <= 0; col <= 0; k <= 0;
            done <= 0; candidate_score_hold <= 0; candidate_relief_hold <= 0;
            dem_data_hold <= 0; profile_data_hold <= 0;
        end else begin
            done <= 0;
            case (state)
                IDLE: if (start) begin
                    row <= 0; col <= 0; k <= 0;
                    candidate_relief_hold <= 0;
                    state <= ISSUE;
                end
                ISSUE: state <= WAIT_MEM;
                WAIT_MEM: begin
                    if (dem_rd_valid && profile_rd_valid) begin
                        dem_data_hold <= dem_data;
                        profile_data_hold <= profile_data;
                        state <= CALC;
                    end
                end
                CALC: state <= ACCUM;
                ACCUM: state <= NEXT_SAMPLE;
                NEXT_SAMPLE: begin
                    if (k == 31) begin
                        candidate_score_hold <= error_sum;
                        candidate_relief_hold <= relief_sum;
                        k <= 0;
                        if (col == 31) begin
                            col <= 0;
                            if (row == 31) state <= FINISH;
                            else begin row <= row + 1'b1; state <= ISSUE; end
                        end else begin col <= col + 1'b1; state <= ISSUE; end
                    end else begin
                        k <= k + 1'b1;
                        state <= ISSUE;
                    end
                end
                FINISH: begin done <= 1'b1; state <= IDLE; end
                default: state <= IDLE;
            endcase
        end
    end
    assign busy = (state != IDLE && state != FINISH);
endmodule
