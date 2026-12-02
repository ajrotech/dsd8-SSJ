// instr_memory.v -- 512 x 16 read-only memory, loaded by $readmemh
// Optional +IMAGE=<path> runtime argument overrides the IMAGE parameter.
// Owner: member A
// Spec: Section 5.4. Port list is FROZEN.

module instr_memory #(
    parameter [1023:0] IMAGE = "program.hex"
) (
    input  wire       clk,
    input  wire [8:0] addr,
    output wire [15:0] data
);

    reg [15:0] mem [0:511];
    reg [1023:0] image_file;

    initial begin
        image_file = IMAGE;
        if (!$value$plusargs("IMAGE=%s", image_file)) image_file = IMAGE;
        $readmemh(image_file, mem);
    end

    // Section 2.4 (R4): read-only, not writable by any instruction.
    // Combinational read keeps this simple; a registered read is also
    // acceptable as long as it is accounted for in your microarchitecture
    // (Section 4.3) and does not change how many cycles you claim.
    assign data = mem[addr];

    // verilator lint_off UNUSEDSIGNAL
    wire unused_clk = clk;
    // verilator lint_on UNUSEDSIGNAL

endmodule
