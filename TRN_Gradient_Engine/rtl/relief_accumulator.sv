module relief_accumulator #(
    parameter int IN_W = 33,
    parameter int ACC_W = 38
) (
    input logic clk, rst_n, clear, enable,
    input logic [IN_W-1:0] abs_grad_g,
    output logic [ACC_W-1:0] relief
);
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) relief <= '0;
        else if (clear) relief <= '0;
        else if (enable) relief <= relief + abs_grad_g;
    end
endmodule
