#!/bin/bash
# Kịch bản 5 — Kiểm tra tiến trình ẩn sau khi chạy run_hidden_test.sh (trên Ubuntu agent).
# Điều kiện: libprocesshider đã được nạp qua /etc/ld.so.preload.
# Kết quả mong đợi trên Wazuh: rule 100832 (level 12) và 100833 (level 13).
# Chỉ chạy trong lab cô lập.

PID=$(cat /tmp/hidden_malware_pid.txt)
echo "PID=$PID"

# Tiến trình vẫn tồn tại trong /proc ...
[ -d /proc/$PID ] && echo "OK: /proc/$PID exists" || echo "FAIL: /proc/$PID missing"
# ... nhưng ps không hiển thị
ps -p $PID -o pid,ppid,user,comm,args

# Chạy thủ công hai script kiểm tra mà Wazuh agent gọi định kỳ (30 giây/lần)
sudo /usr/local/bin/check_hidden_process_only.sh
sudo /usr/local/bin/check_hidden_technique_only.sh

# Dọn dẹp sau khi thử nghiệm:
#   sudo pkill -f evil_script.py
#   sudo rm -f /tmp/hidden_malware_pid.txt /tmp/evil_script.py
