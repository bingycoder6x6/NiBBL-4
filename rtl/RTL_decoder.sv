`timescale 1ns / 1ps
//ins->instruction, 
//alu_op->operation for ALU,
//rs1->first read address,
//rs2->second read address, 
//rd->destination address,
//imm->immediate value,
//imm_Sel->select immediate operand,
//reg_we->register write enable,
module RTL_decoder(
input logic [7:0] ins,
output logic [3:0] alu_op,
output logic [1:0] rs1, rs2, rd,
output logic [3:0]  imm,
output logic imm_sel, reg_we
);
always_comb begin
//default assignments
  alu_op=4'b0000;
  rs1=ins[3:2];
  rs2=ins[1:0];
  rd=ins[3:2];
  imm=ins[3:0];
  imm_sel=1'b0;
  reg_we=1'b0;
 if(ins[7:6]==2'b10) begin//only for MOVI condition
  alu_op=4'b0001;
  rd=ins[5:4];
  imm_sel=1'b1;
  reg_we=1'b1;
 end
 else begin
   case(ins[7:4])
     4'b0000:begin
       alu_op=4'b0000;
       reg_we=1'b0;
     end
     4'b0010:begin
       alu_op=4'b0010;
       reg_we=1'b1;
     end
     4'b0011:begin
       alu_op= 4'b0011;
       reg_we=1'b1;
     end
     4'b0100:begin
       alu_op=4'b0100;
       reg_we=1'b1;
     end
     4'b0101:begin
     alu_op=4'b0101;
     reg_we=1'b1;
     end
     4'b0110:begin
      alu_op=4'b0110;
      reg_we=1'b1;
     end
     4'b0111:begin
      alu_op=4'b0111;
      reg_we=1'b1;
     end 
    default:begin
    alu_op = 4'b0000;
    reg_we = 1'b0;
    end
   endcase 
  end
 end 
endmodule 
