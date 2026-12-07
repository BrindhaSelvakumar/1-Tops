`timescale 1ns / 1ps

module memory_stage (
    input  wire        clk,
    input  wire        rst_n,
    input  wire [31:0] addr,
    input  wire [31:0] write_data,
    input  wire [2:0]  funct3,
    input  wire        mem_read,
    input  wire        mem_write,
    input  wire        backend_hold,

    output wire [31:0] DHADDR,
    output wire [31:0] DHWDATA,
    output wire        DHWRITE,
    output wire [2:0]  DHSIZE,
    output wire [1:0]  DHTRANS,

    input  wire        DHREADY,
    input  wire [31:0] DHRDATA,

    output wire [31:0] read_data,
    output wire        stall_mem
);

    localparam [1:0] ST_IDLE = 2'b00,
                     ST_DATA = 2'b01,
                     ST_HOLD = 2'b10;

    reg [1:0]  state;
    reg [31:0] rdata_hold;

    wire mem_req = mem_read || mem_write;

    // AHB-Lite Address Phase is presented only in ST_IDLE; Data Phase holds IDLE on DHTRANS
    assign DHADDR  = addr;
    assign DHWRITE = mem_write;
    assign DHTRANS = ((state == ST_IDLE) && mem_req) ? 2'b10 : 2'b00;

    // Transfer size
    assign DHSIZE =
        (funct3[1:0] == 2'b00) ? 3'b000 : // Byte
        (funct3[1:0] == 2'b01) ? 3'b001 : // Halfword
                                 3'b010;  // Word

    // Store data byte replication for AHB sub-word writes (held stable across Data Phase)
    assign DHWDATA = (DHSIZE == 3'b000) ? {4{write_data[7:0]}}  :
                     (DHSIZE == 3'b001) ? {2{write_data[15:0]}} :
                                          write_data;

    // Load data byte/halfword slicing and sign-extension
    wire [7:0] byte_sel = (addr[1:0] == 2'b00) ? DHRDATA[7:0]   :
                          (addr[1:0] == 2'b01) ? DHRDATA[15:8]  :
                          (addr[1:0] == 2'b10) ? DHRDATA[23:16] :
                                                 DHRDATA[31:24];

    wire [15:0] half_sel = (addr[1] == 1'b0) ? DHRDATA[15:0] : DHRDATA[31:16];

    wire [31:0] formatted_rdata =
        !mem_read          ? 32'h0                           :
        (funct3 == 3'b000) ? {{24{byte_sel[7]}}, byte_sel}   : // LB  (signed byte)
        (funct3 == 3'b001) ? {{16{half_sel[15]}}, half_sel}  : // LH  (signed halfword)
        (funct3 == 3'b100) ? {24'b0, byte_sel}               : // LBU (unsigned byte)
        (funct3 == 3'b101) ? {16'b0, half_sel}               : // LHU (unsigned halfword)
                             DHRDATA;                          // LW  (word)

    assign read_data = (state == ST_HOLD) ? (mem_read ? rdata_hold : 32'h0)
                                          : formatted_rdata;

    // Stall pipeline during Address Phase to wait for Data Phase, and during Data Phase if !DHREADY
    assign stall_mem = ((state == ST_IDLE) && mem_req) ||
                       ((state == ST_DATA) && !DHREADY);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state      <= ST_IDLE;
            rdata_hold <= 32'h0;
        end else begin
            case (state)
                ST_IDLE: begin
                    if (mem_req && DHREADY)
                        state <= ST_DATA;
                end

                ST_DATA: begin
                    if (DHREADY) begin
                        if (backend_hold) begin
                            rdata_hold <= formatted_rdata;
                            state      <= ST_HOLD;
                        end else begin
                            state <= ST_IDLE;
                        end
                    end
                end

                ST_HOLD: begin
                    if (!backend_hold)
                        state <= ST_IDLE;
                end

                default: state <= ST_IDLE;
            endcase
        end
    end

endmodule
