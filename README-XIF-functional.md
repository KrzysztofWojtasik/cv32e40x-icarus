# Functional XIF example

Apply to feature/xif-support after the XIF extension kit. Run `bash scripts/build_xif.sh` from the repository root. This runs baseline tests and a real custom-0 instruction (0x0020818b), with checks for accepted operands, commit ID, result handshake, and OBI store of 12 at 0x100. No compiler for RISC-V is required. The example coprocessor is separate from the CPU wrapper.

Consumers can compile the generated RTL with their own testbench and coprocessor. Fixed ABI: CV32E40X 0.10.0, X_EXT=1, 2 operands, 32-bit data, 4-bit ID, existing PMA window 0..0xfff. Other configurations require regeneration. Example does not implement compressed or memory offloads, or general concurrent transactions. It is not a full protocol compliance test.

Issue request [110:79] instruction, [78:77] mode, [76:73] ID, [72:41] rs2, [40:9] rs1, [8:7] operand-valid, [6:1] ECS, [0] ECS-valid. Issue response [8] accept, [7] writeback, [6:0] other options. Commit [4:1] ID, [0] kill. Result [59:56] ID, [55:24] data, [23:19] rd, [18] we, [17:0] other fields. Source: upstream 0.10.0 rtl/cv32e40x_if_xif.sv.

No local full simulation was possible in the preparation environment. Merge only after local and CI tests pass. Upstream updates must pass both build variants and functional XIF test before opening a PR. Review interface changes even if the test passes.
