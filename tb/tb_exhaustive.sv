`timescale 1ns / 1ps

module tb_exhaustive;

    logic clk = 0;
    logic rst = 1;
    logic we  = 0;

    logic [3:0] wr_addr;
    logic [7:0] wr_data;

    logic [3:0] pc_out;
    logic [3:0] result;

    // DUT
    RTL_proctop dut(
        .clk(clk),
        .rst(rst),
        .we(we),
        .wr_addr(wr_addr),
        .wr_data(wr_data),
        .pc_out(pc_out),
        .result(result)
    );

    // Clock generation
    always #5 clk = ~clk;

    // Separate PC for enable and stall testing
    logic enable = 0;
    logic [3:0] probe_pc;

    RTL_programcounter probe(
        .clk(clk),
        .rst(rst),
        .pc_en(enable),
        .pc(probe_pc)
    );

    // Reference instruction memory
    logic [7:0] image [0:15];

    // Reference register file
    logic [3:0] model [0:3];

    logic [3:0] addr;

    integer executed = 0;
    integer targets = 0;
    integer patterns;

    logic [15:0] state_bits;

    logic [31:0] seed = 32'h7216_9a35;

    // MOVI instruction generator
    function automatic logic [7:0] movi(
        input logic [1:0] dest,
        input logic [3:0] value
    );
        return {2'b10, dest, value};
    endfunction

    // Check PC and all registers
    task automatic check_state;

        if (pc_out !== addr)
            $fatal(1,
                "PC ERROR: Time=%0t Expected=%h Actual=%h",
                $time, addr, pc_out
            );

        for (int k = 0; k < 4; k++) begin

            if (dut.u_regfile.registers[k] !== model[k])
                $fatal(1,
                    "REGISTER ERROR: Time=%0t PC=%h R%0d Expected=%h Actual=%h",
                    $time,
                    addr,
                    k,
                    model[k],
                    dut.u_regfile.registers[k]
                );

        end

    endtask

    // Load instruction memory
    task automatic load_word(
        input logic [3:0] slot,
        input logic [7:0] word_in
    );

        @(negedge clk);

        rst     = 1;
        we      = 1;
        wr_addr = slot;
        wr_data = word_in;

        image[slot] = word_in;

        @(posedge clk);
        #1;

        addr = 0;

        for (int k = 0; k < 4; k++)
            model[k] = 0;

        check_state();

        if (dut.u_imem.rom[slot] !== word_in)
            $fatal(1,
                "MEMORY WRITE ERROR: Address=%h Expected=%h",
                slot, word_in
            );

    endtask

    // Execute and verify one instruction
    task automatic step;

        logic [7:0] ins;
        logic [1:0] dst;

        logic [3:0] a, b, y;

        logic writes;

        @(negedge clk);

        rst = 0;
        we  = 0;

        #1;

        // Reference model
        ins = image[addr];

        dst = ins[3:2];

        a = model[dst];
        b = model[ins[1:0]];

        writes = 1;

        case (ins[7:4])

            // MOVI
            4'h8, 4'h9, 4'hA, 4'hB: begin
                dst = ins[5:4];
                y   = ins[3:0];
            end

            4'h2: y = a + b; // ADD
            4'h3: y = a - b; // SUB
            4'h4: y = a & b; // AND
            4'h5: y = a | b; // OR
            4'h6: y = a ^ b; // XOR
            4'h7: y = ~a;    // NOT

            default: begin
                writes = 0;
                y = 0;
            end

        endcase

        // Check combinational outputs
        if (
            dut.instruction !== ins ||
            result !== y ||
            dut.reg_we !== writes ||
            (writes && dut.rd !== dst)
        ) begin

            $fatal(1,
                "EXECUTION ERROR: Time=%0t PC=%h Expected INS/RESULT/WE/RD=%h/%h/%b/%h Actual=%h/%h/%b/%h",
                $time,
                addr,
                ins,
                y,
                writes,
                dst,
                dut.instruction,
                result,
                dut.reg_we,
                dut.rd
            );

        end

        // Wait for writeback
        @(posedge clk);
        #1;

        // Update reference register file
        if (writes)
            model[dst] = y;

        // Update reference PC
        addr = addr + 4'd1;

        // Compare actual and expected states
        check_state();

        executed++;

    endtask

    // Main verification
    initial begin

        patterns = $test$plusargs("FULL") ? 65536 : 256;

        // TEST 1: Initialize instruction memory

        for (int i = 0; i < 16; i++)
            load_word(i[3:0], 8'h00);

        // TEST 2: Basic arithmetic

        load_word(0, movi(1,5));
        load_word(1, movi(2,3));
        load_word(2, 8'h26);

        repeat (3) step();

        if (dut.u_regfile.registers[1] !== 4'd8)
            $fatal(1, "5 + 3 FAILED");

        $display("PASS: MOVI, MOVI, ADD");

        // TEST 3: PC hold, increment and wraparound

        for (int i = 0; i < 16; i++) begin

            enable = 0;

            step();

            if (probe_pc !== i[3:0])
                $fatal(1, "PC HOLD FAILED AT %0d", i);

            enable = 1;

            step();

            if (probe_pc !== i[3:0] + 4'd1)
                $fatal(1, "PC INCREMENT FAILED AT %0d", i);

        end

        $display("PASS: PC TEST");

        // TEST 4: Every instruction at every memory address

        for (int n = 0; n < 256; n++) begin

            for (int j = 0; j < 16; j++)
                load_word(j[3:0], n[7:0] + j[7:0]);

            repeat (32) step();

        end

        $display("PASS: MEMORY SWEEP");

        // TEST 5: Randomized instruction sequences

        for (int n = 0; n < 128; n++) begin

            for (int j = 0; j < 16; j++) begin

                seed = seed ^ (seed << 13);
                seed = seed ^ (seed >> 17);
                seed = seed ^ (seed << 5);

                load_word(j[3:0], seed[7:0]);

            end

            repeat (48) step();

        end

        $display("PASS: RANDOMIZED PROGRAMS");

        // TEST 6: Exhaustive instruction verification

        for (int code = 0; code < 256; code++) begin

            load_word(4, code[7:0]);

            for (int p = 0; p < patterns; p++) begin

                if (patterns == 65536) begin

                    state_bits = p[15:0];

                end

                else begin

                    state_bits = {~p[7:0], p[7:0]};

                    state_bits[4*code[1:0] +: 4] = p[3:0];

                    state_bits[4*code[3:2] +: 4] = p[7:4];

                end

                // Initialize all four registers using MOVI

                for (int j = 0; j < 4; j++) begin

                    load_word(
                        j[3:0],
                        movi(j[1:0], state_bits[4*j +: 4])
                    );

                end

                // Execute 4 MOVIs and target instruction

                repeat (5) step();

                targets++;

            end

        end

        if (targets != 256 * patterns)
            $fatal(1, "INCOMPLETE VERIFICATION");

        $display("=================================");
        $display("ALL TESTS PASSED");
        $display("Target cases = %0d", targets);
        $display("Instructions checked = %0d", executed);
        $display("=================================");

        $finish;

    end

    // Simulation timeout protection

    initial begin
        #1800000000;
        $fatal(1, "SIMULATION TIMEOUT");
    end

endmodule