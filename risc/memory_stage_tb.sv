`timescale 1ns/1ps

module memory_stage_tb;

    logic        clk;
    logic        rst_n;
    logic [31:0] addr;
    logic [31:0] write_data;
    logic [2:0]  funct3;
    logic        mem_read;
    logic        mem_write;
    logic        backend_hold;

    wire  [31:0] DHADDR;
    wire  [31:0] DHWDATA;
    wire         DHWRITE;
    wire  [2:0]  DHSIZE;
    wire  [1:0]  DHTRANS;

    logic        DHREADY;
    logic [31:0] DHRDATA;

    wire  [31:0] read_data;
    wire         stall_mem;

    memory_stage dut (
        .clk          (clk),
        .rst_n        (rst_n),
        .addr         (addr),
        .write_data   (write_data),
        .funct3       (funct3),
        .mem_read     (mem_read),
        .mem_write    (mem_write),
        .backend_hold (backend_hold),
        .DHADDR       (DHADDR),
        .DHWDATA      (DHWDATA),
        .DHWRITE      (DHWRITE),
        .DHSIZE       (DHSIZE),
        .DHTRANS      (DHTRANS),
        .DHREADY      (DHREADY),
        .DHRDATA      (DHRDATA),
        .read_data    (read_data),
        .stall_mem    (stall_mem)
    );

    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    // 4 KB byte-addressed 2-phase AHB-Lite slave model
    logic [7:0]  sram [0:4095];
    logic [11:0] dphase_addr;
    logic [2:0]  dphase_size;
    logic        dphase_valid;
    logic        dphase_write;

    always @(*) begin
        DHRDATA = { sram[{dphase_addr[11:2], 2'b11}],
                    sram[{dphase_addr[11:2], 2'b10}],
                    sram[{dphase_addr[11:2], 2'b01}],
                    sram[{dphase_addr[11:2], 2'b00}] };
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            dphase_addr  <= 12'd0;
            dphase_size  <= 3'b010;
            dphase_valid <= 1'b0;
            dphase_write <= 1'b0;
        end else if (DHREADY) begin
            dphase_valid <= DHTRANS[1];
            if (DHTRANS[1]) begin
                dphase_addr  <= DHADDR[11:0];
                dphase_size  <= DHSIZE;
                dphase_write <= DHWRITE;
            end

            if (dphase_valid && dphase_write) begin
                case (dphase_size)
                    3'b000: sram[dphase_addr] <= DHWDATA[7:0];
                    3'b001: begin
                        sram[{dphase_addr[11:1], 1'b0}] <= DHWDATA[7:0];
                        sram[{dphase_addr[11:1], 1'b1}] <= DHWDATA[15:8];
                    end
                    3'b010: begin
                        sram[{dphase_addr[11:2], 2'b00}] <= DHWDATA[7:0];
                        sram[{dphase_addr[11:2], 2'b01}] <= DHWDATA[15:8];
                        sram[{dphase_addr[11:2], 2'b10}] <= DHWDATA[23:16];
                        sram[{dphase_addr[11:2], 2'b11}] <= DHWDATA[31:24];
                    end
                    default: ;
                endcase
            end
        end
    end

    int pass_cnt = 0, fail_cnt = 0;

    task automatic ck32(input string label, input logic [31:0] got, input logic [31:0] exp);
        if (got === exp) begin
            $display("  PASS  %-45s got=%08h", label, got);
            pass_cnt++;
        end else begin
            $display("  FAIL  %-45s got=%08h exp=%08h", label, got, exp);
            fail_cnt++;
        end
    endtask

    task automatic ck1(input string label, input logic got, input logic exp);
        if (got === exp) begin
            $display("  PASS  %-45s got=%0b", label, got);
            pass_cnt++;
        end else begin
            $display("  FAIL  %-45s got=%0b exp=%0b", label, got, exp);
            fail_cnt++;
        end
    endtask

    task automatic do_load(input [31:0] a, input [2:0] f3, output logic [31:0] result);
        @(negedge clk);
        addr      = a;
        funct3    = f3;
        mem_read  = 1'b1;
        mem_write = 1'b0;
        #1;
        ck1("Addr phase stall_mem=1", stall_mem, 1'b1);
        @(posedge clk); #1; // Address phase accepted -> enters Data phase
        while (stall_mem) begin
            @(posedge clk); #1;
        end
        result = read_data;
        @(posedge clk); #1; // Data phase captured -> back to IDLE
        mem_read = 1'b0;
    endtask

    task automatic do_store(input [31:0] a, input [31:0] d, input [2:0] f3);
        @(negedge clk);
        addr       = a;
        write_data = d;
        funct3     = f3;
        mem_read   = 1'b0;
        mem_write  = 1'b1;
        #1;
        ck1("Store addr phase stall_mem=1", stall_mem, 1'b1);
        @(posedge clk); #1; // Address phase accepted -> enters Data phase
        while (stall_mem) begin
            @(posedge clk); #1;
        end
        @(posedge clk); #1; // Data phase commits write -> back to IDLE
        mem_write = 1'b0;
    endtask

    logic [31:0] rval;

    initial begin
        for (int i = 0; i < 4096; i++)
            sram[i] = 8'(i);

        rst_n        = 1'b0;
        addr         = 32'h0;
        write_data   = 32'h0;
        funct3       = 3'b010;
        mem_read     = 1'b0;
        mem_write    = 1'b0;
        backend_hold = 1'b0;
        DHREADY      = 1'b1;

        repeat (3) @(posedge clk);
        rst_n = 1'b1;
        #1;

        // Idle check
        ck32("Non-load read_data is 0", read_data, 32'h0);
        ck1 ("Idle stall_mem is 0", stall_mem, 1'b0);

        // Load tests
        sram['h20] = 8'h7F;
        sram['h21] = 8'h80;
        sram['h22] = 8'h00;
        sram['h23] = 8'h80;

        do_load(32'h10, 3'b010, rval);
        ck32("LW MEM[0x10]", rval, 32'h1312_1110);

        do_load(32'h20, 3'b000, rval);
        ck32("LB positive 0x7F", rval, 32'h0000_007F);

        do_load(32'h21, 3'b000, rval);
        ck32("LB negative 0x80", rval, 32'hFFFF_FF80);

        do_load(32'h21, 3'b100, rval);
        ck32("LBU unsigned 0x80", rval, 32'h0000_0080);

        do_load(32'h22, 3'b001, rval);
        ck32("LH negative 0x8000", rval, 32'hFFFF_8000);

        do_load(32'h22, 3'b101, rval);
        ck32("LHU unsigned 0x8000", rval, 32'h0000_8000);

        // Store + Load round trips
        do_store(32'h100, 32'hDEAD_BEEF, 3'b010);
        do_load (32'h100, 3'b010, rval);
        ck32("SW/LW round-trip", rval, 32'hDEAD_BEEF);

        do_store(32'h102, 32'hABCD_1234, 3'b001);
        do_load (32'h102, 3'b101, rval);
        ck32("SH/LHU upper half round-trip", rval, 32'h0000_1234);

        do_store(32'h101, 32'h0000_00A5, 3'b000);
        do_load (32'h101, 3'b100, rval);
        ck32("SB/LBU byte[1] round-trip", rval, 32'h0000_00A5);

        // Wait-state stall test (DHREADY=0 during Data phase)
        @(negedge clk);
        addr      = 32'h10;
        funct3    = 3'b010;
        mem_read  = 1'b1;
        @(posedge clk); #1; // Address phase accepted -> ST_DATA
        DHREADY = 1'b0;
        #1;
        ck1("Wait state holds stall_mem=1", stall_mem, 1'b1);
        ck1("ST_DATA drives DHTRANS[1]=0", DHTRANS[1], 1'b0);
        repeat (2) @(posedge clk);
        #1;
        ck1("Still stalled while DHREADY=0", stall_mem, 1'b1);
        DHREADY = 1'b1;
        #1;
        ck1("Wait state released stall_mem=0", stall_mem, 1'b0);
        ck32("Wait state LW data valid", read_data, 32'h1312_1110);
        @(posedge clk); #1;
        mem_read = 1'b0;

        // backend_hold test (ST_HOLD prevents duplicate transfer)
        @(negedge clk);
        addr         = 32'h100;
        funct3       = 3'b010;
        mem_read     = 1'b1;
        backend_hold = 1'b1;
        @(posedge clk); #1; // ST_IDLE -> ST_DATA
        @(posedge clk); #1; // ST_DATA -> ST_HOLD (DHREADY=1, backend_hold=1)
        ck1("ST_HOLD deasserts stall_mem", stall_mem, 1'b0);
        ck1("ST_HOLD keeps DHTRANS=IDLE", DHTRANS[1], 1'b0);
        ck32("ST_HOLD retains read_data", read_data, 32'hDEAD_BEEF);
        backend_hold = 1'b0;
        @(posedge clk); #1;
        mem_read = 1'b0;

        $display("\n=== memory_stage_tb: %0d passed, %0d failed ===", pass_cnt, fail_cnt);
        if (fail_cnt != 0) $fatal(1, "memory_stage_tb failed");
        $finish;
    end

endmodule
