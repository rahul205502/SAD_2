# TRN Gradient Engine RTL

## Implemented interpretation
- A candidate is identified by `(row, col)`.
- For each candidate, `k=0..31` selects 32 consecutive DEM samples at `row*DEM_STRIDE + col + k`.
- The selected measured profile is 32 samples at `profile_id*32 + k`.
- Default DEM image is the uploaded 49 x 40 CSV flattened row-major (1960 words), with `DEM_STRIDE=40`.
- The diagram's 32 x 32 Profile G memory is retained as 32 independently writable 32-sample profiles.
- Candidate search iterates row=0..31 and col=0..31. DEM addresses outside the 1960-word memory return zero/invalid.
- Heights are loaded as unsigned 32-bit values in the CSV's `z_scaled_x100` units. No conversion to metres is performed in RTL.

## Important implementation note
This is a first RTL implementation of the diagram's datapath and interface, not yet a sign-off-verified implementation. In particular, the controller is deliberately simple and the pipeline uses a multi-cycle sample schedule. Review the TODOs and run the supplied testbench in your simulator. The confidence thresholds are engineering parameters, not values specified by the diagram.

## Files
- `rtl/trn_top.sv`: integrated top.
- `rtl/address_generator.sv`: row/column/k address arithmetic.
- `rtl/dem_bram.sv`, `rtl/profile_memory.sv`: synchronous-read memories with write ports.
- `rtl/dem_gradient.sv`, `rtl/profile_gradient.sv`: first difference with first-sample gradient forced to zero.
- `rtl/gradient_error.sv`: absolute difference of gradients and absolute profile gradient.
- `rtl/error_accumulator.sv`, `rtl/relief_accumulator.sv`: 38-bit accumulation.
- `rtl/candidate_selector.sv`: best/second score and tie tracking.
- `rtl/confidence_logic.sv`: margin, tie and relief-based confidence.
- `rtl/control_unit.sv`: standalone FSM/counter reference block.

## Integration
Compile all `rtl/*.sv` in a SystemVerilog-capable simulator. Set working directory to this project root so `$readmemh("data/...")` resolves.
The profile memory defaults to zero. Load profile samples using `profile_wr_en`, `profile_wr_addr = profile_id*32 + k`, and `profile_wr_data` before asserting `start`.

## Testbench
`tb/tb_trn_top.sv` loads an example 32-sample profile (copied from the first 32 DEM words for smoke testing), starts the scan, and prints the selected candidate. This is only an integration smoke test; it is not a substitute for loading a real measured altimeter profile or checking expected numerical results.
