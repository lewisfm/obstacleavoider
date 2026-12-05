module vga(
    input logic clk,
    output logic HSYNC,
    output logic VSYNC,
    output logic [9:0] COLcounter,
    output logic [9:0] ROWcounter,
    output logic Video
);
logic Hstatus;
logic Vstatus;

always @(posedge clk) begin
    COLcounter <= COLcounter + 1'd1;
    if (COLcounter == 10'd799) begin
        COLcounter <= 10'd0;
        if (ROWcounter == 10'd524) 
            ROWcounter <= 10'd0;
        else
            ROWcounter <= ROWcounter + 10'd1;
    end else begin
        COLcounter <= COLcounter + 1'd1;
    end
    if ((COLcounter > 10'd655) && (COLcounter < 10'd752))
        Hstatus <= 0;
    else begin
        Hstatus <= 1;
    end
    if ((ROWcounter > 10'd489) && (ROWcounter < 10'd492))
        Vstatus <= 0;
    else begin
        Vstatus <= 1;
    end 
end
assign HSYNC = Hstatus;
assign VSYNC = Vstatus;
assign Video = (COLcounter < 10'd640) && (ROWcounter < 10'd480);
endmodule
