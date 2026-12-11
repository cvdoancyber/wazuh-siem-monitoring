#!/bin/bash
# Kịch bản 4 — Tệp nhị phân đáng ngờ (chạy trên Ubuntu agent).
# /opt/wazuh-yara-test được FIM (syscheck) giám sát realtime; rule 100720/100721 kích hoạt
# Active Response yara_scan -> scripts/agent-ubuntu/yara_scan.sh -> rule 100723 (level 12).

# Tạo file mới  -> 100721 (New file added) rồi 100723 (YARA match)
echo 'WAZUH_YARA_TEST_STRING' | sudo tee /opt/wazuh-yara-test/test1.bin >/dev/null
# Sửa file      -> 100720 (File modified) rồi 100723 (YARA match)
echo 'MORE_DATA' | sudo tee -a /opt/wazuh-yara-test/test1.bin >/dev/null

ls /opt/wazuh-yara-test/
