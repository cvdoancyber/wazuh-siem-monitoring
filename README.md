# Wazuh SIEM Monitoring

Đồ án tốt nghiệp cử nhân ngành An toàn thông tin tại Đại học ITMO (2026): **Phát triển hệ thống giám sát an toàn thông tin SIEM sử dụng nền tảng Wazuh** (*Разработка системы мониторинга информационной безопасности SIEM-системы с использованием платформы Wazuh*).

Hệ thống thu thập log từ endpoint Windows/Linux, web server và firewall, phát hiện sáu kịch bản tấn công bằng custom decoder/rule có mapping MITRE ATT&CK, rồi tự động đẩy alert sang Slack và DFIR-IRIS.

> Tài liệu viết bằng tiếng Việt, thuật ngữ chuyên ngành được giữ nguyên tiếng Anh (SIEM, agent, rule, decoder, alert, FIM, Active Response...).

**Báo cáo đầy đủ:** [docs/BAO_CAO_DO_AN.md](docs/BAO_CAO_DO_AN.md) · bản Word: [docs/BAO_CAO_DO_AN.docx](docs/BAO_CAO_DO_AN.docx)

## Điểm chính

- **Lab ba vùng mạng WAN/LAN/DMZ** trên VirtualBox: pfSense + Suricata, Windows Server 2022, Ubuntu 22.04, Debian 13 + DVWA, Kali Linux; Wazuh 4.14 dạng all-in-one trên máy vật lý Ubuntu 24.04.
- **Nguồn telemetry:** Windows Event Log, Sysmon, PowerShell log, auditd, auth.log, syslog, Apache access log, filterlog và cảnh báo Suricata của pfSense, FIM, YARA.
- **Custom detection:** decoder riêng và 8 file rule theo kịch bản, mapping MITRE ATT&CK.
- **Tự động hóa:** chuỗi FIM → Active Response → YARA; phát hiện tiến trình ẩn (libprocesshider, `LD_PRELOAD`) bằng script kiểm tra định kỳ.
- **Thông báo và quản lý sự cố:** alert từ level 7 trở lên được gửi sang Slack (realtime) và DFIR-IRIS (alert/case).
- **Kết quả:** 6/6 kịch bản được phát hiện, hiển thị trên Dashboard và thông báo đầy đủ qua Slack và DFIR-IRIS.

## Kiến trúc

```mermaid
flowchart LR
  subgraph SRC["Nguồn sự kiện"]
    W["Windows Server 2022<br/>Wazuh Agent · Sysmon · FIM"]
    U["Ubuntu 22.04<br/>Wazuh Agent · auditd · FIM · YARA"]
    D["Debian 13 + DVWA (DMZ)<br/>Wazuh Agent · Apache log · FIM"]
    P["pfSense + Suricata<br/>filterlog · Suricata alert"]
  end
  W -- "1514/TCP, AES" --> M
  U -- "1514/TCP, AES" --> M
  D -- "1514/TCP, AES" --> M
  P -- "syslog 514/UDP" --> M
  M["Wazuh Manager<br/>decode · normalize · rule · correlation"] -- "Filebeat 9200/TLS" --> I["Wazuh Indexer<br/>wazuh-alerts-*"]
  I --> DB["Wazuh Dashboard<br/>HTTPS 443"]
  M -- "integration slack, level ≥ 7" --> S["Slack<br/>Incoming Webhook"]
  M -- "custom-wazuh_iris.py, level ≥ 7" --> IR["DFIR-IRIS<br/>alert / case"]
```

## Mô hình lab

![Sơ đồ lab SIEM trên nền tảng Wazuh](images/diagrams/lab-topology.png)

*Sơ đồ gốc trong đồ án (nhãn tiếng Nga: ВС = WAN, ЛС = LAN, ДМЗ = DMZ, КЦФ = FIM). File nguồn: [diagrams/lab-topology.drawio](diagrams/lab-topology.drawio).*

| Node | Vùng mạng | IP | Vai trò |
|---|---|---|---|
| Wazuh Server (Manager, Indexer, Dashboard) + DFIR-IRIS | Mạng ngoài / quản trị | 192.168.31.231 | Trung tâm SIEM, Ubuntu 24.04 |
| pfSense CE + Suricata | WAN / LAN / DMZ | 192.168.31.140 · 192.168.10.1 · 192.168.20.1 | Router, firewall, NAT, IDS, nguồn syslog |
| Windows Server 2022 (agent `WIN`) | LAN | 192.168.10.10 | Endpoint: Event Log, Sysmon, FIM |
| Ubuntu 22.04 (agent `UBU`) | LAN | 192.168.10.20 | Endpoint: auditd, auth.log, FIM, YARA |
| Debian 13 + DVWA (agent `debian-server`) | DMZ | 192.168.20.10 | Web server công khai |
| Kali Linux | WAN | 192.168.31.216 | Máy tấn công |

