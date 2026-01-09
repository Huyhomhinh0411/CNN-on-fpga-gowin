module fpga_top (
    input  wire resetn,     // Nút reset (active-low)
    input  wire clk,        // 27MHz
    input  wire button_in,  // Nút nhấn chọn ảnh (active-low)
    
    // Output cho 6 LEDs (Active-Low: 0 là Sáng)
    output wire [5:0] leds,
    
    output wire hdmi_clk_p,
    output wire hdmi_clk_n,
    output wire hdmi_tx0_p,
    output wire hdmi_tx0_n,
    output wire hdmi_tx1_p,
    output wire hdmi_tx1_n,
    output wire hdmi_tx2_p,
    output wire hdmi_tx2_n
);

// --- Tham số ---
localparam SCR_WIDTH    = 640;
localparam SCR_HEIGHT   = 480;
localparam IMG_WIDTH    = 64;
localparam IMG_HEIGHT   = 64;
localparam IMAGE_SIZE   = 4096; // 64*64
localparam NUM_IMAGES   = 6;

// Căn giữa ảnh
localparam H_OFFSET     = (SCR_WIDTH - IMG_WIDTH) / 2;
localparam V_OFFSET     = (SCR_HEIGHT - IMG_HEIGHT) / 2;
localparam RESP_LATENCY = 1;

// --- Tín hiệu ---
wire        rstn;
wire        pclk_x5;
wire        req_en, req_sof, req_sol;
wire [7:0]  resp_red, resp_green, resp_blue;
reg  [10:0] h_count;
reg  [10:0] v_count;

// Tín hiệu pROM
wire [14:0] prom_addr;        
wire [31:0] prom_data_out;    

// Tín hiệu nút nhấn
wire        button_posedge; 
reg  [2:0]  image_index;

// --- TÍN HIỆU AI ---
reg  [5:0]  leds_reg;       // Thanh ghi điều khiển LED
wire [2:0]  ai_class_id;    // Kết quả dự đoán từ AI (0-5)
wire [7:0]  ai_pixel_green; // Dữ liệu pixel xanh đưa vào AI

//-------------------------------------------------------------------
// 1. PLL - Tạo clock 5x cho HDMI Serial
//-------------------------------------------------------------------
Gowin_rPLL u_pll (
    .clkout        ( pclk_x5              ),
    .lock          ( rstn                 ),
    .reset         ( ~resetn              ),
    .clkin         ( clk                  )
);
// Giữ nguyên tham số PLL của bạn
defparam u_pll.rpll_inst.IDIV_SEL = 2;
defparam u_pll.rpll_inst.FBDIV_SEL = 37;
defparam u_pll.rpll_inst.ODIV_SEL = 4;

