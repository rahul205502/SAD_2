module control_unit #(
    parameter int COUNT_W = 5
) (
    input logic clk, rst_n, start,
    input logic sample_step, candidate_step,
    output logic busy, done,
    output logic [COUNT_W-1:0] row, col, k,
    output logic sample_first, sample_last,
    output logic candidate_last
);
    typedef enum logic [1:0] {ST_IDLE, ST_STREAM, ST_FINISH} state_t;
    state_t state;
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= ST_IDLE; row <= '0; col <= '0; k <= '0; done <= 1'b0;
        end else begin
            done <= 1'b0;
            case (state)
                ST_IDLE: if (start) begin
                    row <= '0; col <= '0; k <= '0; state <= ST_STREAM;
                end
                ST_STREAM: if (sample_step) begin
                    if (k == 31) begin
                        k <= '0;
                        if (candidate_step) begin
                            if (col == 31) begin
                                col <= '0;
                                if (row == 31) state <= ST_FINISH;
                                else row <= row + 1'b1;
                            end else col <= col + 1'b1;
                        end
                    end else k <= k + 1'b1;
                end
                ST_FINISH: begin done <= 1'b1; state <= ST_IDLE; end
                default: state <= ST_IDLE;
            endcase
        end
    end
    always_comb begin
        busy = (state == ST_STREAM);
        sample_first = (k == 0);
        sample_last = (k == 31);
        candidate_last = (row == 31 && col == 31 && k == 31);
    end
endmodule
