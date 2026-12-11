# Scripts

## agent-ubuntu/

Các script chạy trên Ubuntu agent (`UBU`, 192.168.10.20).

| Script | Vị trí cài đặt | Gọi bởi | Chức năng |
|---|---|---|---|
| `yara_scan.sh` | `/var/ossec/active-response/bin/yara_scan.sh` | Active Response `yara_scan` khi rule 100720/100721 kích hoạt | Đọc alert JSON từ stdin, quét file bằng YARA, ghi `wazuh-yara: INFO - Scan result: ...` vào `active-responses.log` |
| `check_hidden_process_only.sh` | `/usr/local/bin/` | `localfile` dạng `full_command`, 30 giây/lần | So sánh `/proc/<PID>` với `ps`, in `WAZUH-PROC: ...` khi tiến trình bị ẩn |
| `check_hidden_technique_only.sh` | `/usr/local/bin/` | `localfile` dạng `full_command`, 30 giây/lần | Tìm `libprocesshider` trong `/etc/ld.so.preload` và trên đĩa, in `WAZUH-PROC-SUSPICIOUS: ...` |

```bash
sudo install -m 750 -o root -g wazuh agent-ubuntu/yara_scan.sh /var/ossec/active-response/bin/
sudo install -m 755 agent-ubuntu/check_hidden_process_only.sh agent-ubuntu/check_hidden_technique_only.sh /usr/local/bin/
```

`yara_scan.sh` cần `yara`, `jq` và file rule `/usr/local/bin/test_wazuh.yar`; log debug ghi ở `/tmp/yara_scan_debug.log`.

## attack-simulation/

Lệnh của sáu kịch bản thực nghiệm (xem mục 5 trong [báo cáo](../docs/BAO_CAO_DO_AN.md)).

| File | Chạy trên | Kịch bản | Rule mong đợi |
|---|---|---|---|
| `01_ssh_bruteforce.sh` | Kali Linux | SSH brute-force bằng Hydra | 100200, 100201 |
| `02_dvwa_sqli.sh` | Kali Linux | SQL injection vào DVWA bằng curl | 100711 |
| `03_unauthorized_process.ps1` | Windows Server 2022 | Chạy `cmd.exe` đổi tên thành `backdoor.exe` | 100002 |
| `04_yara_test_file.sh` | Ubuntu | Tạo và sửa `test1.bin` trong thư mục FIM | 100721, 100720, 100723 |
| `run_hidden_test.sh` | Ubuntu | Khởi chạy tiến trình `evil_script.py` bị ẩn bởi libprocesshider | 100832, 100833 |
| `05_verify_hidden_process.sh` | Ubuntu | Kiểm tra `/proc` và `ps`, chạy thủ công hai script kiểm tra | 100832, 100833 |
| `06_nmap_scan.sh` | Kali Linux | Quét mạng và dò dịch vụ bằng Nmap | 100211, 100210, 100220 |

> Chỉ chạy trong lab cô lập mà bạn sở hữu. Kịch bản 5 cần nạp `libprocesshider` qua `/etc/ld.so.preload` trước khi chạy `run_hidden_test.sh`; sau khi thử nghiệm, gỡ dòng đó khỏi `/etc/ld.so.preload` và xóa thư viện.
