// Code your design here
`timescale 1ns/1ns
// ======================================================
// 1. FSM MODULE (NO CHANGE)
// ======================================================
module apb_fsm (
    input  logic PCLK,
    input  logic PRESETn,
    input  logic transfer,
    input  logic PREADY,
    input  logic next_transfer,
    output logic PSEL,
    output logic PENABLE,
    output logic [1:0] state
);

    typedef enum logic [1:0] {IDLE=2'b00, SETUP=2'b01, ACCESS=2'b10} state_t;

    state_t curr_state, next_state;

    always_ff @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn) curr_state <= IDLE;
        else          curr_state <= next_state;
    end

    always_comb begin
        next_state = curr_state;
        case (curr_state)
            IDLE:   next_state = transfer ? SETUP : IDLE;
            SETUP:  next_state = ACCESS;
            ACCESS: begin
                if (!PREADY)            next_state = ACCESS;
                else if (next_transfer) next_state = SETUP;
                else                    next_state = IDLE;
            end
        endcase
    end

    always_comb begin
        PSEL = 0;
        PENABLE = 0;
        case (curr_state)
            SETUP:  begin PSEL=1; PENABLE=0; end
            ACCESS: begin PSEL=1; PENABLE=1; end
        endcase
    end

    assign state = curr_state;

endmodule


// ======================================================
// 2. ADDRESS DECODER (NO CHANGE)
// ======================================================
module apb_addr_decoder (
    input  logic [7:0] PADDR,
    input  logic       PSEL_in,
    output logic       PSEL0,
    output logic       PSEL1,
    output logic       PSEL2,
    output logic       PSEL3,
    output logic       valid_sel
);

    always_comb begin
        PSEL0=0; PSEL1=0; PSEL2=0; PSEL3=0;
        valid_sel = 0;

        if (PSEL_in) begin
            case (PADDR[7:4])
                4'h0: begin PSEL0=1; valid_sel=1; end
                4'h1: begin PSEL1=1; valid_sel=1; end
                4'h2: begin PSEL2=1; valid_sel=1; end
                4'h3: begin PSEL3=1; valid_sel=1; end
            endcase
        end
    end

endmodule


// ======================================================
// 3. DATA PATH (NO CHANGE)
// ======================================================
module apb_data_path (
    input  logic        PCLK,
    input  logic        PRESETn,
    input  logic        PSEL,
    input  logic        PENABLE,
    input  logic        PWRITE,
    input  logic [3:0]  PSTRB,
    input  logic [7:0]  PADDR,
    input  logic [31:0] PWDATA,
    output logic [31:0] PRDATA
);

    logic [31:0] mem [0:15];

    always_ff @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn) begin
            for (int i=0;i<16;i++) mem[i] <= 0;
        end
        else if (PSEL && PENABLE && PWRITE) begin
            if (PSTRB[0]) mem[PADDR[5:2]][7:0]   <= PWDATA[7:0];
            if (PSTRB[1]) mem[PADDR[5:2]][15:8]  <= PWDATA[15:8];
            if (PSTRB[2]) mem[PADDR[5:2]][23:16] <= PWDATA[23:16];
            if (PSTRB[3]) mem[PADDR[5:2]][31:24] <= PWDATA[31:24];
        end
    end

    always_comb begin
        if (PSEL && PENABLE && !PWRITE)
            PRDATA = mem[PADDR[5:2]];
        else
            PRDATA = 32'h0;
    end

endmodule


// ======================================================
// 4. PROTECTION LOGIC (UPDATED WITH INTERNAL PREADY)
// ======================================================
module apb_protection_logic (
    input  logic [2:0] PPROT,
    input  logic       PSEL,
    input  logic       PENABLE,
    input  logic       PREADY,
    output logic       prot_error
);

    always_comb begin
        prot_error = 0;

        if (PSEL && PENABLE && PREADY) begin
            if (PPROT[1])        prot_error = 1;
            else if (PPROT[2])   prot_error = 1;
        end
    end

endmodule


// ======================================================
// 5. ERROR LOGIC (NO CHANGE)
// ======================================================
module apb_error_logic (
    input  logic PSEL,
    input  logic PENABLE,
    input  logic PREADY,
    input  logic valid_sel,
    input  logic prot_error,
    output logic PSLVERR
);

    always_comb begin
        if (PSEL && PENABLE && PREADY && (!valid_sel || prot_error))
            PSLVERR = 1;
        else
            PSLVERR = 0;
    end

endmodule


// ======================================================
// 6. HANDSHAKE LOGIC (NEW)
// ======================================================
module apb_ready_logic (
    input  logic PCLK,
    input  logic PRESETn,
    input  logic PSEL,
    input  logic PENABLE,
    output logic PREADY
);

    logic [1:0] wait_count;

    always_ff @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn) begin
            wait_count <= 0;
            PREADY <= 0;
        end
        else if (PSEL && PENABLE) begin
            if (wait_count < 2) begin
                wait_count <= wait_count + 1;
                PREADY <= 0;
            end
            else begin
                PREADY <= 1;
                wait_count <= 0;
            end
        end
        else begin
            PREADY <= 0;
            wait_count <= 0;
        end
    end

endmodule


// ======================================================
// 7. TOP MODULE (FINAL INTEGRATION)
// ======================================================
module apb_top (
    input  logic        PCLK,
    input  logic        PRESETn,
    input  logic        transfer,
    input  logic        next_transfer,
    input  logic        PWRITE,
    input  logic [3:0]  PSTRB,
    input  logic [2:0]  PPROT,
    input  logic [7:0]  PADDR,
    input  logic [31:0] PWDATA,

    output logic [31:0] PRDATA,
    output logic        PENABLE,
    output logic [1:0]  state,
    output logic        PSLVERR,

    output logic        PSEL0,
    output logic        PSEL1,
    output logic        PSEL2,
    output logic        PSEL3
);

    logic PSEL_global;
    logic valid_sel;
    logic prot_error;
    logic PREADY;   // INTERNAL

    // FSM
    apb_fsm fsm (
        .PCLK(PCLK),
        .PRESETn(PRESETn),
        .transfer(transfer),
        .PREADY(PREADY),
        .next_transfer(next_transfer),
        .PSEL(PSEL_global),
        .PENABLE(PENABLE),
        .state(state)
    );

    // READY (NEW)
    apb_ready_logic ready (
        .PCLK(PCLK),
        .PRESETn(PRESETn),
        .PSEL(PSEL_global),
        .PENABLE(PENABLE),
        .PREADY(PREADY)
    );

    // DECODER
    apb_addr_decoder dec (
        .PADDR(PADDR),
        .PSEL_in(PSEL_global),
        .PSEL0(PSEL0),
        .PSEL1(PSEL1),
        .PSEL2(PSEL2),
        .PSEL3(PSEL3),
        .valid_sel(valid_sel)
    );

    // PROTECTION
    apb_protection_logic prot (
        .PPROT(PPROT),
        .PSEL(PSEL_global),
        .PENABLE(PENABLE),
        .PREADY(PREADY),
        .prot_error(prot_error)
    );

    // DATA PATH
    apb_data_path data (
        .PCLK(PCLK),
        .PRESETn(PRESETn),
        .PSEL(valid_sel && !prot_error),
        .PENABLE(PENABLE),
        .PWRITE(PWRITE),
        .PSTRB(PSTRB),
        .PADDR(PADDR),
        .PWDATA(PWDATA),
        .PRDATA(PRDATA)
    );

    // ERROR
    apb_error_logic err (
        .PSEL(PSEL_global),
        .PENABLE(PENABLE),
        .PREADY(PREADY),
        .valid_sel(valid_sel),
        .prot_error(prot_error),
        .PSLVERR(PSLVERR)
    );

endmodule