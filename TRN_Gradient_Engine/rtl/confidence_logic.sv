module confidence_logic #(
    parameter int SCORE_W = 38,
    parameter int TIE_W = 16,
    parameter int RELIEF_W = 38,
    parameter int MARGIN_STRONG = 100,
    parameter int MARGIN_MEDIUM = 20,
    parameter int RELIEF_MIN = 32
) (
    input logic [SCORE_W-1:0] best_score, second_score,
    input logic [TIE_W-1:0] tie_count,
    input logic [RELIEF_W-1:0] relief,
    input logic have_best,
    output logic [1:0] conf_level,
    output logic ambiguous_flag,
    output logic [SCORE_W-1:0] margin
);
    always_comb begin
        if (second_score >= best_score) margin = second_score - best_score;
        else margin = '0;
        ambiguous_flag = !have_best || (tie_count > 1) ||
                         (relief < RELIEF_MIN) || (margin < MARGIN_MEDIUM);
        if (!have_best || relief < RELIEF_MIN) conf_level = 2'b00;
        else if ((tie_count == 1) && (margin >= MARGIN_STRONG))
            conf_level = 2'b11;
        else if ((tie_count == 1) && (margin >= MARGIN_MEDIUM))
            conf_level = 2'b10;
        else conf_level = 2'b01;
    end
endmodule
