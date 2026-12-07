`timescale 1ns/1ps

module writeback_stage_tb;

    logic [1:0]  mem_to_reg;
    logic [31:0] alu_result;
    logic [31:0] mem_data;
    logic [31:0] pc_plus4;
    wire  [31:0] wb_write_data;

    writeback_stage dut (
        .mem_to_reg    (mem_to_reg),
        .alu_result    (alu_result),
        .mem_data      (mem_data),
        .pc_plus4      (pc_plus4),
        .wb_write_data (wb_write_data)
    );

    int pass_cnt = 0, fail_cnt = 0;

    task automatic ck32(input string label, input logic [31:0] got, input logic [31:0] exp);
        if (got === exp) begin
            $display("  PASS  %-40s got=%08h", label, got);
            pass_cnt++;
        end else begin
            $display("  FAIL  %-40s got=%08h exp=%08h", label, got, exp);
            fail_cnt++;
        end
    endtask

    initial begin
        alu_result = 32'hAAAA_1111;
        mem_data   = 32'hBBBB_2222;
        pc_plus4   = 32'hCCCC_3333;

        mem_to_reg = 2'b00; #1;
        ck32("mem_to_reg=00 selects alu_result", wb_write_data, 32'hAAAA_1111);

        mem_to_reg = 2'b01; #1;
        ck32("mem_to_reg=01 selects mem_data", wb_write_data, 32'hBBBB_2222);

        mem_to_reg = 2'b10; #1;
        ck32("mem_to_reg=10 selects pc_plus4", wb_write_data, 32'hCCCC_3333);

        mem_to_reg = 2'b11; #1;
        ck32("mem_to_reg=11 defaults to 0", wb_write_data, 32'h0000_0000);

        // Source independence
        mem_to_reg = 2'b01;
        alu_result = 32'hFFFF_FFFF;
        pc_plus4   = 32'h1234_5678;
        #1;
        ck32("mem_to_reg=01 ignores alu/pc4 changes", wb_write_data, 32'hBBBB_2222);

        $display("\n=== writeback_stage_tb: %0d passed, %0d failed ===", pass_cnt, fail_cnt);
        if (fail_cnt != 0) $fatal(1, "writeback_stage_tb failed");
        $finish;
    end

endmodule
