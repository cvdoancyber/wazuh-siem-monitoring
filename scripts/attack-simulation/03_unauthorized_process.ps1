# Kịch bản 3 — Tiến trình trái phép trên Windows Server 2022 (PowerShell, quyền Administrator).
# Đổi tên công cụ hợp lệ (cmd.exe) thành backdoor.exe và chạy từ thư mục không tin cậy.
# Sysmon ghi Event ID 1 (Process Create); kết quả mong đợi trên Wazuh: rule 100002 (level 14).
# Chỉ chạy trong lab cô lập.

copy C:\Windows\System32\cmd.exe C:\Users\Public\backdoor.exe
Start-Process C:\Users\Public\backdoor.exe
