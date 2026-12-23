module candidate_selector #(
    parameter int SCORE_W = 38,
    parameter int COORD_W = 5,
    parameter int TIE_W = 16
) (
    input logic clk, rst_n, clear, update,
    input logic [SCORE_W-1:0] candidate_score,
    input logic [COORD_W-1:0] candidate_dx, candidate_dy,
    output logic [SCORE_W-1:0] best_score, second_score,
    output logic [COORD_W-1:0] best_dx, best_dy,
    output logic [TIE_W-1:0] tie_count,
    output logic have_best
);
    localparam logic [SCORE_W-1:0] MAX_SCORE = {SCORE_W{1'b1}};
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            best_score <= MAX_SCORE; second_score <= MAX_SCORE;
            best_dx <= '0; best_dy <= '0; tie_count <= '0; have_best <= 1'b0;
        end else if (clear) begin
            best_score <= MAX_SCORE; second_score <= MAX_SCORE;
            best_dx <= '0; best_dy <= '0; tie_count <= '0; have_best <= 1'b0;
        end else if (update) begin
            if (!have_best || candidate_score < best_score) begin
                second_score <= best_score;
                best_score <= candidate_score;
                best_dx <= candidate_dx; best_dy <= candidate_dy;
                tie_count <= 1;
                have_best <= 1'b1;
            end else if (candidate_score == best_score) begin
                if (tie_count != {TIE_W{1'b1}}) tie_count <= tie_count + 1'b1;
                if ((candidate_dy < best_dy) ||
                    ((candidate_dy == best_dy) && (candidate_dx < best_dx))) begin
                    best_dx <= candidate_dx; best_dy <= candidate_dy;
                end
            end else if (candidate_score < second_score) begin
                second_score <= candidate_score;
            end
        end
    end
endmodule
