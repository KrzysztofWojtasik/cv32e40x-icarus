// Flattened XIF wrapper for CV32E40X.
// Generated Verilog top: cv32e40x_icarus_xif_wrapper
// Fixed CORE-V-XIF settings: X_NUM_RS=2, X_ID_WIDTH=4,
// X_MEM_WIDTH=X_RFR_WIDTH=X_RFW_WIDTH=32.
// IMPORTANT: This is a conversion adapter, not an implementation of a coprocessor.
module cv32e40x_icarus_xif_wrapper (
    input  wire clk_i,
    input  wire rst_ni,
    input  wire scan_cg_en_i,
    input  wire [31:0] boot_addr_i,
    input  wire [31:0] dm_exception_addr_i,
    input  wire [31:0] dm_halt_addr_i,
    input  wire [31:0] mhartid_i,
    input  wire [3:0] mimpid_patch_i,
    input  wire [31:0] mtvec_addr_i,

    output wire instr_req_o,
    input  wire instr_gnt_i,
    input  wire instr_rvalid_i,
    output wire [31:0] instr_addr_o,
    input  wire [31:0] instr_rdata_i,
    input  wire instr_err_i,

    output wire data_req_o,
    input  wire data_gnt_i,
    input  wire data_rvalid_i,
    output wire [31:0] data_addr_o,
    output wire [3:0] data_be_o,
    output wire data_we_o,
    output wire [31:0] data_wdata_o,
    input  wire [31:0] data_rdata_i,
    input  wire data_err_i,
    input  wire data_exokay_i,

    output wire [63:0] mcycle_o,
    input  wire [63:0] time_i,

    output wire xif_compressed_valid_o,
    output wire [21:0] xif_compressed_req_o,
    input  wire xif_compressed_ready_i,
    input  wire [32:0] xif_compressed_resp_i,

    output wire xif_issue_valid_o,
    output wire [110:0] xif_issue_req_o,
    input  wire xif_issue_ready_i,
    input  wire [8:0] xif_issue_resp_i,

    output wire xif_commit_valid_o,
    output wire [4:0] xif_commit_o,

    input  wire xif_mem_valid_i,
    input  wire [81:0] xif_mem_req_i,
    output wire xif_mem_ready_o,
    output wire [7:0] xif_mem_resp_o,

    output wire xif_mem_result_valid_o,
    output wire [37:0] xif_mem_result_o,

    input  wire xif_result_valid_i,
    input  wire [59:0] xif_result_i,
    output wire xif_result_ready_o,

    input wire [31:0] irq_i,
    input wire wu_wfe_i,
    input wire clic_irq_i,
    input wire [4:0] clic_irq_id_i,
    input wire [7:0] clic_irq_level_i,
    input wire [1:0] clic_irq_priv_i,
    input wire clic_irq_shv_i,
    input wire fencei_flush_ack_i,
    input wire debug_req_i,
    input wire fetch_enable_i
);
    cv32e40x_if_xif xif_compressed();
    cv32e40x_if_xif xif_issue();
    cv32e40x_if_xif xif_commit();
    cv32e40x_if_xif xif_mem();
    cv32e40x_if_xif xif_mem_result();
    cv32e40x_if_xif xif_result();

    assign xif_compressed_valid_o = xif_compressed.compressed_valid;
    assign xif_compressed_req_o = xif_compressed.compressed_req;
    assign xif_compressed.compressed_ready = xif_compressed_ready_i;
    assign xif_compressed.compressed_resp = xif_compressed_resp_i;

    assign xif_issue_valid_o = xif_issue.issue_valid;
    assign xif_issue_req_o = xif_issue.issue_req;
    assign xif_issue.issue_ready = xif_issue_ready_i;
    assign xif_issue.issue_resp = xif_issue_resp_i;

    assign xif_commit_valid_o = xif_commit.commit_valid;
    assign xif_commit_o = xif_commit.commit;

    assign xif_mem.mem_valid = xif_mem_valid_i;
    assign xif_mem.mem_req = xif_mem_req_i;
    assign xif_mem_ready_o = xif_mem.mem_ready;
    assign xif_mem_resp_o = xif_mem.mem_resp;

    assign xif_mem_result_valid_o = xif_mem_result.mem_result_valid;
    assign xif_mem_result_o = xif_mem_result.mem_result;

    assign xif_result.result_valid = xif_result_valid_i;
    assign xif_result.result = xif_result_i;
    assign xif_result_ready_o = xif_result.result_ready;

    cv32e40x_core #(
        .X_EXT(1),
        .PMA_NUM_REGIONS(1),
        .PMA_CFG('{68'h4008})
    ) core_i (
        .clk_i(clk_i),
        .rst_ni(rst_ni),
        .scan_cg_en_i(scan_cg_en_i),
        .boot_addr_i(boot_addr_i),
        .dm_exception_addr_i(dm_exception_addr_i),
        .dm_halt_addr_i(dm_halt_addr_i),
        .mhartid_i(mhartid_i),
        .mimpid_patch_i(mimpid_patch_i),
        .mtvec_addr_i(mtvec_addr_i),
        .instr_req_o(instr_req_o),
        .instr_gnt_i(instr_gnt_i),
        .instr_rvalid_i(instr_rvalid_i),
        .instr_addr_o(instr_addr_o),
        .instr_rdata_i(instr_rdata_i),
        .instr_err_i(instr_err_i),
        .data_req_o(data_req_o),
        .data_gnt_i(data_gnt_i),
        .data_rvalid_i(data_rvalid_i),
        .data_addr_o(data_addr_o),
        .data_be_o(data_be_o),
        .data_we_o(data_we_o),
        .data_wdata_o(data_wdata_o),
        .data_rdata_i(data_rdata_i),
        .data_err_i(data_err_i),
        .data_exokay_i(data_exokay_i),
        .mcycle_o(mcycle_o),
        .time_i(time_i),
        .xif_compressed_if(xif_compressed),
        .xif_issue_if(xif_issue),
        .xif_commit_if(xif_commit),
        .xif_mem_if(xif_mem),
        .xif_mem_result_if(xif_mem_result),
        .xif_result_if(xif_result),
        .irq_i(irq_i),
        .wu_wfe_i(wu_wfe_i),
        .clic_irq_i(clic_irq_i),
        .clic_irq_id_i(clic_irq_id_i),
        .clic_irq_level_i(clic_irq_level_i),
        .clic_irq_priv_i(clic_irq_priv_i),
        .clic_irq_shv_i(clic_irq_shv_i),
        .fencei_flush_ack_i(fencei_flush_ack_i),
        .debug_req_i(debug_req_i),
        .fetch_enable_i(fetch_enable_i)
    );
endmodule
