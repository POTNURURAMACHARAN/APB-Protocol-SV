// Code your testbench here
// or browse Examples
`timescale 1ns/1ns

module tb;

    //=========================================
    // SIGNAL DECLARATION
    //=========================================
    logic        PCLK;
    logic        PRESETn;
    logic        transfer;
    logic        next_transfer;
    logic        PWRITE;
    logic [3:0]  PSTRB;
    logic [2:0]  PPROT;
    logic [7:0]  PADDR;
    logic [31:0] PWDATA;

    logic [31:0] PRDATA;
    logic        PENABLE;
  logic [1:0]  state;
    logic        PSLVERR;

    logic PSEL0;
    logic PSEL1;
    logic PSEL2;
    logic PSEL3;

    //=========================================
    // DUT
    //=========================================
    apb_top dut (
        .PCLK(PCLK),
        .PRESETn(PRESETn),
        .transfer(transfer),
        .next_transfer(next_transfer),
        .PWRITE(PWRITE),
        .PSTRB(PSTRB),
        .PPROT(PPROT),
        .PADDR(PADDR),
        .PWDATA(PWDATA),

        .PRDATA(PRDATA),
        .PENABLE(PENABLE),
        .state(state),
        .PSLVERR(PSLVERR),

        .PSEL0(PSEL0),
        .PSEL1(PSEL1),
        .PSEL2(PSEL2),
        .PSEL3(PSEL3)
    );

    //=========================================
    // CLOCK GENERATION
    //=========================================
    initial begin
        PCLK = 0;
        forever #5 PCLK = ~PCLK;
    end

    //=========================================
    // MONITOR
    //=========================================
    initial begin
        $monitor(
        "TIME=%0t STATE=%0d PADDR=%h PWDATA=%h PRDATA=%h PSEL0=%b PSEL1=%b PSEL2=%b PSEL3=%b PENABLE=%b PSLVERR=%b",
        $time,state,PADDR,PWDATA,PRDATA,
        PSEL0,PSEL1,PSEL2,PSEL3,
        PENABLE,PSLVERR);
    end

    //=========================================
    // TEST SEQUENCE
    //=========================================
    initial begin

        // INITIAL VALUES
        transfer      = 0;
        next_transfer = 0;
        PWRITE        = 0;
        PSTRB         = 4'b1111;
        PPROT         = 3'b000;
        PADDR         = 8'h00;
        PWDATA        = 32'h0;

        //=====================================
        // RESET
        //=====================================
        PRESETn = 0;

        #20;

        PRESETn = 1;

        //=====================================
        // WRITE OPERATION
        //=====================================
        @(posedge PCLK);

        transfer = 1;
        PWRITE   = 1;
        PADDR    = 8'h04;
        PWDATA   = 32'h12345678;

        @(posedge PCLK);

        transfer = 0;

        // WAIT FOR READY
        repeat(5) @(posedge PCLK);

        $display("WRITE COMPLETED");

        //=====================================
        // READ OPERATION
        //=====================================
        @(posedge PCLK);

        transfer = 1;
        PWRITE   = 0;
        PADDR    = 8'h04;

        @(posedge PCLK);

        transfer = 0;

        repeat(5) @(posedge PCLK);

        $display("READ DATA = %h", PRDATA);

        //=====================================
        // PROTECTION ERROR
        //=====================================
        @(posedge PCLK);

        transfer = 1;
        PWRITE   = 1;
        PPROT    = 3'b010;
        PADDR    = 8'h08;
        PWDATA   = 32'hAAAAAAAA;

        @(posedge PCLK);

        transfer = 0;

        repeat(5) @(posedge PCLK);

        //=====================================
        // INVALID ADDRESS
        //=====================================
        @(posedge PCLK);

        transfer = 1;
        PWRITE   = 1;
        PPROT    = 3'b000;
        PADDR    = 8'hF0;
        PWDATA   = 32'h55555555;

        @(posedge PCLK);

        transfer = 0;

        repeat(5) @(posedge PCLK);

        //=====================================
        // FINISH
        //=====================================
        #20;

        $finish;

    end

    //=========================================
    // DUMP FILE
    //=========================================
    initial begin
        $dumpfile("dump.vcd");
        $dumpvars(0,tb);
    end

endmodule