## Kết quả thực nghiệm

| # | Kịch bản | Nguồn dữ liệu | Rule (level) | MITRE ATT&CK | Dashboard / Slack / IRIS |
|---|---|---|---|---|---|
| 1 | SSH brute-force (Hydra) | `auth.log` trên Ubuntu | 100200 (12), 100201 (14) | T1110 | Có / Có / Có |
| 2 | SQL injection vào DVWA | Apache access log | 100711 (12) | T1190 | Có / Có / Có |
| 3 | Tiến trình trái phép (`backdoor.exe`) | Sysmon, Windows Event Log | 100002 (14) | T1059.003 | Có / Có / Có |
| 4 | Tệp nhị phân đáng ngờ | FIM + Active Response + YARA | 100721 (7), 100720 (7), 100723 (12) | T1204 | Có / Có / Có |
| 5 | Tiến trình ẩn / rootkit (libprocesshider) | Script kiểm tra `/proc` và `ps` | 100832 (12), 100833 (13) | T1014, T1574.006 | Có / Có / Có |
| 6 | Quét mạng (Nmap) | Suricata + filterlog pfSense | 100211 (12), 100210 (6), 100220 (5) | T1046 | Có / Có / Có |

| Wazuh Dashboard — quét mạng | Slack — tiến trình ẩn | DFIR-IRIS — YARA |
|---|---|---|
| ![Alert quét mạng trên Wazuh Dashboard](images/scenarios/06-network-scan/wazuh-dashboard-alerts.png) | ![Thông báo Slack về tiến trình ẩn](images/scenarios/05-hidden-process/slack-100833-100832.png) | ![Alert YARA trong DFIR-IRIS](images/scenarios/04-suspicious-binary/dfir-iris-100723-100721.png) |

Ảnh đầy đủ của từng kịch bản nằm trong [images/scenarios/](images/scenarios/).

## Cấu trúc repo

```text
wazuh-siem-monitoring/
├── docs/
│   ├── BAO_CAO_DO_AN.md          # báo cáo đầy đủ (Markdown)
│   └── BAO_CAO_DO_AN.docx        # báo cáo đầy đủ (Word)
├── configs/
│   ├── wazuh-manager/            # ossec.conf, local_decoder.xml, 8 file rule
│   ├── agents/                   # ossec.conf của Windows, Ubuntu, Debian DVWA
│   ├── dfir-iris/.env.example    # mẫu cấu hình iris-web (Docker)
│   └── network/                  # IP tĩnh của Ubuntu và Debian
├── scripts/
│   ├── agent-ubuntu/             # yara_scan.sh, check_hidden_*.sh
│   └── attack-simulation/        # lệnh của 6 kịch bản tấn công
├── diagrams/                     # sơ đồ gốc dạng draw.io
└── images/
    ├── diagrams/                 # sơ đồ lab, kiến trúc, thiết kế ban đầu
    ├── setup/                    # ảnh cài đặt Wazuh, agent, pfSense
    └── scenarios/                # ảnh thực nghiệm theo từng kịch bản
```

## Triển khai lại

1. Cài Wazuh 4.14 all-in-one (Manager, Indexer, Dashboard) trên Ubuntu 24.04; cài agent lên Windows Server 2022, Ubuntu 22.04 và Debian.
2. Chép decoder và rule trong [configs/wazuh-manager/](configs/wazuh-manager/) vào `/var/ossec/etc/`, cập nhật `ossec.conf` của manager và từng agent theo [configs/](configs/), rồi restart dịch vụ.
3. Cài Sysmon trên Windows; `auditd`, `yara`, `jq` trên Ubuntu; đặt các script trong [scripts/agent-ubuntu/](scripts/agent-ubuntu/) vào đúng vị trí.
4. Dựng DFIR-IRIS bằng Docker, tạo API key; tạo Slack Incoming Webhook; điền hai giá trị này vào khối `<integration>`.
5. Bật remote syslog trên pfSense về `192.168.31.231:514/UDP`, sau đó chạy các kịch bản trong [scripts/attack-simulation/](scripts/attack-simulation/).

Chi tiết từng file: [configs/README.md](configs/README.md) và [scripts/README.md](scripts/README.md).

## Lưu ý an toàn

Các script trong `scripts/attack-simulation/` mô phỏng tấn công thật (brute-force, SQL injection, che giấu tiến trình). Chỉ chạy trong lab cô lập mà bạn sở hữu. API key, webhook URL và mật khẩu trong cấu hình đã được thay bằng placeholder.

## Thông tin đồ án

- **Sinh viên:** Chu Van Doan — lớp N3447, Khoa An toàn công nghệ thông tin (ФБИТ), Đại học ITMO
- **Ngành:** 10.03.01 Information Security
- **Người hướng dẫn:** Канжелев Ю. А., к.т.н., доцент
- **Năm:** 2026
