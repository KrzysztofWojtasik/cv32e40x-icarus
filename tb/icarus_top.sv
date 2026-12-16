// Standalone Icarus smoke-test wrapper. X_EXT=0: not a reusable XIF-enabled IP.
module icarus_top;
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

    cv32e40x_if_xif xif_compressed();
    cv32e40x_if_xif xif_issue();
    cv32e40x_if_xif xif_commit();
    cv32e40x_if_xif xif_mem();
    cv32e40x_if_xif xif_mem_result();
    cv32e40x_if_xif xif_result();

    function [31:0] rom;
        input [31:0] addr;
        begin
            case (addr)
                32'h00000000: rom = 32'h00500093; // addi x1,x0,5
                32'h00000004: rom = 32'h00700113; // addi x2,x0,7
                32'h00000008: rom = 32'h002081b3; // add x3,x1,x2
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
                if (data_addr == 32'h100 && data_wdata == 32'd12 && data_be == 4'b1111) begin
                    $display("PASS: CPU obliczyl 5 + 7 = 12");
                    $finish;
                end else begin
                    $display("FAIL: nieoczekiwany zapis");
                    $fatal(1);
                end
            end
        end
    end

    cv32e40x_core #(
        .X_EXT(0),
        .PMA_NUM_REGIONS(1),
        .PMA_CFG('{68'h4008})
    ) core_i (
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
        .xif_compressed_if(xif_compressed),
        .xif_issue_if(xif_issue),
        .xif_commit_if(xif_commit),
        .xif_mem_if(xif_mem),
        .xif_mem_result_if(xif_mem_result),
        .xif_result_if(xif_result),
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
        $dumpfile("build/wave.vcd");
        $dumpvars(0, icarus_top);
        repeat (10) @(negedge clk);
        rst_n = 1;
        repeat (5) @(negedge clk);
        fetch_en = 1;
        repeat (500) @(posedge clk);
        $display("TIMEOUT: procesor nie zakonczyl testu");
        $fatal(1);
    end
endmodule
