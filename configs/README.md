# Cấu hình

Các file cấu hình được dùng trong lab của đồ án. Secret thật (API key DFIR-IRIS, Slack webhook, mật khẩu iris-web) đã được thay bằng placeholder — cần điền lại trước khi dùng.

| File trong repo | Vị trí trên hệ thống | Mô tả |
|---|---|---|
| `wazuh-manager/ossec.conf` | `/var/ossec/etc/ossec.conf` (manager) | Remote 1514/TCP và syslog 514/UDP, Active Response `yara_scan`, integration Slack và DFIR-IRIS |
| `wazuh-manager/decoders/local_decoder.xml` | `/var/ossec/etc/decoders/local_decoder.xml` | Decoder cho Apache log của DVWA, kết quả YARA, đầu ra lệnh kiểm tra tiến trình, log Nmap dạng JSON |
| `wazuh-manager/rules/0101-dvwa_rules.xml` | `/var/ossec/etc/rules/` | 100710–100711: SQL injection vào DVWA |
| `wazuh-manager/rules/0102-yara_rules.xml` | `/var/ossec/etc/rules/` | 100720–100723: FIM và kết quả YARA |
| `wazuh-manager/rules/0103-nmap_rules.xml` | `/var/ossec/etc/rules/` | 100120–100122: kết quả quét Nmap dạng JSON |
| `wazuh-manager/rules/0104-process_rules.xml` | `/var/ossec/etc/rules/` | 100130–100137: tiến trình đáng ngờ trên Linux |
| `wazuh-manager/rules/0105-suricata-pfsense_rules.xml` | `/var/ossec/etc/rules/` | 100210–100211: cảnh báo Suricata từ pfSense |
| `wazuh-manager/rules/0106-ssh_bruteforce_rules.xml` | `/var/ossec/etc/rules/` | 100200–100201: SSH brute-force |
| `wazuh-manager/rules/0107-pfsense-portscan_rules.xml` | `/var/ossec/etc/rules/` | 100220–100221: quét cổng theo filterlog |
| `wazuh-manager/rules/0108-hidden-rootkit_rules.xml` | `/var/ossec/etc/rules/` | 100830–100835: rootkit, tiến trình ẩn |
| `agents/windows-server-2022/ossec.conf` | `C:\Program Files (x86)\ossec-agent\ossec.conf` | Agent `WIN`: Event Log, Sysmon, PowerShell log, FIM, registry |
| `agents/ubuntu-22.04/ossec.conf` | `/var/ossec/etc/ossec.conf` (agent) | Agent `UBU`: auth.log, auditd, FIM, YARA, script kiểm tra tiến trình ẩn |
| `agents/debian13-dvwa/ossec.conf` | `/var/ossec/etc/ossec.conf` (agent) | Agent `debian-server`: Apache access/error log, journald, auth.log |
| `dfir-iris/.env.example` | `iris-web/.env` | Cấu hình iris-web chạy bằng Docker, HTTPS cổng 8444 |
| `network/ubuntu-netplan.yaml` | `/etc/netplan/` | IP tĩnh 192.168.10.20, gateway pfSense LAN |
| `network/debian-interfaces` | `/etc/network/interfaces` | IP tĩnh 192.168.20.10, gateway pfSense DMZ |

## Wazuh Manager

```bash
sudo cp wazuh-manager/decoders/local_decoder.xml /var/ossec/etc/decoders/
sudo cp wazuh-manager/rules/*.xml /var/ossec/etc/rules/
sudo chown wazuh:wazuh /var/ossec/etc/decoders/local_decoder.xml /var/ossec/etc/rules/*.xml
sudo /var/ossec/bin/wazuh-analysisd -t      # kiểm tra cấu hình và ruleset
sudo systemctl restart wazuh-manager
```

Trong `ossec.conf`, thay hai placeholder ở cuối file:

- `<api_key>YOUR_DFIR_IRIS_API_KEY</api_key>` — API key của tài khoản DFIR-IRIS;
- `<hook_url>YOUR_SLACK_WEBHOOK_URL</hook_url>` — Slack Incoming Webhook URL (dạng `https://hooks.slack.com/services/...`).

Rule mới có thể kiểm thử trước bằng **Server management → Ruleset Test** trên Dashboard hoặc `/var/ossec/bin/wazuh-logtest`.

## Agent

- **Windows Server 2022:** cài Sysmon trước, sau đó áp dụng `ossec.conf` và chạy `Restart-Service -Name wazuh`.
- **Ubuntu 22.04:** cài `auditd`, `yara`, `jq`; tạo thư mục `/opt/wazuh-yara-test`; đặt script theo [scripts/README.md](../scripts/README.md); chạy `sudo systemctl restart wazuh-agent`.
- **Debian 13 + DVWA:** áp dụng `ossec.conf`, chạy `sudo systemctl restart wazuh-agent`.

## pfSense

- **Remote syslog:** Status → System Logs → Settings → Remote Logging, server `192.168.31.231:514`, gửi Firewall Events và System Events.
- **Port forwarding trong thực nghiệm:** WAN:8080 → DVWA (192.168.20.10), WAN:2222 → SSH của Ubuntu (192.168.10.20).
- **Suricata** chạy trên pfSense; cảnh báo (ví dụ `ET SCAN NMAP OS Detection Probe`) được gửi về Wazuh qua kênh syslog trên.

## DFIR-IRIS

```bash
cp .env.example iris-web/.env      # sửa toàn bộ giá trị change_me
cd iris-web && docker compose up -d
```

Giao diện và API chạy ở `https://<host>:8444`; manager gửi alert tới `https://127.0.0.1:8444/alerts/add`.

## Thành phần được tham chiếu nhưng không có trong repo

Tài liệu đồ án không lưu kèm các file sau, cần chuẩn bị riêng khi dựng lại lab:

- decoder `pfsense-suricata` cho log Suricata do pfSense gửi qua syslog (rule 100210 dùng `decoded_as`);
- rule Windows 100001–100002 (rule 100002 đã kích hoạt trong kịch bản 3);
- script tích hợp `custom-wazuh_iris.py` trong `/var/ossec/integrations/`;
- file rule YARA `/usr/local/bin/test_wazuh.yar` (rule `test_wazuh_yara`).
