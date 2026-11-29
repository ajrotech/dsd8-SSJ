`timescale 1ns/1ps

module tb_io_stall;
    reg clk;
    reg rst_n;
    wire [8:0] imem_addr;
    reg [15:0] imem_data;
    wire [7:0] io_port;
    wire [7:0] io_wdata;
    reg [7:0] io_rdata;
    wire io_rd;
    wire io_wr;
    reg io_ready;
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
    integer retire_count;
    integer errors;

    always #5 clk = ~clk;

    always @* begin
        case (imem_addr)
            9'h000: imem_data = 16'h1255;
            9'h001: imem_data = 16'hE340;
            9'h002: imem_data = 16'hE440;
            9'h003: imem_data = 16'hF000;
            default: imem_data = 16'hF000;
        endcase
    end

    always @(posedge clk) begin
        if (rst_n && retire) retire_count = retire_count + 1;
    end

    dsd8_cpu dut (
        .clk(clk),
        .rst_n(rst_n),
        .imem_addr(imem_addr),
        .imem_data(imem_data),
        .io_port(io_port),
        .io_wdata(io_wdata),
        .io_rdata(io_rdata),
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
        .retire_flags(retire_flags)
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
        io_rdata = 8'hA6;
        io_ready = 1'b1;
        retire_count = 0;
        errors = 0;

        repeat (3) @(posedge clk);
        rst_n = 1'b1;
        wait (io_wr === 1'b1);
        io_ready = 1'b0;
        if (imem_addr !== 9'h001 || io_port !== 8'h40 || io_wdata !== 8'h55) begin
            $display("OUT request fields mismatch: pc=%03h port=%02h data=%02h",
                     imem_addr, io_port, io_wdata);
            errors = errors + 1;
        end
        repeat (4) begin
            @(posedge clk);
            #1;
            if (retire || imem_addr !== 9'h001 || io_wr !== 1'b1 ||
                io_port !== 8'h40 || io_wdata !== 8'h55) begin
                $display("OUT changed or retired before ready");
                errors = errors + 1;
            end
        end
        io_ready = 1'b1;
        #1;
        if (!retire) begin
            $display("OUT did not retire when ready");
            errors = errors + 1;
        end
        @(posedge clk);
        #1;
        if (imem_addr !== 9'h002) begin
            $display("OUT did not advance PC after completion");
            errors = errors + 1;
        end

        wait (io_rd === 1'b1);
        io_ready = 1'b0;
        repeat (4) begin
            @(posedge clk);
            #1;
            if (retire || retire_rf_we || imem_addr !== 9'h002 ||
                io_rd !== 1'b1 || io_port !== 8'h40) begin
                $display("IN changed state or retired before ready");
                errors = errors + 1;
            end
        end
        io_ready = 1'b1;
        #1;
        if (!retire || !retire_rf_we || retire_rf_addr !== 3'h2 ||
            retire_rf_data !== 8'hA6) begin
            $display("IN completion data mismatch");
            errors = errors + 1;
        end
        @(posedge clk);
        #1;
        if (imem_addr !== 9'h003 || retire_count != 3) begin
            $display("IN did not retire exactly once: pc=%03h retires=%0d",
                     imem_addr, retire_count);
            errors = errors + 1;
        end
        wait_cycles(2);
        if (!halted || retire_count != 4) begin
            $display("HLT/retire count mismatch: halted=%b retires=%0d",
                     halted, retire_count);
            errors = errors + 1;
        end

        if (errors == 0) $display("TESTBENCH: PASS");
        else $display("TESTBENCH: FAIL (%0d errors)", errors);
        $finish;
    end
endmodule
