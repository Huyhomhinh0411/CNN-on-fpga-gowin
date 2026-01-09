
################################################################################
# Clock Constraints for Gowin HDMI Example
################################################################################

# 1. Định nghĩa clock đầu vào là 27 MHz
#    Chu kỳ = 1 / 27 MHz = 37.037 ns
create_clock -name clkin_27 -period 37.037 [get_ports {clk}]

# 2. Định nghĩa clock được tạo ra bởi PLL là 128.25 MHz
#    Chu kỳ = 1 / 128.25 MHz = 7.797 ns
#    Lưu ý: "rpll_inst" là tên instance của module Gowin_rPLL trong thiết kế của bạn.
#    Nếu bạn đặt nó trong một module khác, bạn cần thêm đường dẫn, ví dụ: {u_my_module/rpll_inst/CLKOUT}
create_clock -name clkout_128 -period 7.797 [get_pins {u_pll /rpll_inst/CLKOUT}]

# 3. Khai báo hai clock trên là bất đồng bộ (asynchronous)
#    Điều này ngăn công cụ phân tích timing các đường đi không hợp lệ giữa chúng.
set_clock_groups -asynchronous -group [get_clocks {clkin_27}] -group [get_clocks {clkout_128}]

################################################################################