#!/bin/bash
# Kịch bản 6 — Quét mạng và dò dịch vụ (chạy trên Kali Linux) vào WAN của pfSense.
# Kết quả mong đợi trên Wazuh: 100211 (level 12), 100210 (level 6), 100220 (level 5).
# Chỉ chạy trong lab cô lập.

nmap -sS -sV -O -Pn -T4 192.168.31.140
