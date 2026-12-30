`timescale 1ns / 1ps
//rs1-first read address, rs2-second read address, rd-write address, reg_we-write enable, rst-clear registers
module RTL_regfile(
input logic clk, rst, reg_we,
input logic [1:0] rs1, rs2, rd,
input logic [3:0] write_data,
output logic [3:0] opA, opB
);
logic [3:0] registers [0:3];
always_ff@(posedge clk) begin
  if (rst) begin
    for (int i = 0; i < 4; i++)
        registers[i] <= 4'b0000;
  end 
else if (reg_we) begin
     registers[rd]<=write_data;
 end    
end
assign opA=registers[rs1];
assign opB=registers[rs2]; 
endmodule
