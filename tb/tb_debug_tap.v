`timescale 1ns/1ps

module tb_debug_tap;
    reg tck;
    reg rst_n;
    reg tms;
    reg tdi;
    wire tdo;
    wire halt_request;
    wire step_request;
    wire run_request;
    wire break_enable;
    wire [8:0] break_addr;
    wire [2:0] reg_addr;
    wire [2:0] trace_index;
    reg debug_halted;
    reg [8:0] debug_pc;
    reg [15:0] debug_ir;
    reg [3:0] debug_flags;
    reg [7:0] debug_reg_data;
    reg [31:0] debug_trace_data;
    integer errors;
    reg [31:0] scan_result;

    dsd8_debug_tap dut (
        .tck(tck), .rst_n(rst_n), .tms(tms), .tdi(tdi), .tdo(tdo),
        .debug_halt_request(halt_request),
        .debug_step_request(step_request),
        .debug_run_request(run_request),
        .debug_break_enable(break_enable),
        .debug_break_addr(break_addr),
        .debug_reg_addr(reg_addr),
        .debug_trace_index(trace_index),
        .debug_halted(debug_halted),
        .debug_pc(debug_pc),
        .debug_ir(debug_ir),
        .debug_flags(debug_flags),
        .debug_reg_data(debug_reg_data),
        .debug_trace_data(debug_trace_data)
    );

    task tap_cycle;
        input tms_value;
        input tdi_value;
        begin
            tms = tms_value;
            tdi = tdi_value;
            #5 tck = 1'b1;
            #5 tck = 1'b0;
        end
    endtask

    task select_instruction;
        input [3:0] instruction;
        integer i;
        begin
            tap_cycle(1'b1, 1'b0);
            tap_cycle(1'b1, 1'b0);
            tap_cycle(1'b0, 1'b0);
            tap_cycle(1'b0, 1'b0);
            for (i = 0; i < 4; i = i + 1)
                tap_cycle(i == 3, instruction[i]);
            tap_cycle(1'b1, 1'b0);
            tap_cycle(1'b0, 1'b0);
        end
    endtask

    task scan_data;
        input [31:0] data_in;
        output [31:0] data_out;
        integer i;
        begin
            data_out = 32'h0000_0000;
            tap_cycle(1'b1, 1'b0);
            tap_cycle(1'b0, 1'b0);
            tap_cycle(1'b0, 1'b0);
            for (i = 0; i < 32; i = i + 1) begin
                data_out[i] = tdo;
                tap_cycle(i == 31, data_in[i]);
            end
            tap_cycle(1'b1, 1'b0);
            tap_cycle(1'b0, 1'b0);
        end
    endtask

    reg [1023:0] vcd_file;

    initial begin
        if ($value$plusargs("VCD=%s", vcd_file)) begin
            $dumpfile(vcd_file);
        end else begin
            $dumpfile("build/tb_debug_tap.vcd");
        end
        $dumpvars(0, tb_debug_tap);

        tck = 1'b0;
        rst_n = 1'b0;
        tms = 1'b1;
        tdi = 1'b0;
        debug_halted = 1'b1;
        debug_pc = 9'h12A;
        debug_ir = 16'h4ABC;
        debug_flags = 4'hD;
        debug_reg_data = 8'h5A;
        debug_trace_data = 32'h0123_4567;
        errors = 0;
        scan_result = 0;

        repeat (2) tap_cycle(1'b1, 1'b0);
        rst_n = 1'b1;
        repeat (5) tap_cycle(1'b1, 1'b0);
        tap_cycle(1'b0, 1'b0);

        select_instruction(4'h1);
        scan_data(32'h0000_0000, scan_result);
        if (scan_result !== 32'h4453_4438) begin
            $display("IDCODE mismatch: got %08x", scan_result);
            errors = errors + 1;
        end

        select_instruction(4'h2);
        scan_data(32'h0000_194D, scan_result);
        if (halt_request !== 1'b1 || break_enable !== 1'b1 ||
            break_addr !== 9'h129 || reg_addr !== 3'h1 ||
            trace_index !== 3'h0) begin
            $display("CONTROL update mismatch");
            errors = errors + 1;
        end

        scan_data(32'h0000_194E, scan_result);
        if (halt_request !== 1'b0 || step_request !== 1'b1 ||
            run_request !== 1'b0) begin
            $display("STEP command mismatch");
            errors = errors + 1;
        end

        scan_data(32'h0000_194F, scan_result);
        if (halt_request !== 1'b0 || step_request !== 1'b1 ||
            run_request !== 1'b1) begin
            $display("RUN command mismatch");
            errors = errors + 1;
        end

        select_instruction(4'h3);
        scan_data(32'h0000_0000, scan_result);
        if (scan_result !== {2'b00, 1'b1, 4'hD, 9'h12A, 16'h4ABC}) begin
            $display("STATUS mismatch: got %08x", scan_result);
            errors = errors + 1;
        end

        select_instruction(4'h4);
        scan_data(32'h0000_0000, scan_result);
        if (scan_result !== 32'h0000_005A) begin
            $display("REG_READ mismatch: got %08x", scan_result);
            errors = errors + 1;
        end

        select_instruction(4'h5);
        scan_data(32'h0000_0000, scan_result);
        if (scan_result !== 32'h0123_4567) begin
            $display("TRACE_READ mismatch: got %08x", scan_result);
            errors = errors + 1;
        end

        if (errors == 0) $display("TESTBENCH: PASS");
        else $display("TESTBENCH: FAIL (%0d errors)", errors);
        $finish;
    end
endmodule
