`timescale 1ns / 1ps
module RTL_programcounter(
input logic clk, rst, pc_en,
output logic [3:0] pc
);
always_ff@(posedge clk) begin
  if (rst)
     pc<=0;
  else if (pc_en)
     pc<=pc+1;
  end       
endmodule
