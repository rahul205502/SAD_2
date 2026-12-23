module profile_gradient #(
    parameter int DATA_W = 32,
    parameter int GRAD_W = 33
) (
    input logic clk, rst_n, clear,
    input logic sample_valid, first_sample,
    input logic [DATA_W-1:0] profile_sample,
    output logic grad_valid,
    output logic signed [GRAD_W-1:0] grad_g
);
    logic signed [GRAD_W-1:0] prev_sample;
    logic signed [GRAD_W-1:0] current_sample;
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            prev_sample <= '0; grad_g <= '0; grad_valid <= 1'b0;
        end else if (clear) begin
            prev_sample <= '0; grad_g <= '0; grad_valid <= 1'b0;
        end else begin
            grad_valid <= sample_valid;
            if (sample_valid) begin
                current_sample = $signed({1'b0,profile_sample});
                if (first_sample) grad_g <= '0;
                else grad_g <= current_sample - prev_sample;
                prev_sample <= current_sample;
            end
        end
    end
endmodule
