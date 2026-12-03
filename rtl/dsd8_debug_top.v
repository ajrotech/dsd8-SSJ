// dsd8_debug_top.v -- board system with the optional TAP debug interface

module dsd8_debug_top #(
    parameter [1023:0] IMAGE = "program.hex"
) (
    input  wire       clk,
    input  wire       rst_n,
    input  wire       tck,
    input  wire       tms,
    input  wire       tdi,
    output wire       tdo,
    input  wire [7:0] switches,
    input  wire [4:0] buttons,
    output wire [7:0] leds,
    output wire [6:0] seg,
    output wire [3:0] an,
    output wire       halted
);

    wire [8:0] imem_addr;
    wire [15:0] imem_data;
    wire [7:0] io_port;
    wire [7:0] io_wdata;
    wire [7:0] io_rdata;
    wire io_rd;
    wire io_wr;
    wire io_ready;
    wire [7:0] seg_value;
    wire [7:0] seg_enable;
    wire [7:0] periph_port;
    wire [7:0] periph_wdata;
    wire [7:0] periph_rdata = 8'h00;
    wire periph_rd;
    wire periph_wr;
    wire periph_ready = 1'b1;
    wire retire;
    wire [8:0] retire_pc;
    wire [15:0] retire_ir;
    wire retire_rf_we;
    wire [2:0] retire_rf_addr;
    wire [7:0] retire_rf_data;
    wire retire_mem_we;
    wire [7:0] retire_mem_addr;
    wire [7:0] retire_mem_data;
    wire [3:0] retire_flags;
    wire debug_halt_request;
    wire debug_step_request;
    wire debug_run_request;
    wire debug_break_enable;
    wire [8:0] debug_break_addr;
    wire [2:0] debug_reg_addr;
    wire [2:0] debug_trace_index;
    wire debug_halted;
    wire [8:0] debug_pc;
    wire [15:0] debug_ir;
    wire [3:0] debug_flags;
    wire [7:0] debug_reg_data;
    wire [31:0] debug_trace_data;
    reg [6:0] segments;

    instr_memory #(.IMAGE(IMAGE)) instruction_store (
        .clk  (clk),
        .addr (imem_addr),
        .data (imem_data)
    );

    dsd8_cpu_impl cpu (
        .clk                (clk),
        .rst_n              (rst_n),
        .imem_addr          (imem_addr),
        .imem_data          (imem_data),
        .io_port            (io_port),
        .io_wdata           (io_wdata),
        .io_rdata           (io_rdata),
        .io_rd              (io_rd),
        .io_wr              (io_wr),
        .io_ready           (io_ready),
        .halted             (halted),
        .retire             (retire),
        .retire_pc          (retire_pc),
        .retire_ir          (retire_ir),
        .retire_rf_we       (retire_rf_we),
        .retire_rf_addr     (retire_rf_addr),
        .retire_rf_data     (retire_rf_data),
        .retire_mem_we      (retire_mem_we),
        .retire_mem_addr    (retire_mem_addr),
        .retire_mem_data    (retire_mem_data),
        .retire_flags       (retire_flags),
        .debug_halt_request (debug_halt_request),
        .debug_step_request (debug_step_request),
        .debug_run_request  (debug_run_request),
        .debug_break_enable (debug_break_enable),
        .debug_break_addr   (debug_break_addr),
        .debug_reg_addr     (debug_reg_addr),
        .debug_trace_index  (debug_trace_index),
        .debug_halted       (debug_halted),
        .debug_pc           (debug_pc),
        .debug_ir           (debug_ir),
        .debug_flags        (debug_flags),
        .debug_reg_data     (debug_reg_data),
        .debug_trace_data   (debug_trace_data)
    );

    dsd8_debug_tap tap (
        .tck                 (tck),
        .rst_n               (rst_n),
        .tms                 (tms),
        .tdi                 (tdi),
        .tdo                 (tdo),
        .debug_halt_request  (debug_halt_request),
        .debug_step_request  (debug_step_request),
        .debug_run_request   (debug_run_request),
        .debug_break_enable  (debug_break_enable),
        .debug_break_addr    (debug_break_addr),
        .debug_reg_addr      (debug_reg_addr),
        .debug_trace_index   (debug_trace_index),
        .debug_halted        (debug_halted),
        .debug_pc            (debug_pc),
        .debug_ir            (debug_ir),
        .debug_flags         (debug_flags),
        .debug_reg_data      (debug_reg_data),
        .debug_trace_data    (debug_trace_data)
    );

    io_bus devices (
        .clk          (clk),
        .rst_n        (rst_n),
        .io_port      (io_port),
        .io_wdata     (io_wdata),
        .io_rdata     (io_rdata),
        .io_rd        (io_rd),
        .io_wr        (io_wr),
        .io_ready     (io_ready),
        .switches     (switches),
        .buttons      (buttons),
        .leds         (leds),
        .seg_value    (seg_value),
        .seg_enable   (seg_enable),
        .periph_port  (periph_port),
        .periph_wdata (periph_wdata),
        .periph_rdata (periph_rdata),
        .periph_rd    (periph_rd),
        .periph_wr    (periph_wr),
        .periph_ready (periph_ready)
    );

    always @* begin
        case (seg_value[3:0])
            4'h0: segments = 7'b1000000;
            4'h1: segments = 7'b1111001;
            4'h2: segments = 7'b0100100;
            4'h3: segments = 7'b0110000;
            4'h4: segments = 7'b0011001;
            4'h5: segments = 7'b0010010;
            4'h6: segments = 7'b0000010;
            4'h7: segments = 7'b1111000;
            4'h8: segments = 7'b0000000;
            4'h9: segments = 7'b0010000;
            4'hA: segments = 7'b0001000;
            4'hB: segments = 7'b0000011;
            4'hC: segments = 7'b1000110;
            4'hD: segments = 7'b0100001;
            4'hE: segments = 7'b0000110;
            default: segments = 7'b0001110;
        endcase
    end

    assign seg = segments;
    assign an = ~seg_enable[3:0];

    /* verilator lint_off UNUSEDSIGNAL */
    wire unused_retire_trace = retire ^ ^retire_pc ^ ^retire_ir ^
                               retire_rf_we ^ ^retire_rf_addr ^
                               ^retire_rf_data ^ retire_mem_we ^
                               ^retire_mem_addr ^ ^retire_mem_data ^
                               ^retire_flags;
    wire unused_peripheral_outputs = ^periph_port ^ ^periph_wdata ^
                                    periph_rd ^ periph_wr;
    wire unused_segment_bits = ^seg_value[7:4] ^ ^seg_enable[7:4];
    /* verilator lint_on UNUSEDSIGNAL */

endmodule
