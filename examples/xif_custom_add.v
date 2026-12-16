// Example single-outstanding custom-0 ALU for CV32E40X 0.10.0.
// Fixed XIF ABI: 2 sources, 32-bit operands/results, 4-bit ID.
module xif_custom_add (
    input wire clk, rst_n,
    input wire issue_valid,
    input wire [110:0] issue_req,
    output wire issue_ready,
    output wire [8:0] issue_resp,
    input wire commit_valid,
    input wire [4:0] commit,
    output wire result_valid,
    output wire [59:0] result,
    input wire result_ready
);
    wire [31:0] instr = issue_req[110:79];
    wire [3:0] issue_id = issue_req[76:73];
    wire [31:0] rs1 = issue_req[40:9];
    wire [31:0] rs2 = issue_req[72:41];
    wire match_add = (instr & 32'hfe00707f) == 32'h0000000b;
    wire accept = match_add && (&issue_req[8:7]);
    reg pending, committed;
    reg [3:0] id;
    reg [4:0] rd;
    reg [31:0] value;
    wire issue_fire = issue_valid && issue_ready && accept;
    wire commit_new = commit_valid && commit[4:1] == issue_id;
    wire commit_pending = commit_valid && commit[4:1] == id;
    assign issue_ready = !pending;
    assign issue_resp = {accept, accept, 7'b0};
    assign result_valid = pending && committed;
    assign result = {id, value, rd, 1'b1, 18'b0};
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            pending <= 0; committed <= 0;
            id <= 0; rd <= 0; value <= 0;
        end else if (pending) begin
            if (commit_pending && commit[0]) begin
                pending <= 0; committed <= 0;
            end else if (result_valid && result_ready) begin
                pending <= 0; committed <= 0;
            end else if (commit_pending) committed <= 1;
        end else if (issue_fire) begin
            id <= issue_id;
            rd <= instr[11:7];
            value <= rs1 + rs2;
            pending <= !(commit_new && commit[0]);
            committed <= commit_new && !commit[0];
        end
    end
endmodule
