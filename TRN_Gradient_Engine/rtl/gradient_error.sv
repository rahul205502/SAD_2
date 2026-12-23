module gradient_error #(
    parameter int GRAD_W = 33,
    parameter int ERR_W = 33
) (
    input logic signed [GRAD_W-1:0] grad_g,
    input logic signed [GRAD_W-1:0] grad_d,
    output logic [ERR_W-1:0] error_value,
    output logic [GRAD_W-1:0] abs_grad_g
);
    logic signed [GRAD_W:0] diff_ext;
    logic signed [GRAD_W:0] abs_diff;
    logic signed [GRAD_W:0] abs_g;
    always_comb begin
        diff_ext = $signed({grad_g[GRAD_W-1],grad_g}) -
                   $signed({grad_d[GRAD_W-1],grad_d});
        abs_diff = diff_ext[GRAD_W] ? -diff_ext : diff_ext;
        abs_g = grad_g[GRAD_W-1] ? -$signed({grad_g[GRAD_W-1],grad_g}) :
                                   $signed({1'b0,grad_g});
        error_value = abs_diff[ERR_W-1:0];
        abs_grad_g = abs_g[GRAD_W-1:0];
    end
endmodule
