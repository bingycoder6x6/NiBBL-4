`timescale 1ns / 1ps

module tb_basic;

    logic clk, rst, we;
    logic [3:0] wr_addr;
    logic [7:0] wr_data;

    logic [3:0] pc_out;
    logic [3:0] result;

    RTL_proctop dut(
        .clk(clk),
        .rst(rst),
        .we(we),
        .wr_addr(wr_addr),
        .wr_data(wr_data),
        .pc_out(pc_out),
        .result(result)
    );

    // Clock generation - 100 MHz
    initial clk = 0;
    always #5 clk = ~clk;

    // Instruction programming task
    task automatic load_instruction(
        input logic [3:0] addr,
        input logic [7:0] data
    );
        begin
            @(negedge clk);
            we      = 1;
            wr_addr = addr;
            wr_data = data;
        end
    endtask

    // Monitor processor activity
    initial begin
        $monitor(
            "Time=%0t PC=%d INS=%b R0=%d R1=%d R2=%d R3=%d RESULT=%d",
            $time,
            pc_out,
            dut.instruction,
            dut.u_regfile.registers[0],
            dut.u_regfile.registers[1],
            dut.u_regfile.registers[2],
            dut.u_regfile.registers[3],
            result
        );
    end

    initial begin

        rst     = 1;
        we      = 0;
        wr_addr = 0;
        wr_data = 0;

        // Program loading
        load_instruction(0,  8'b10_00_0101); // MOVI R0,5
        load_instruction(1,  8'b10_01_0011); // MOVI R1,3
        load_instruction(2,  8'b0010_00_01); // ADD R0,R1
        load_instruction(3,  8'b0011_00_01); // SUB R0,R1
        load_instruction(4,  8'b0100_00_01); // AND R0,R1
        load_instruction(5,  8'b0101_00_01); // OR R0,R1
        load_instruction(6,  8'b0110_00_01); // XOR R0,R1
        load_instruction(7,  8'b0111_00_00); // NOT R0

        // Overflow testing
        load_instruction(8,  8'b10_10_1111); // MOVI R2,15
        load_instruction(9,  8'b10_11_0001); // MOVI R3,1
        load_instruction(10, 8'b0010_10_11); // ADD R2,R3

        // Underflow testing
        load_instruction(11, 8'b0011_10_11); // SUB R2,R3

        // Same-register operation
        load_instruction(12, 8'b0011_01_01); // SUB R1,R1

        // Invalid instructions
        load_instruction(13, 8'b1111_00_00);
        load_instruction(14, 8'b0001_00_00);

        // NOP
        load_instruction(15, 8'b0000_00_00);

        // Start execution
        @(negedge clk);
        we  = 0;
        rst = 0;

        // Execute all 16 instructions
        repeat(16) @(posedge clk);

        #1;

        // Check final register contents
        if (
            dut.u_regfile.registers[0] === 4'd15 &&
            dut.u_regfile.registers[1] === 4'd0  &&
            dut.u_regfile.registers[2] === 4'd15 &&
            dut.u_regfile.registers[3] === 4'd1  &&
            pc_out === 4'd0
        )
            $display("BASIC TEST PASSED");
        else
            $fatal(1, "BASIC TEST FAILED");

        #10;
        $finish;

    end

endmodule