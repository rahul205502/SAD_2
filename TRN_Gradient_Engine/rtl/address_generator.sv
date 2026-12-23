module address_generator #(
    parameter int ROW_W = 5,
    parameter int COL_W = 5,
    parameter int K_W   = 5,
    parameter int ADDR_W = 11,
    parameter int DEM_STRIDE = 40
) (
    input  logic [ROW_W-1:0] row,
    input  logic [COL_W-1:0] col,
    input  logic [K_W-1:0]   k,
    output logic [ADDR_W-1:0] dem_addr
);
    logic [ADDR_W+ROW_W+COL_W+K_W-1:0] addr_ext;
    always_comb begin
        addr_ext = (row * DEM_STRIDE) + col + k;
        dem_addr = addr_ext[ADDR_W-1:0];
    end
endmodule
