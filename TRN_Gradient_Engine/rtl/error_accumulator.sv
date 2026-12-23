module error_accumulator #(
    parameter int IN_W = 33,
    parameter int ACC_W = 38
) (
    input logic clk, rst_n, clear, enable,
    input logic [IN_W-1:0] error_value,
    output logic [ACC_W-1:0] sum
);
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) sum <= '0;
        else if (clear) sum <= '0;
        else if (enable) sum <= sum + error_value;
    end
endmodule
