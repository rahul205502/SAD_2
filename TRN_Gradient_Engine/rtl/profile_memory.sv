module profile_memory #(
    parameter int PROFILE_COUNT = 32,
    parameter int PROFILE_LEN = 32,
    parameter int DATA_W = 32,
    parameter int DEPTH = PROFILE_COUNT*PROFILE_LEN,
    parameter int ADDR_W = $clog2(DEPTH),
    parameter INIT_FILE = "data/profile_memory.mem"
) (
    input logic clk,
    input logic wr_en,
    input logic [ADDR_W-1:0] wr_addr,
    input logic [DATA_W-1:0] wr_data,
    input logic rd_en,
    input logic [ADDR_W-1:0] rd_addr,
    output logic [DATA_W-1:0] rd_data,
    output logic rd_valid
);
    logic [DATA_W-1:0] mem [0:DEPTH-1];
    initial begin
        if (INIT_FILE != "") $readmemh(INIT_FILE, mem);
    end
    always_ff @(posedge clk) begin
        if (wr_en && (wr_addr < DEPTH)) mem[wr_addr] <= wr_data;
        if (rd_en) begin
            if (rd_addr < DEPTH) begin
                rd_data <= mem[rd_addr];
                rd_valid <= 1'b1;
            end else begin
                rd_data <= '0;
                rd_valid <= 1'b0;
            end
        end else rd_valid <= 1'b0;
    end
endmodule
