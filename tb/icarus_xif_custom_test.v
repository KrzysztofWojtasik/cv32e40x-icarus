`timescale 1ns/1ps
// Functional custom-0 test; no built-in ADD instruction.
// Standalone Icarus smoke test for the independent X_EXT=1 wrapper.
module icarus_xif_custom_test;
    reg clk = 0;
    reg rst_n = 0;
    reg fetch_en = 0;
    always #5 clk = ~clk;

    wire instr_req;
    wire [31:0] instr_addr;
    reg instr_rvalid = 0;
    reg [31:0] instr_rdata = 0;

    wire data_req;
    wire [31:0] data_addr;
    wire [3:0] data_be;
    wire data_we;
    wire [31:0] data_wdata;
    reg data_rvalid = 0;
    reg [31:0] data_rdata = 0;
    wire [63:0] mcycle;

    wire xif_compressed_valid;
    wire [21:0] xif_compressed_req;
    wire xif_issue_valid;
    wire [110:0] xif_issue_req;
    wire xif_commit_valid;
    wire [4:0] xif_commit;
    wire xif_mem_ready;
    wire [7:0] xif_mem_resp;
    wire xif_mem_result_valid;
    wire [37:0] xif_mem_result;
    wire xif_result_ready;

    wire issue_ready, result_valid;
    wire [8:0] issue_resp;
    wire [59:0] result_packet;
    reg saw_issue = 0, saw_commit = 0, saw_result = 0;
    reg [3:0] accepted_id;
    wire issue_fire = xif_issue_valid && issue_ready && issue_resp[8];
    xif_custom_add extension_i (
        .clk(clk), .rst_n(rst_n),
        .issue_valid(xif_issue_valid), .issue_req(xif_issue_req),
        .issue_ready(issue_ready), .issue_resp(issue_resp),
        .commit_valid(xif_commit_valid), .commit(xif_commit),
        .result_valid(result_valid), .result(result_packet),
        .result_ready(xif_result_ready)
    );
    always @(posedge clk) if (rst_n) begin
        if (issue_fire) begin
            if (saw_issue || xif_issue_req[110:79] !== 32'h0020818b ||
                xif_issue_req[40:9] !== 32'd5 || xif_issue_req[72:41] !== 32'd7)
                $fatal(1, "Unexpected XIF issue/operands");
            saw_issue <= 1;
            accepted_id <= xif_issue_req[76:73];
            $display("XIF ISSUE id=%h rs1=%d rs2=%d", xif_issue_req[76:73], xif_issue_req[40:9], xif_issue_req[72:41]);
        end
        if (xif_commit_valid && ((saw_issue && xif_commit[4:1] == accepted_id) ||
                                  (issue_fire && xif_commit[4:1] == xif_issue_req[76:73]))) begin
            if (xif_commit[0] !== 1'b0) $fatal(1, "Unexpected XIF kill");
            saw_commit <= 1;
            $display("XIF COMMIT id=%h", xif_commit[4:1]);
        end
        if (result_valid && xif_result_ready) begin
            if (!saw_issue || !saw_commit || saw_result ||
                result_packet[59:56] !== accepted_id || result_packet[55:24] !== 32'd12 ||
                result_packet[23:19] !== 5'd3 || result_packet[18] !== 1'b1)
                $fatal(1, "Unexpected XIF result");
            saw_result <= 1;
            $display("XIF RESULT id=%h rd=%d data=%d", result_packet[59:56], result_packet[23:19], result_packet[55:24]);
        end
    end

    function [31:0] rom;
        input [31:0] addr;
        begin
            case (addr)
                32'h00000000: rom = 32'h00500093; // addi x1,x0,5
                32'h00000004: rom = 32'h00700113; // addi x2,x0,7
                32'h00000008: rom = 32'h0020818b; // custom_add x3,x1,x2 (custom-0)
                32'h0000000c: rom = 32'h10302023; // sw x3,256(x0)
                32'h00000010: rom = 32'h0000006f; // jal x0,0
                default:      rom = 32'h00000013;
            endcase
        end
    endfunction

    always @(posedge clk) begin
        if (!rst_n) begin
            instr_rvalid <= 0;
            instr_rdata <= 0;
            data_rvalid <= 0;
            data_rdata <= 0;
        end else begin
            instr_rvalid <= instr_req;
            if (instr_req) begin
                instr_rdata <= rom(instr_addr);
                $display("FETCH addr=%08h", instr_addr);
            end
            data_rvalid <= data_req;
            data_rdata <= 0;
            if (data_req && data_we) begin
                $display("STORE addr=%08h data=%08h be=%b", data_addr, data_wdata, data_be);
                if (data_addr == 32'h100 && data_wdata == 32'd12 && data_be == 4'b1111 && saw_issue && saw_commit && saw_result) begin
                    $display("PASS: custom-0 XIF issue/commit/result and OBI store");
                    $finish;
                end else begin
                    $display("FAIL: nieoczekiwany zapis");
                    $fatal(1);
                end
            end
        end
    end

    cv32e40x_icarus_xif_wrapper core_i (
        .clk_i(clk),
        .rst_ni(rst_n),
        .scan_cg_en_i(1'b0),
        .boot_addr_i(32'h00000000),
        .dm_exception_addr_i(32'hf0000000),
        .dm_halt_addr_i(32'hf0000000),
        .mhartid_i(32'b0),
        .mimpid_patch_i(4'b0),
        .mtvec_addr_i(32'h00000200),
        .instr_req_o(instr_req),
        .instr_gnt_i(1'b1),
        .instr_rvalid_i(instr_rvalid),
        .instr_addr_o(instr_addr),
        .instr_rdata_i(instr_rdata),
        .instr_err_i(1'b0),
        .data_req_o(data_req),
        .data_gnt_i(1'b1),
        .data_rvalid_i(data_rvalid),
        .data_addr_o(data_addr),
        .data_be_o(data_be),
        .data_we_o(data_we),
        .data_wdata_o(data_wdata),
        .data_rdata_i(data_rdata),
        .data_err_i(1'b0),
        .data_exokay_i(1'b1),
        .mcycle_o(mcycle),
        .time_i(64'b0),
        .xif_compressed_valid_o(xif_compressed_valid),
        .xif_compressed_req_o(xif_compressed_req),
        .xif_compressed_ready_i(1'b1),
        .xif_compressed_resp_i(33'b0),
        .xif_issue_valid_o(xif_issue_valid),
        .xif_issue_req_o(xif_issue_req),
        .xif_issue_ready_i(issue_ready),
        .xif_issue_resp_i(issue_resp),
        .xif_commit_valid_o(xif_commit_valid),
        .xif_commit_o(xif_commit),
        .xif_mem_valid_i(1'b0),
        .xif_mem_req_i(82'b0),
        .xif_mem_ready_o(xif_mem_ready),
        .xif_mem_resp_o(xif_mem_resp),
        .xif_mem_result_valid_o(xif_mem_result_valid),
        .xif_mem_result_o(xif_mem_result),
        .xif_result_valid_i(result_valid),
        .xif_result_i(result_packet),
        .xif_result_ready_o(xif_result_ready),
        .irq_i(32'b0),
        .wu_wfe_i(1'b0),
        .clic_irq_i(1'b0),
        .clic_irq_id_i(5'b0),
        .clic_irq_level_i(8'b0),
        .clic_irq_priv_i(2'b0),
        .clic_irq_shv_i(1'b0),
        .fencei_flush_ack_i(1'b1),
        .debug_req_i(1'b0),
        .fetch_enable_i(fetch_en)
    );
    initial begin
        $dumpfile("build/xif_custom_wave.vcd");
        $dumpvars(0, icarus_xif_custom_test);
        repeat (10) @(negedge clk);
        rst_n = 1;
        repeat (5) @(negedge clk);
        fetch_en = 1;
        repeat (500) @(posedge clk);
        $display("TIMEOUT: procesor nie zakonczyl testu");
        $fatal(1);
    end
endmodule
