module control_tb;
    reg [6:0] opcode;
    wire reg_write, alu_src, mem_write, mem_read, mem_to_reg, branch;
    wire [1:0] alu_op;

    control uut(
        .opcode(opcode),
        .reg_write(reg_write),
        .alu_src(alu_src),
        .mem_write(mem_write),
        .mem_read(mem_read),
        .mem_to_reg(mem_to_reg),
        .branch(branch),
        .alu_op(alu_op)
    );

    initial begin
        $dumpfile("build/control.vcd");
        $dumpvars(0, control_tb);

        // R-type
        opcode = 7'b0110011; #10;
        if ({reg_write, alu_src, mem_write, mem_read, mem_to_reg, branch} !== 6'b100000)
            $fatal(1, "Incorrect controls for %b", opcode);

        // I-type
        opcode = 7'b0010011; #10;
        if ({reg_write, alu_src, mem_write, mem_read, mem_to_reg, branch} !== 6'b110000)
            $fatal(1, "Incorrect controls for %b", opcode);

        // LOAD
        opcode = 7'b0000011; #10;
        if ({reg_write, alu_src, mem_write, mem_read, mem_to_reg, branch} !== 6'b110110)
            $fatal(1, "Incorrect controls for %b", opcode);

        // STORE
        opcode = 7'b0100011; #10;
        if ({reg_write, alu_src, mem_write, mem_read, mem_to_reg, branch} !== 6'b011000)
            $fatal(1, "Incorrect controls for %b", opcode);

        // BRANCH
        opcode = 7'b1100011; #10;
        if ({reg_write, alu_src, mem_write, mem_read, mem_to_reg, branch} !== 6'b000001)
            $fatal(1, "Incorrect controls for %b", opcode);

        $finish;
    end
endmodule
