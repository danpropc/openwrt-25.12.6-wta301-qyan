# OpenWrt 25.12.6 Custom Firmware — TP-Link WTA301 (Qyan Edition · `ESMT F50D1G41LB`)

Firmware **OpenWrt 25.12.6** (Linux kernel `6.12.112`, `qualcommax/ipq50xx`) xây dựng lại từ đầu cho **TP-Link WTA301** (bản nhà mạng China Telecom `1.0.6`, nền tảng Qualcomm **IPQ5018 + QCN6122 + RTL8367S**, chip SPI-NAND **`ESMT / GigaDevice F50D1G41LB`** OOB 64 byte), tích hợp đầy đủ tính năng và cấu hình từ dự án **Xiaomi Mi Router 3G Qyan Edition** (`danpropc/openwrt-21.02.7-mi-router-3g-usbtether`).

---

## Thông tin mặc định sau khi nạp firmware (Cắm điện là chạy)

| Mục | Giá trị mặc định |
|---|---|
| **Wi-Fi (TỰ ĐỘNG BẬT 3 LỚP)** | **5GHz (Wi-Fi 6 HE80)**: **`Qyan`** (kênh `36`, non-DFS) • **2.4GHz (HT20)**: **`Qyan-2.4G`** (kênh `11`) |
| **Mật khẩu Wi-Fi (WPA2-AES)** | **`qyan1234`** *(mã vùng `VN`, tối ưu Apple iPhone/iPad & ath11k: tắt `disassoc_low_ack`, tắt IPv6 ULA trên LAN)* |
| **Trang quản trị (LuCI)** | **`http://192.168.30.1`** *(tránh trùng IP `192.168.1.1` của router nhà mạng)* |
| **Tài khoản đăng nhập** | `root` (mật khẩu mặc định bỏ trống hoặc đặt ngay lần đầu vào LuCI) |
| **Bố cục cổng mạng** | **Cổng 1 (`lan1`) = WAN (DHCP/NAT)** • **Các cổng còn lại (`lan2`–`lan5`) = LAN (`br-lan`, `192.168.30.1/24`)** |
| **Giao diện & Ngôn ngữ** | **Argon Theme (`v3.1.0`)** + **Tiếng Việt (`vi`)** + Bảng cảm biến nhiệt độ SoC/Wi-Fi |
| **Quản lý thiết bị & Tốc độ** | **Quản lý thiết bị → Thiết bị & Tốc độ mạng** (Qyan Speed Limiter dùng `nftables` gốc, theo MAC + thanh kéo chung) |
| **Chặn quảng cáo toàn mạng** | **Chặn quảng cáo → Quản lý chặn quảng cáo** (bật sẵn `reg_vn` *hostsVN*, `adguard`, `adaway`, `yoyo`, `disconnect`, ép DNS, tự cập nhật 04:00 sáng) |
| **Tối ưu mạng & QoS** | **TCP BBR + fq_codel**, **SQM QoS (Cake)**, **TTL=65 / HL=65** (`nftables` trên WAN), **nlbwmon**, **Watchcat**, **irqbalance**, **net-tune**, **wta301-wifi-guard**, **wta301-relay** |

---

## Điểm khác biệt cốt lõi so với bản `HeRockOne` build sẵn

1. **Tương thích hoàn toàn với lô chip SPI-NAND `ESMT F50D1G41LB` (`0xc8 0x11`, OOB 64B):**
   - [`patches/0001-dts-wta301-f50d1g41lb-ecc4.patch`](patches/0001-dts-wta301-f50d1g41lb-ecc4.patch): Đổi `nand-ecc-strength` từ `8` về `4` phù hợp OOB 64 byte.
   - [`patches/478-spi-qpic-snand-write-feature-value-before-exec.patch`](patches/478-spi-qpic-snand-write-feature-value-before-exec.patch): Vá lỗi `SET_FEATURE` off-by-one trong `drivers/spi/spi-qpic-snand.c` (`openwrt/openwrt#24708`, `Gameplayer-1-8/openwrt@5e0dda6ff1`).
   - [`patches/0191-clk-qcom-ipq-cmn-pll-keep-the-CMN-block-bus-clocks-enabled.patch`](patches/0191-clk-qcom-ipq-cmn-pll-keep-the-CMN-block-bus-clocks-enabled.patch): Giữ bus clock CMN PLL trên IPQ5018, chống treo SoC ngay sau probe.
2. **Bảo đảm 3 lớp Wi-Fi tự động bật ngay sau khi flash:**
   - **Lớp 1:** Cấu hình cứng trong `/etc/config/wireless` (khớp chính xác `platform/soc@0/c000000.wifi` & `b00a040.wifi`, `disabled '0'`).
   - **Lớp 2:** Script `/etc/uci-defaults/99-wta301-wireless` áp đặt `Qyan` / `Qyan-2.4G` / `qyan1234` / `VN` / `disabled=0`.
   - **Lớp 3:** `/etc/rc.local` chờ tối đa 35 giây cho driver `ath11k` probe xong `phy0` & `phy1`, kiểm tra `disabled=0` và gọi `/sbin/wifi reload`.
3. **Chế độ Router hoàn chỉnh với toàn bộ bộ công cụ Qyan từ Xiaomi Router 3G:**
   - Tách `lan1` làm WAN (NAT + firewall4), giữ nguyên hiệu chuẩn Wi-Fi từ phân vùng `mtd2` (`art`) của từng máy qua hotplug `12-wta301-caldata`.

---

## Hướng dẫn nạp firmware lên WTA301 (đã có U-Boot `p21c`)

1. Tải file từ mục **Releases**:
   - **Nạp lần đầu từ U-Boot `p21c`:** dùng **`wta301-op-25.12.6-qyan.bin`** (`17,170,432 B`, định dạng gọn TPIMG).
   - **Nâng cấp sau này từ LuCI OpenWrt:** dùng **`wta301-op-25.12.6-qyan-sysupgrade.bin`** (LuCI → Hệ thống → Sao lưu / Nạp firmware).
2. Vào U-Boot `p21c`:
   - Cắm dây LAN trực tiếp từ PC (IP tĩnh `192.168.1.2 / 255.255.255.0 / 192.168.1.1`) sang WTA301, tắt Wi-Fi PC.
   - Chạy `ping -t 192.168.1.1`, rút nguồn → giữ chặt **`Reset`** → cắm nguồn ~40–42 giây cho tới khi thấy `TTL=128` thì thả tay.
3. Nạp trực tiếp bằng PowerShell (khuyên dùng để tránh trình duyệt tự đổi sang `https://`):
   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\flash_uboot_curl.ps1 -ImagePath "wta301-op-25.12.6-qyan.bin"
   ```
4. Chờ ~60–90 giây:
   - Điện thoại/PC sẽ tự thấy Wi-Fi **`Qyan`** (5GHz) và **`Qyan-2.4G`** (2.4GHz), mật khẩu **`qyan1234`**.
   - Truy cập LuCI tại **`http://192.168.30.1`**.
   - Cắm dây mạng nhà mạng vào cổng **WAN (`lan1`)** để dùng ngay Adblock, Qyan Speed Limiter và SQM.
