module dsd8_cpu_impl (
    input  wire        clk,
    input  wire        rst_n,
    output wire [8:0]  imem_addr,
    input  wire [15:0] imem_data,
    output wire [7:0]  io_port,
    output wire [7:0]  io_wdata,
    input  wire [7:0]  io_rdata,
    output wire        io_rd,
    output wire        io_wr,
    input  wire        io_ready,
    output wire        halted,
    output wire        retire,
    output wire [8:0]  retire_pc,
    output wire [15:0] retire_ir,
    output wire        retire_rf_we,
    output wire [2:0]  retire_rf_addr,
    output wire [7:0]  retire_rf_data,
    output wire        retire_mem_we,
    output wire [7:0]  retire_mem_addr,
    output wire [7:0]  retire_mem_data,
    output wire [3:0]  retire_flags,
    input  wire        debug_halt_request,
    input  wire        debug_step_request,
    input  wire        debug_run_request,
    input  wire        debug_break_enable,
    input  wire [8:0]  debug_break_addr,
    input  wire [2:0]  debug_reg_addr,
    input  wire [2:0]  debug_trace_index,
    output wire        debug_halted,
    output wire [8:0]  debug_pc,
    output wire [15:0] debug_ir,
    output wire [3:0]  debug_flags,
    output wire [7:0]  debug_reg_data,
    output wire [31:0] debug_trace_data
);

    wire [3:0] opcode;
    wire [2:0] rd;
    wire [2:0] rs1;
    wire [2:0] rs2;
    wire [7:0] imm8;
    wire [8:0] addr9;
    wire [2:0] cond;
    wire [7:0] port;
    wire       io_dir;

    wire [2:0] ra2 = (opcode == 4'h3 || opcode == 4'hE) ? rd : rs2;
    wire [7:0] rf_rd1;
    wire [7:0] rf_rd2;
    wire [7:0] alu_result;
    wire [3:0] alu_flags;
    wire [3:0] flags;
    wire [7:0] mem_rdata;
    wire [7:0] rf_wdata;

    wire       cu_pc_en;
    wire       pc_en;
    wire       pc_load;
    wire       cu_rf_we;
    wire       cu_mem_we;
    wire       mem_we;
    wire       cu_io_rd;
    wire       cu_io_wr;
    wire       flags_we;
    wire [1:0] wb_sel;
    wire       cu_halted;
    wire       cu_retire;
    wire       rf_we;
    wire [3:0] cu_opcode;
    wire       effective_io_ready;
    wire       breakpoint_hit;
    wire       run_allowed;
    wire       execution_enable;

    reg debug_halt_meta;
    reg debug_halt_sync;
    reg debug_step_meta;
    reg debug_step_sync;
    reg debug_step_sync_d;
    reg debug_run_meta;
    reg debug_run_sync;
    reg debug_run_sync_d;
    reg debug_break_enable_meta;
    reg debug_break_enable_sync;
    reg [8:0] debug_break_addr_meta;
    reg [8:0] debug_break_addr_sync;
    reg debug_stopped;
    reg step_active;
    reg breakpoint_skip;

    reg [7:0] debug_registers [0:7];
    reg [28:0] trace_buffer [0:7];
    reg [2:0] trace_write_ptr;
    wire [2:0] trace_read_addr = trace_write_ptr - 3'd1 - debug_trace_index;
    integer debug_index;

    assign run_allowed = !debug_halt_sync && !debug_stopped && !breakpoint_hit;
    assign execution_enable = rst_n && run_allowed;
    assign rf_we = cu_rf_we && execution_enable &&
                   !(opcode == 4'hE && io_dir);
    assign breakpoint_hit = debug_break_enable_sync &&
                            (imem_addr == debug_break_addr_sync) &&
                            !breakpoint_skip && !cu_halted;
    assign cu_opcode = run_allowed ? opcode : 4'h0;
    assign effective_io_ready = io_ready && execution_enable;
    assign pc_en = cu_pc_en && execution_enable;
    assign mem_we = cu_mem_we && execution_enable;
    assign debug_halted = debug_stopped || cu_halted;
    assign debug_pc = imem_addr;
    assign debug_ir = imem_data;
    assign debug_flags = flags;
    assign debug_reg_data = debug_registers[debug_reg_addr];
    assign debug_trace_data = {3'b000, trace_buffer[trace_read_addr]};

    assign rf_wdata = (wb_sel == 2'b00) ? alu_result :
                      (wb_sel == 2'b01) ? mem_rdata :
                      (wb_sel == 2'b10) ? imm8 : io_rdata;

    instr_decoder decoder (
        .instr   (imem_data),
        .opcode  (opcode),
        .rd      (rd),
        .rs1     (rs1),
        .rs2     (rs2),
        .imm8    (imm8),
        .addr9   (addr9),
        .cond    (cond),
        .port    (port),
        .io_dir  (io_dir)
    );

    prog_counter pc_unit (
        .clk         (clk),
        .rst_n       (rst_n),
        .pc_en       (pc_en),
        .pc_load     (pc_load),
        .branch_addr (addr9),
        .pc          (imem_addr)
    );

    register_file registers (
        .clk   (clk),
        .rst_n (rst_n),
        .ra1   (rs1),
        .ra2   (ra2),
        .rd1   (rf_rd1),
        .rd2   (rf_rd2),
        .we    (rf_we),
        .wa    (rd),
        .wd    (rf_wdata)
    );

    alu alu_unit (
        .a       (rf_rd1),
        .b       (rf_rd2),
        .op      (opcode),
        .result  (alu_result),
        .flag_z  (alu_flags[3]),
        .flag_n  (alu_flags[2]),
        .flag_c  (alu_flags[1]),
        .flag_v  (alu_flags[0])
    );

    flags_reg flags_unit (
        .clk       (clk),
        .rst_n     (rst_n),
        .flags_we  (flags_we),
        .flags_in  (alu_flags),
        .flags_out (flags)
    );

    data_memory data_store (
        .clk   (clk),
        .addr  (rf_rd1),
        .we    (mem_we),
        .wdata (rf_rd2),
        .rdata (mem_rdata)
    );

    control_unit control (
        .clk       (clk),
        .rst_n     (rst_n),
        .opcode    (cu_opcode),
        .cond      ((opcode == 4'hE) ? {2'b00, io_dir} : cond),
        .flags     (flags),
        .io_ready  (effective_io_ready),
        .pc_en     (cu_pc_en),
        .pc_load   (pc_load),
        .rf_we     (cu_rf_we),
        .mem_we    (cu_mem_we),
        .io_rd     (cu_io_rd),
        .io_wr     (cu_io_wr),
        .flags_we  (flags_we),
        .wb_sel    (wb_sel),
        .halted    (cu_halted),
        .retire    (cu_retire)
    );

    assign io_port  = port;
    assign io_wdata = rf_rd2;
    assign io_rd    = cu_io_rd && !io_dir && execution_enable;
    assign io_wr    = cu_io_wr && io_dir && execution_enable;

    assign halted = debug_halted;
    assign retire = cu_retire && execution_enable;
    assign retire_pc = imem_addr;
    assign retire_ir = imem_data;
    assign retire_rf_we = rf_we;
    assign retire_rf_addr = rf_we ? rd : 3'b000;
    assign retire_rf_data = rf_we ? rf_wdata : 8'h00;
    assign retire_mem_we = mem_we;
    assign retire_mem_addr = mem_we ? rf_rd1 : 8'h00;
    assign retire_mem_data = mem_we ? rf_rd2 : 8'h00;
    assign retire_flags = flags_we ? alu_flags : flags;

    always @(posedge clk) begin
        if (!rst_n) begin
            debug_halt_meta <= 1'b0;
            debug_halt_sync <= 1'b0;
            debug_step_meta <= 1'b0;
            debug_step_sync <= 1'b0;
            debug_step_sync_d <= 1'b0;
            debug_run_meta <= 1'b0;
            debug_run_sync <= 1'b0;
            debug_run_sync_d <= 1'b0;
            debug_break_enable_meta <= 1'b0;
            debug_break_enable_sync <= 1'b0;
            debug_break_addr_meta <= 9'h000;
            debug_break_addr_sync <= 9'h000;
            debug_stopped <= 1'b0;
            step_active <= 1'b0;
            breakpoint_skip <= 1'b0;
        end else begin
            debug_halt_meta <= debug_halt_request;
            debug_halt_sync <= debug_halt_meta;
            debug_step_meta <= debug_step_request;
            debug_step_sync <= debug_step_meta;
            debug_step_sync_d <= debug_step_sync;
            debug_run_meta <= debug_run_request;
            debug_run_sync <= debug_run_meta;
            debug_run_sync_d <= debug_run_sync;
            debug_break_enable_meta <= debug_break_enable;
            debug_break_enable_sync <= debug_break_enable_meta;
            debug_break_addr_meta <= debug_break_addr;
            debug_break_addr_sync <= debug_break_addr_meta;

            if (debug_halt_sync) begin
                debug_stopped <= 1'b1;
                step_active <= 1'b0;
            end else if (debug_step_sync != debug_step_sync_d) begin
                debug_stopped <= 1'b0;
                step_active <= 1'b1;
                breakpoint_skip <= 1'b1;
            end else if (debug_run_sync && !debug_run_sync_d) begin
                debug_stopped <= 1'b0;
                step_active <= 1'b0;
                breakpoint_skip <= 1'b1;
            end else if (breakpoint_hit) begin
                debug_stopped <= 1'b1;
                step_active <= 1'b0;
            end

            if (retire && step_active) begin
                debug_stopped <= 1'b1;
                step_active <= 1'b0;
            end
            if (retire || imem_addr != debug_break_addr_sync) begin
                breakpoint_skip <= 1'b0;
            end
        end
    end

    always @(posedge clk) begin
        if (!rst_n) begin
            trace_write_ptr <= 3'h0;
            for (debug_index = 0; debug_index < 8; debug_index = debug_index + 1) begin
                debug_registers[debug_index] <= 8'h00;
                trace_buffer[debug_index] <= 29'h00000000;
            end
        end else if (retire) begin
            if (retire_rf_we) begin
                debug_registers[retire_rf_addr] <= retire_rf_data;
            end
            trace_buffer[trace_write_ptr] <= {retire_pc, retire_ir, retire_flags};
            trace_write_ptr <= trace_write_ptr + 3'h1;
        end
    end

endmodule
