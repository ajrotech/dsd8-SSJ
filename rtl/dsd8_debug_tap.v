// dsd8_debug_tap.v -- compact JTAG-style TAP for DSD-8 debug commands

module dsd8_debug_tap (
    input  wire        tck,
    input  wire        rst_n,
    input  wire        tms,
    input  wire        tdi,
    output wire        tdo,
    output reg         debug_halt_request,
    output reg         debug_step_request,
    output reg         debug_run_request,
    output reg         debug_break_enable,
    output reg  [8:0]  debug_break_addr,
    output reg  [2:0]  debug_reg_addr,
    output reg  [2:0]  debug_trace_index,
    input  wire        debug_halted,
    input  wire [8:0]  debug_pc,
    input  wire [15:0] debug_ir,
    input  wire [3:0]  debug_flags,
    input  wire [7:0]  debug_reg_data,
    input  wire [31:0] debug_trace_data
);

    localparam [3:0] IR_IDCODE     = 4'h1;
    localparam [3:0] IR_CONTROL    = 4'h2;
    localparam [3:0] IR_STATUS     = 4'h3;
    localparam [3:0] IR_REG_READ   = 4'h4;
    localparam [3:0] IR_TRACE_READ = 4'h5;

    localparam [3:0] TEST_LOGIC_RESET = 4'd0;
    localparam [3:0] RUN_TEST_IDLE    = 4'd1;
    localparam [3:0] SELECT_DR_SCAN   = 4'd2;
    localparam [3:0] CAPTURE_DR       = 4'd3;
    localparam [3:0] SHIFT_DR         = 4'd4;
    localparam [3:0] EXIT1_DR         = 4'd5;
    localparam [3:0] PAUSE_DR         = 4'd6;
    localparam [3:0] EXIT2_DR         = 4'd7;
    localparam [3:0] UPDATE_DR        = 4'd8;
    localparam [3:0] SELECT_IR_SCAN   = 4'd9;
    localparam [3:0] CAPTURE_IR       = 4'd10;
    localparam [3:0] SHIFT_IR         = 4'd11;
    localparam [3:0] EXIT1_IR         = 4'd12;
    localparam [3:0] PAUSE_IR         = 4'd13;
    localparam [3:0] EXIT2_IR         = 4'd14;
    localparam [3:0] UPDATE_IR        = 4'd15;

    reg [3:0] state;
    reg [3:0] next_state;
    reg [3:0] ir_shift;
    reg [3:0] current_ir;
    reg [31:0] dr_shift;

    always @* begin
        case (state)
            TEST_LOGIC_RESET: next_state = tms ? TEST_LOGIC_RESET : RUN_TEST_IDLE;
            RUN_TEST_IDLE:    next_state = tms ? SELECT_DR_SCAN : RUN_TEST_IDLE;
            SELECT_DR_SCAN:   next_state = tms ? SELECT_IR_SCAN : CAPTURE_DR;
            CAPTURE_DR:       next_state = tms ? EXIT1_DR : SHIFT_DR;
            SHIFT_DR:         next_state = tms ? EXIT1_DR : SHIFT_DR;
            EXIT1_DR:         next_state = tms ? UPDATE_DR : PAUSE_DR;
            PAUSE_DR:         next_state = tms ? EXIT2_DR : PAUSE_DR;
            EXIT2_DR:         next_state = tms ? UPDATE_DR : SHIFT_DR;
            UPDATE_DR:        next_state = tms ? SELECT_DR_SCAN : RUN_TEST_IDLE;
            SELECT_IR_SCAN:   next_state = tms ? TEST_LOGIC_RESET : CAPTURE_IR;
            CAPTURE_IR:       next_state = tms ? EXIT1_IR : SHIFT_IR;
            SHIFT_IR:         next_state = tms ? EXIT1_IR : SHIFT_IR;
            EXIT1_IR:         next_state = tms ? UPDATE_IR : PAUSE_IR;
            PAUSE_IR:         next_state = tms ? EXIT2_IR : PAUSE_IR;
            EXIT2_IR:         next_state = tms ? UPDATE_IR : SHIFT_IR;
            UPDATE_IR:        next_state = tms ? SELECT_DR_SCAN : RUN_TEST_IDLE;
            default:          next_state = TEST_LOGIC_RESET;
        endcase
    end

    always @(posedge tck) begin
        if (!rst_n) begin
            state <= TEST_LOGIC_RESET;
            current_ir <= IR_IDCODE;
            debug_halt_request <= 1'b0;
            debug_step_request <= 1'b0;
            debug_run_request <= 1'b0;
            debug_break_enable <= 1'b0;
            debug_break_addr <= 9'h000;
            debug_reg_addr <= 3'h0;
            debug_trace_index <= 3'h0;
        end else begin
            state <= next_state;
            case (state)
                CAPTURE_IR: ir_shift <= 4'b0001;
                SHIFT_IR:   ir_shift <= {tdi, ir_shift[3:1]};
                UPDATE_IR:  current_ir <= ir_shift[3:0];
                CAPTURE_DR: begin
                    case (current_ir)
                        IR_IDCODE: dr_shift <= 32'h4453_4438;
                        IR_CONTROL: dr_shift <= {14'h0000, debug_trace_index,
                                                 debug_reg_addr, debug_break_addr,
                                                 debug_break_enable, 2'b00};
                        IR_STATUS: dr_shift <= {2'b00, debug_halted, debug_flags,
                                                debug_pc, debug_ir};
                        IR_REG_READ: dr_shift <= {24'h000000, debug_reg_data};
                        IR_TRACE_READ: dr_shift <= debug_trace_data;
                        default: dr_shift <= 32'h0000_0000;
                    endcase
                end
                SHIFT_DR: dr_shift <= {tdi, dr_shift[31:1]};
                UPDATE_DR: begin
                    if (current_ir == IR_CONTROL) begin
                        debug_break_enable <= dr_shift[2];
                        debug_break_addr <= dr_shift[11:3];
                        debug_reg_addr <= dr_shift[14:12];
                        debug_trace_index <= dr_shift[17:15];
                        case (dr_shift[1:0])
                            2'b01: begin
                                debug_halt_request <= 1'b1;
                                debug_run_request <= 1'b0;
                            end
                            2'b10: begin
                                debug_halt_request <= 1'b0;
                                debug_step_request <= ~debug_step_request;
                                debug_run_request <= 1'b0;
                            end
                            2'b11: begin
                                debug_halt_request <= 1'b0;
                                debug_run_request <= 1'b1;
                            end
                            default: begin
                            end
                        endcase
                    end
                end
                default: begin
                end
            endcase
        end
    end

    assign tdo = (state == SHIFT_IR) ? ir_shift[0] :
                 (state == SHIFT_DR) ? dr_shift[0] : 1'b0;

endmodule