//-------------------------------------------------------------------
// 2. pROM - Bộ nhớ ảnh
//-------------------------------------------------------------------
Gowin_pROM u_prom_color (
    .dout(prom_data_out),
    .clk(clk),            // Dùng trực tiếp clk 27MHz
    .oce(1'b1),
    .ce(1'b1),
    .reset(~rstn),
    .ad(prom_addr)
);

//-------------------------------------------------------------------
// 3. Logic điều khiển chính
//-------------------------------------------------------------------

// 3A. Chống rung nút nhấn (Giữ nguyên)
reg  btn_in_meta1;
reg  btn_in_sync; 
always @(posedge clk) begin
    btn_in_meta1 <= button_in;
    btn_in_sync  <= btn_in_meta1; 
end

reg [19:0] debounce_cnt; 
reg        btn_state; 
always @(posedge clk or negedge rstn) begin
    if (!rstn) begin
        debounce_cnt <= 0;
        btn_state <= 1'b1; 
    end else begin
        if (btn_in_sync != btn_state) begin
            debounce_cnt <= debounce_cnt + 1;
            if (debounce_cnt == 20'hFFFFF) begin 
                btn_state <= btn_in_sync; 
                debounce_cnt <= 0;
            end
        end else begin
            debounce_cnt <= 0; 
        end
    end
end
reg  btn_state_dly; 
always @(posedge clk) begin
    btn_state_dly <= btn_state; 
end
assign button_posedge = (btn_state == 1'b1) && (btn_state_dly == 1'b0);

// 3B. Chọn ảnh (Giữ nguyên)
always @(posedge clk or negedge rstn) begin
    if (!rstn) begin
        image_index <= 0; 
    end else if (button_posedge) begin
        if (image_index == (NUM_IMAGES - 1)) image_index <= 0;
        else image_index <= image_index + 1;
    end
end

// 3C. Đếm Pixel HDMI (Giữ nguyên)
always @(posedge clk or negedge rstn) begin
    if (!rstn) begin
        h_count <= 0; v_count <= 0;
    end else begin
        if (req_sof) begin
            v_count <= 0; h_count <= 0;
        end else if (req_sol) begin
            v_count <= v_count + 1; h_count <= 0;
        end else if (req_en) begin
            h_count <= h_count + 1;
        end
    end
end

// 3D. Tính địa chỉ PROM
wire is_in_image_area = (h_count >= H_OFFSET) && (h_count < H_OFFSET + IMG_WIDTH) && 
                        (v_count >= V_OFFSET) && (v_count < V_OFFSET + IMG_HEIGHT);

wire [11:0] local_addr = (v_count - V_OFFSET) * IMG_WIDTH + (h_count - H_OFFSET);
wire [14:0] base_addr = image_index * IMAGE_SIZE;
assign prom_addr = base_addr + local_addr;

// 3E. Gán màu HDMI
assign resp_red   = is_in_image_area ? prom_data_out[31:24] : 8'd0;
assign resp_green = is_in_image_area ? prom_data_out[23:16] : 8'd0;
assign resp_blue  = is_in_image_area ? prom_data_out[15:8]  : 8'd0;

// =========================================================================
// PHẦN SỬA ĐỔI QUAN TRỌNG: TÍCH HỢP AI & ĐIỀU KHIỂN LED
// =========================================================================

// 1. Trích xuất dữ liệu cho AI (Kênh Green)
assign ai_pixel_green = prom_data_out[23:16];

// 2. Gọi Module AI
// LƯU Ý: Phải đảm bảo module ai_core có cổng output là "class_id"
ai_core u_ai_brain (
    .clk(clk),                    // Dùng chung clock 27MHz
    .rst_n(rstn),
    .pixel_valid(is_in_image_area), 
    .pixel_green(ai_pixel_green),
    .img_addr(local_addr),        // Địa chỉ pixel cục bộ (0-4095)
    .class_id(ai_class_id)        // Nhận kết quả: 0, 1, 2, 3, 4, 5
);

// 3. Logic LED hiển thị số ngón tay
// Board của bạn LED Active Low (0 = Sáng, 1 = Tắt)
always @(*) begin
    case (ai_class_id)
        3'd0: leds_reg = 6'b111111; // 0 ngón: Tắt hết (hoặc sáng 1 đèn tùy ý)
        3'd1: leds_reg = 6'b111110; // 1 ngón: Sáng LED1 (bit 0 = 0)
        3'd2: leds_reg = 6'b111100; // 2 ngón: Sáng LED1, LED2
        3'd3: leds_reg = 6'b111000; // 3 ngón
        3'd4: leds_reg = 6'b110000; // 4 ngón
        3'd5: leds_reg = 6'b100000; // 5 ngón: Sáng 5 đèn
        default: leds_reg = 6'b111111;
    endcase
end

assign leds = leds_reg;

//-------------------------------------------------------------------
// 4. HDMI TX Controller
//-------------------------------------------------------------------
hdmi_tx_top #(
    .RESP_LATENCY(RESP_LATENCY)
) u_hdmi_tx_top (
    .rstn(rstn), .clk(clk), .req_en(req_en), .req_sof(req_sof), .req_eof(),
    .req_sol(req_sol), .req_eol(), .resp_red(resp_red), .resp_green(resp_green),
    .resp_blue(resp_blue), .pclk_x5(pclk_x5), .hdmi_clk_p(hdmi_clk_p),
    .hdmi_clk_n(hdmi_clk_n), .hdmi_tx0_p(hdmi_tx0_p), .hdmi_tx0_n(hdmi_tx0_n),
    .hdmi_tx1_p(hdmi_tx1_p), .hdmi_tx1_n(hdmi_tx1_n), .hdmi_tx2_p(hdmi_tx2_p),
    .hdmi_tx2_n(hdmi_tx2_n)
);

endmodule