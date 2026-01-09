module ai_core (
    input clk,
    input rst_n,
    input pixel_valid,          
    input [7:0] pixel_green,    // Dữ liệu về chậm 1 nhịp so với địa chỉ
    input [11:0] img_addr,      // Địa chỉ hiện tại
    output reg [2:0] class_id
);

    // =========================================================
    // 1. TẠO ĐỘ TRỄ ĐỂ ĐỒNG BỘ DỮ LIỆU (QUAN TRỌNG)
    // =========================================================
    reg [11:0] img_addr_d1;
    reg pixel_valid_d1;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            img_addr_d1 <= 0;
            pixel_valid_d1 <= 0;
        end else begin
            // Lưu lại địa chỉ và trạng thái valid của nhịp trước
            img_addr_d1 <= img_addr;
            pixel_valid_d1 <= pixel_valid;
        end
    end

    // =========================================================
    // 2. DOWNSAMPLER (Sử dụng tín hiệu đã Delay)
    // =========================================================
    // Bây giờ dùng img_addr_d1 thì sẽ khớp với pixel_green đang nhận được
    wire [5:0] y_coord = img_addr_d1[11:6];
    wire [5:0] x_coord = img_addr_d1[5:0]; 
    
    // Điều kiện lấy mẫu: 2 bit cuối của X và Y đều bằng 0
    wire sample_en = pixel_valid_d1 && (x_coord[1:0] == 2'b00) && (y_coord[1:0] == 2'b00);
    
    // Địa chỉ trọng số (0-255)
    wire [7:0] ai_addr = {y_coord[5:2], x_coord[5:2]}; 

    // =========================================================
    // 3. ROM TRỌNG SỐ
    // =========================================================
    wire signed [15:0] w0, w1, w2, w3, w4, w5;
    
    // Module weights_rom là tổ hợp (combinational), nên khi ai_addr thay đổi,
    // w0...w5 sẽ thay đổi ngay trong chu kỳ đó -> OK
    weights_rom rom_inst (
        .addr(ai_addr),
        .w0(w0), .w1(w1), .w2(w2), .w3(w3), .w4(w4), .w5(w5)
    );

    // =========================================================
    // 4. LƯU TRỮ BIAS (Giữ nguyên từ file bạn gửi)
    // =========================================================
    reg signed [31:0] bias_vals [0:5];

    initial begin
        // Đã lấy từ file của bạn
        bias_vals[0] = -1;

        bias_vals[1] = 0;

        bias_vals[2] = 0;

        bias_vals[3] = -4;

        bias_vals[4] = 0;

        bias_vals[5] = 1;
    end

    // =========================================================
    // 5. BỘ TÍNH TOÁN (MAC)
    // =========================================================
    reg signed [31:0] acc [0:5]; 
    integer i;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            for(i=0; i<6; i=i+1) acc[i] <= bias_vals[i]; 
            class_id <= 0;
        end else begin
            
            // --- A. RA QUYẾT ĐỊNH (Ở cuối khung hình) ---
            // Dùng img_addr_d1 để kiểm tra điểm cuối cùng (4095)
            if (pixel_valid_d1 && img_addr_d1 == 12'd4095) begin
                if (acc[0] >= acc[1] && acc[0] >= acc[2] && acc[0] >= acc[3] && acc[0] >= acc[4] && acc[0] >= acc[5])
                    class_id <= 3'd0;
                else if (acc[1] >= acc[0] && acc[1] >= acc[2] && acc[1] >= acc[3] && acc[1] >= acc[4] && acc[1] >= acc[5])
                    class_id <= 3'd1;
                else if (acc[2] >= acc[0] && acc[2] >= acc[1] && acc[2] >= acc[3] && acc[2] >= acc[4] && acc[2] >= acc[5])
                    class_id <= 3'd2;
                else if (acc[3] >= acc[0] && acc[3] >= acc[1] && acc[3] >= acc[2] && acc[3] >= acc[4] && acc[3] >= acc[5])
                    class_id <= 3'd3;
                else if (acc[4] >= acc[0] && acc[4] >= acc[1] && acc[4] >= acc[2] && acc[4] >= acc[3] && acc[4] >= acc[5])
                    class_id <= 3'd4;
                else 
                    class_id <= 3'd5;
            end 

            // --- B. TÍNH TOÁN & RESET (Dùng tín hiệu delay) ---
            
            // Khi img_addr_d1 == 0, nghĩa là pixel_green đang là dữ liệu của pixel 0.
            // Đây là lúc bắt đầu tính cho ảnh mới.
            if (pixel_valid_d1 && img_addr_d1 == 0) begin
                // Reset về Bias + cộng luôn pixel đầu tiên
                acc[0] <= bias_vals[0] + pixel_green * w0;
                acc[1] <= bias_vals[1] + pixel_green * w1;
                acc[2] <= bias_vals[2] + pixel_green * w2;
                acc[3] <= bias_vals[3] + pixel_green * w3;
                acc[4] <= bias_vals[4] + pixel_green * w4;
                acc[5] <= bias_vals[5] + pixel_green * w5;
            end 
            else if (sample_en) begin
                // Cộng dồn các pixel tiếp theo
                acc[0] <= acc[0] + pixel_green * w0;
                acc[1] <= acc[1] + pixel_green * w1;
                acc[2] <= acc[2] + pixel_green * w2;
                acc[3] <= acc[3] + pixel_green * w3;
                acc[4] <= acc[4] + pixel_green * w4;
                acc[5] <= acc[5] + pixel_green * w5;
            end
        end
    end

endmodule