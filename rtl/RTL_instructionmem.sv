`timescale 1ns / 1ps
module RTL_instructionmem(
input logic clk, we,
input logic [3:0] pc, wr_addr,
input logic [7:0] wr_data,
output logic [7:0] instruction
);
logic [7:0] rom [0:15];
always_ff@(posedge clk) begin
  if(we)
    rom[wr_addr]<=wr_data;
  end
 assign instruction = rom[pc];   
endmodule
