`timescale 1ns/1ps

module tb_debug_cpu;
    reg clk;
    reg rst_n;
    wire [8:0] imem_addr;
    reg [15:0] imem_data;
    wire [7:0] io_port;
    wire [7:0] io_wdata;
    wire io_rd;
    wire io_wr;
    reg io_ready;
    reg io_program;
    reg [7:0] output_value;
    wire halted;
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
    reg debug_halt_request;
    reg debug_step_request;
    reg debug_run_request;
    reg debug_break_enable;
    reg [8:0] debug_break_addr;
    reg [2:0] debug_reg_addr;
    reg [2:0] debug_trace_index;
    wire debug_halted;
    wire [8:0] debug_pc;
    wire [15:0] debug_ir;
    wire [3:0] debug_flags;
    wire [7:0] debug_reg_data;
    wire [31:0] debug_trace_data;
    integer retire_count;
    integer errors;

    always #5 clk = ~clk;

    always @* begin
        case (imem_addr)
            9'h000: imem_data = 16'h1211;
            9'h001: imem_data = 16'h1422;
            9'h002: imem_data = 16'h4650;
            9'h003: imem_data = io_program ? 16'hE702 : 16'hC002;
            9'h004: imem_data = 16'hE840;
            default: imem_data = 16'hF000;
        endcase
    end

    always @(posedge clk) begin
        if (rst_n && retire) begin
            retire_count = retire_count + 1;
            if (io_wr && io_port == 8'h02) output_value <= io_wdata;
        end
    end

    dsd8_cpu_impl dut (
        .clk(clk),
        .rst_n(rst_n),
        .imem_addr(imem_addr),
        .imem_data(imem_data),
        .io_port(io_port),
        .io_wdata(io_wdata),
        .io_rdata(8'hA6),
        .io_rd(io_rd),
        .io_wr(io_wr),
        .io_ready(io_ready),
        .halted(halted),
        .retire(retire),
        .retire_pc(retire_pc),
        .retire_ir(retire_ir),
        .retire_rf_we(retire_rf_we),
        .retire_rf_addr(retire_rf_addr),
        .retire_rf_data(retire_rf_data),
        .retire_mem_we(retire_mem_we),
        .retire_mem_addr(retire_mem_addr),
        .retire_mem_data(retire_mem_data),
        .retire_flags(retire_flags),
        .debug_halt_request(debug_halt_request),
        .debug_step_request(debug_step_request),
        .debug_run_request(debug_run_request),
        .debug_break_enable(debug_break_enable),
        .debug_break_addr(debug_break_addr),
        .debug_reg_addr(debug_reg_addr),
        .debug_trace_index(debug_trace_index),
        .debug_halted(debug_halted),
        .debug_pc(debug_pc),
        .debug_ir(debug_ir),
        .debug_flags(debug_flags),
        .debug_reg_data(debug_reg_data),
        .debug_trace_data(debug_trace_data)
    );

    task wait_cycles;
        input integer count;
        integer n;
        begin
            for (n = 0; n < count; n = n + 1) begin
                @(posedge clk);
                #1;
            end
        end
    endtask

    initial begin
        clk = 1'b0;
        rst_n = 1'b0;
        io_ready = 1'b1;
        io_program = 1'b0;
        output_value = 8'h00;
        debug_halt_request = 1'b1;
        debug_step_request = 1'b0;
        debug_run_request = 1'b0;
        debug_break_enable = 1'b0;
        debug_break_addr = 9'h000;
        debug_reg_addr = 3'h3;
        debug_trace_index = 3'h0;
        retire_count = 0;
        errors = 0;

        wait_cycles(3);
        rst_n = 1'b1;
        wait_cycles(8);
        if (!debug_halted || debug_pc !== 9'h002 || retire_count != 2) begin
            $display("initial halt mismatch: halted=%b pc=%03h retires=%0d",
                     debug_halted, debug_pc, retire_count);
            errors = errors + 1;
        end

        debug_halt_request = 1'b0;
        debug_step_request = 1'b1;
        wait_cycles(8);
        if (!debug_halted || debug_pc !== 9'h003 || retire_count != 3) begin
            $display("first step mismatch: halted=%b pc=%03h retires=%0d",
                     debug_halted, debug_pc, retire_count);
            errors = errors + 1;
        end

        debug_step_request = 1'b0;
        wait_cycles(8);
        if (!debug_halted || debug_pc !== 9'h002 || retire_count != 4 ||
            debug_reg_data !== 8'h33) begin
            $display("second step mismatch: halted=%b pc=%03h retires=%0d R3=%02h",
                     debug_halted, debug_pc, retire_count, debug_reg_data);
            errors = errors + 1;
        end

        debug_break_enable = 1'b1;
        debug_break_addr = 9'h002;
        wait_cycles(4);
        debug_run_request = 1'b1;
        wait_cycles(10);
        if (!debug_halted || debug_pc !== 9'h002 || retire_count != 6) begin
            $display("breakpoint mismatch: halted=%b pc=%03h retires=%0d",
                     debug_halted, debug_pc, retire_count);
            errors = errors + 1;
        end
        if (debug_trace_data !== {3'b000, 9'h003, 16'hC002, 4'h0}) begin
            $display("trace entry mismatch: %08h", debug_trace_data);
            errors = errors + 1;
        end

        debug_run_request = 1'b0;
        debug_step_request = 1'b1;
        wait_cycles(8);
        if (!debug_halted || debug_pc !== 9'h003 || retire_count != 7) begin
            $display("breakpoint step mismatch: halted=%b pc=%03h retires=%0d",
                     debug_halted, debug_pc, retire_count);
            errors = errors + 1;
        end

        // A step must wait for I/O readiness and preserve the decoded direction.
        io_program = 1'b1;
        io_ready = 1'b0;
        debug_step_request = 1'b0;
        wait_cycles(8);
        if (debug_halted || debug_pc !== 9'h003 || retire_count != 7 ||
            io_rd !== 1'b0 || io_wr !== 1'b1 ||
            io_port !== 8'h02 || io_wdata !== 8'h33) begin
            $display("OUT did not wait with the expected request");
            errors = errors + 1;
        end
        io_ready = 1'b1;
        wait_cycles(8);
        if (!debug_halted || debug_pc !== 9'h004 || retire_count != 8 ||
            output_value !== 8'h33) begin
            $display("OUT step did not retire exactly once with the expected value");
            errors = errors + 1;
        end

        debug_reg_addr = 3'h4;
        debug_step_request = 1'b1;
        wait_cycles(8);
        if (!debug_halted || debug_pc !== 9'h005 || retire_count != 9 ||
            debug_reg_data !== 8'hA6) begin
            $display("IN step did not write the expected value to R4");
            errors = errors + 1;
        end

        if (errors == 0) $display("TESTBENCH: PASS");
        else $display("TESTBENCH: FAIL (%0d errors)", errors);
        $finish;
    end
endmodule
