`timescale 1ns / 1ps
module ALU(
input logic [3:0] opcode,
input logic [3:0] opA, opB,
output logic [3:0] result
 );
always_comb begin
  case(opcode)
     4'b0000:result=4'b0000;
     4'b0001:result=opB;
     4'b0010:result=opA+opB;
     4'b0011:result=opA-opB;
     4'b0100:result=opA&opB;
     4'b0101:result=opA | opB;
     4'b0110:result=opA ^ opB;
     4'b0111:result= ~opA;
     default:result=4'b0000;
   endcase
 end 
endmodule
