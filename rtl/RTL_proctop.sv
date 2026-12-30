`timescale 1ns / 1ps

module RTL_proctop(
    input  logic       clk, rst,
    input  logic       we,
    input  logic [3:0] wr_addr,
    input  logic [7:0] wr_data,

    output logic [3:0] pc_out,
    output logic [3:0] result
);

    // Internal signals
    logic [7:0] instruction;
    logic [3:0] alu_op, imm;
    logic [1:0] rs1, rs2, rd;
    logic       imm_sel, reg_we;
    logic [3:0] opA, opB, alu_B;

    // Program Counter
    RTL_programcounter u_pc(
        .clk(clk),
        .rst(rst),
        .pc_en(1'b1),
        .pc(pc_out)
    );

    // Instruction Memory
    RTL_instructionmem u_imem(
        .clk(clk),
        .we(we),
        .pc(pc_out),
        .wr_addr(wr_addr),
        .wr_data(wr_data),
        .instruction(instruction)
    );

    // Instruction Decoder
    RTL_decoder u_decoder(
        .ins(instruction),
        .alu_op(alu_op),
        .rs1(rs1),
        .rs2(rs2),
        .rd(rd),
        .imm(imm),
        .imm_sel(imm_sel),
        .reg_we(reg_we)
    );

    // Register File
    RTL_regfile u_regfile(
        .clk(clk),
        .rst(rst),
        .reg_we(reg_we),
        .rs1(rs1),
        .rs2(rs2),
        .rd(rd),
        .write_data(result),
        .opA(opA),
        .opB(opB)
    );

    // 2:1 Multiplexer for immediate selection
    assign alu_B = imm_sel ? imm : opB;

    // Arithmetic Logic Unit
    ALU u_alu(
        .opcode(alu_op),
        .opA(opA),
        .opB(alu_B),
        .result(result)
    );

endmodule