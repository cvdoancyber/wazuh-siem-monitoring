# Phát triển hệ thống giám sát an toàn thông tin SIEM sử dụng nền tảng Wazuh

**Báo cáo đồ án tốt nghiệp (ВКР) — Đại học ITMO, 2026**

| Mục | Nội dung |
|---|---|
| Đề tài (bản gốc) | Разработка системы мониторинга информационной безопасности SIEM-системы с использованием платформы Wazuh |
| Đề tài (tiếng Việt) | Phát triển hệ thống giám sát an toàn thông tin SIEM sử dụng nền tảng Wazuh |
| Sinh viên | Chu Van Doan (Чу Ван Доан), lớp N3447 |
| Trường / khoa | Đại học ITMO, Saint Petersburg — Khoa An toàn công nghệ thông tin (ФБИТ) |
| Ngành / chương trình | 10.03.01 Information Security — chương trình «Технологии защиты информации» |
| Bậc đào tạo | Cử nhân (Bachelor) |
| Người hướng dẫn | Канжелев Ю. А., к.т.н., доцент |
| Hoàn thành | 05/2026 |

> Báo cáo viết bằng tiếng Việt; thuật ngữ chuyên ngành được giữ nguyên tiếng Anh (SIEM, agent, rule, decoder, alert, FIM, Active Response...).

## Tóm tắt

Đồ án xây dựng một hệ thống SIEM mã nguồn mở trên nền tảng Wazuh 4.14 cho hạ tầng mô phỏng của một tổ chức quy mô nhỏ. Lab được dựng trong VirtualBox theo mô hình ba vùng mạng WAN/LAN/DMZ, gồm pfSense tích hợp IDS Suricata, hai endpoint Windows Server 2022 và Ubuntu 22.04, web server Debian chạy DVWA và máy tấn công Kali Linux.

Wazuh thu thập log từ Sysmon và Windows Event Log, auditd/auth.log/syslog, Apache access log, filterlog và cảnh báo Suricata của pfSense, kết hợp File Integrity Monitoring (FIM) và quét YARA qua Active Response. Bộ decoder và custom rule được viết riêng cho từng kịch bản; mọi alert từ level 7 trở lên được đẩy tự động sang Slack để thông báo realtime và sang DFIR-IRIS để quản lý sự cố.

Sáu kịch bản tấn công đã được thực nghiệm: SSH brute-force, SQL injection, tiến trình trái phép, tệp nhị phân đáng ngờ, tiến trình ẩn/rootkit và quét mạng bằng Nmap. Cả sáu đều được phát hiện, hiển thị trên Wazuh Dashboard kèm mapping MITRE ATT&CK và được gửi thành công qua cả Slack lẫn DFIR-IRIS. Kết quả cho thấy giải pháp phù hợp cho giám sát và ứng phó ban đầu ở tổ chức vừa và nhỏ, lab đào tạo và các dự án triển khai thử nghiệm.

**Từ khóa:** SIEM, Wazuh, SOC, HIDS, FIM, YARA, Suricata, pfSense, DFIR-IRIS, Slack, MITRE ATT&CK.

## Mục lục

- [Tóm tắt](#tóm-tắt)
- [1. Giới thiệu](#1-giới-thiệu)
  - [1.1 Tính cấp thiết](#11-tính-cấp-thiết)
  - [1.2 Mục tiêu và nhiệm vụ](#12-mục-tiêu-và-nhiệm-vụ)
  - [1.3 Phạm vi và dữ liệu đầu vào](#13-phạm-vi-và-dữ-liệu-đầu-vào)
- [2. Cơ sở lý thuyết](#2-cơ-sở-lý-thuyết)
  - [2.1 Giám sát an toàn thông tin](#21-giám-sát-an-toàn-thông-tin)
  - [2.2 Nền tảng SIEM](#22-nền-tảng-siem)
  - [2.3 Quan hệ giữa SIEM, SOC, HIDS, NIDS và XDR](#23-quan-hệ-giữa-siem-soc-hids-nids-và-xdr)
  - [2.4 Một số giải pháp SIEM tiêu biểu](#24-một-số-giải-pháp-siem-tiêu-biểu)
  - [2.5 Giải pháp thương mại và mã nguồn mở](#25-giải-pháp-thương-mại-và-mã-nguồn-mở)
  - [2.6 So sánh Wazuh và ELK Stack](#26-so-sánh-wazuh-và-elk-stack)
  - [2.7 Lý do chọn Wazuh](#27-lý-do-chọn-wazuh)
- [3. Thiết kế hệ thống](#3-thiết-kế-hệ-thống)
  - [3.1 Mô hình lab và sơ đồ mạng](#31-mô-hình-lab-và-sơ-đồ-mạng)
  - [3.2 Yêu cầu chức năng](#32-yêu-cầu-chức-năng)
  - [3.3 Kiến trúc tổng thể](#33-kiến-trúc-tổng-thể)
  - [3.4 Các thành phần của Wazuh](#34-các-thành-phần-của-wazuh)
  - [3.5 Nguyên lý hoạt động và các cổng giao tiếp](#35-nguyên-lý-hoạt-động-và-các-cổng-giao-tiếp)
- [4. Triển khai](#4-triển-khai)
  - [4.1 Cài đặt Wazuh Server](#41-cài-đặt-wazuh-server)
  - [4.2 Cài đặt Wazuh Agent](#42-cài-đặt-wazuh-agent)
  - [4.3 Thu thập log trên từng nguồn](#43-thu-thập-log-trên-từng-nguồn)
  - [4.4 Bộ decoder và rule tùy chỉnh](#44-bộ-decoder-và-rule-tùy-chỉnh)
  - [4.5 Phân cấp mức cảnh báo](#45-phân-cấp-mức-cảnh-báo)
  - [4.6 Chuỗi FIM → Active Response → YARA](#46-chuỗi-fim--active-response--yara)
  - [4.7 Phát hiện tiến trình ẩn](#47-phát-hiện-tiến-trình-ẩn)
  - [4.8 Tích hợp DFIR-IRIS và Slack](#48-tích-hợp-dfir-iris-và-slack)
- [5. Thực nghiệm và kết quả](#5-thực-nghiệm-và-kết-quả)
  - [5.1 Kịch bản 1 — SSH brute-force](#51-kịch-bản-1--ssh-brute-force)
  - [5.2 Kịch bản 2 — SQL injection vào DVWA](#52-kịch-bản-2--sql-injection-vào-dvwa)
  - [5.3 Kịch bản 3 — Tiến trình trái phép trên Windows](#53-kịch-bản-3--tiến-trình-trái-phép-trên-windows)
  - [5.4 Kịch bản 4 — Tệp nhị phân đáng ngờ (FIM + YARA)](#54-kịch-bản-4--tệp-nhị-phân-đáng-ngờ-fim--yara)
  - [5.5 Kịch bản 5 — Tiến trình ẩn / rootkit](#55-kịch-bản-5--tiến-trình-ẩn--rootkit)
  - [5.6 Kịch bản 6 — Quét mạng](#56-kịch-bản-6--quét-mạng)
  - [5.7 Thông báo tự động qua Slack và DFIR-IRIS](#57-thông-báo-tự-động-qua-slack-và-dfir-iris)
  - [5.8 Tổng hợp kết quả](#58-tổng-hợp-kết-quả)
- [6. Đánh giá](#6-đánh-giá)
  - [6.1 So sánh với các nền tảng SIEM khác](#61-so-sánh-với-các-nền-tảng-siem-khác)
  - [6.2 Ưu điểm](#62-ưu-điểm)
  - [6.3 Hạn chế và hướng cải tiến](#63-hạn-chế-và-hướng-cải-tiến)
- [7. Kết luận](#7-kết-luận)
- [Phụ lục A. Cấu trúc repo và vị trí triển khai](#phụ-lục-a-cấu-trúc-repo-và-vị-trí-triển-khai)
- [Phụ lục B. MITRE ATT&CK được phát hiện](#phụ-lục-b-mitre-attck-được-phát-hiện)
- [Tài liệu tham khảo](#tài-liệu-tham-khảo)

## 1. Giới thiệu

### 1.1 Tính cấp thiết

Ngay cả hạ tầng của một doanh nghiệp nhỏ cũng gồm nhiều thành phần không đồng nhất: server, máy trạm, thiết bị mạng, ứng dụng web và các dịch vụ đi kèm. Mỗi thành phần liên tục sinh ra sự kiện bảo mật; với khối lượng đó, đọc và phân tích log thủ công gần như không thể đáp ứng kịp thời.

Hệ thống SIEM (Security Information and Event Management) giải quyết bài toán này bằng cách thu thập tập trung, chuẩn hóa (normalization) và phân tích tương quan (correlation) log từ nhiều nguồn để phát hiện bất thường và sự cố tiềm ẩn. Khác với các cơ chế bảo vệ đơn lẻ, SIEM cho tầm nhìn tổng thể về hạ tầng và giúp rút ngắn đáng kể thời gian phát hiện mối đe dọa (MTTD — Mean Time to Detect).

Các công trình về xây dựng SOC, correlation sự kiện, tự động hóa ứng phó và tích hợp threat intelligence khá phong phú, nhưng vẫn thiếu các giải pháp thực tiễn cho môi trường nguồn lực hạn chế — tổ chức nhỏ và lab đào tạo, nơi nền tảng thương mại không hiệu quả về chi phí. Số liệu ở Hình 1 cũng cho thấy áp lực giám sát chưa giảm: số sự cố an toàn thông tin (ATTT) được xác nhận dao động từ 5.772 đến 11.205 sự cố mỗi quý trong giai đoạn 2022–2025, và quý IV/2025 vẫn ở mức 10.248.

![Số sự cố ATTT được xác nhận theo quý 2022–2025](../images/diagrams/incidents-2022-2025.png)

*Hình 1. Số sự cố ATTT được xác nhận theo quý, 2022–2025 (biểu đồ trong slide bảo vệ; nguồn số liệu ghi trên slide: «Кибератаки на российские компании в 2025 году»).*

### 1.2 Mục tiêu và nhiệm vụ

**Mục tiêu:** nâng cao hiệu quả phát hiện và ứng phó các mối đe dọa an ninh mạng nhờ phân tích log sự kiện và tự động hóa xử lý sự cố, thông qua việc phát triển hệ thống giám sát ATTT lớp SIEM trên nền tảng Wazuh.

**Nhiệm vụ:**

1. Phân tích hiện trạng nghiên cứu trong lĩnh vực giám sát ATTT và vai trò của các công cụ SIEM.
2. Phát triển hệ thống giám sát ATTT lớp SIEM sử dụng nền tảng Wazuh.
3. Thực nghiệm kiểm chứng khả năng hoạt động và đánh giá hiệu quả của giải pháp.

### 1.3 Phạm vi và dữ liệu đầu vào

Đối tượng giám sát là hạ tầng mô phỏng một tổ chức nhỏ có dịch vụ công khai, máy trạm nội bộ và phân hệ giám sát ATTT riêng. Dữ liệu đầu vào theo nhiệm vụ đồ án gồm:

- Sysmon và Windows Security Event Log trên Windows Server 2022;
- auditd, auth.log, syslog trên Ubuntu 22.04;
- Apache access log của ứng dụng web cố ý có lỗ hổng DVWA (Damn Vulnerable Web Application) trên Debian;
- cảnh báo của Suricata và log pfSense (filterlog, syslog);
- kết quả FIM của Wazuh và kết quả quét YARA;
- alert và sự kiện tương quan của Wazuh, hiển thị trên Wazuh Dashboard;
- thông báo gửi qua kênh nhắn tin (Slack) và nền tảng ứng phó sự cố (DFIR-IRIS).

## 2. Cơ sở lý thuyết

### 2.1 Giám sát an toàn thông tin

Giám sát ATTT là quá trình liên tục quan sát, thu thập và diễn giải dữ liệu về trạng thái hệ thống thông tin, hạ tầng mạng và phần mềm ứng dụng nhằm phát hiện mối đe dọa kịp thời và ứng phó nhanh. Nhiệm vụ trung tâm là phát hiện sớm dấu hiệu bất thường — trước khi sự cố chuyển sang giai đoạn khai thác thực sự hoặc gây thiệt hại đáng kể. Phân tích sự kiện theo thời gian thực giúp phát hiện truy cập trái phép, hoạt động của mã độc, tiến trình ẩn hoặc bất thường, cũng như hành vi lệch chuẩn của người dùng — dấu hiệu lộ thông tin xác thực hoặc insider threat.

**Bảng 1. Phân loại nguồn dữ liệu giám sát ATTT**

| Loại nguồn | Nội dung |
|---|---|
| Log cấp host | Sự kiện file system, tiến trình đang chạy, nạp chương trình, kết nối mạng và xác thực |
| Log server | Log của dịch vụ định danh, email, lưu trữ tài liệu và các dịch vụ phụ trợ như cơ sở dữ liệu |
| Log hạ tầng | Log của firewall, proxy, IDS/IPS, DNS và VPN |
| Tuân thủ của thiết bị | Dữ liệu trạng thái và cấu hình thiết bị, ví dụ mức cập nhật hệ điều hành |
| Device attestation | Báo cáo dựa trên tập tín hiệu và phép đo tin cậy về trạng thái thiết bị và phần mềm đang chạy |

Các yêu cầu chính đối với một hệ thống giám sát ATTT:

- **Giám sát realtime:** theo dõi liên tục lưu lượng mạng, trạng thái node và hành động người dùng với độ trễ tối thiểu.
- **Quản lý log:** thu thập tập trung, lưu trữ có cấu trúc và phân tích log từ nhiều nguồn; thời gian lưu trữ khuyến nghị tối thiểu 12 tháng để phục vụ điều tra và phân tích hồi cứu.
- **Correlation và cảnh báo:** tự động đối chiếu sự kiện đa nguồn, giảm nhiễu và false positive, sinh cảnh báo kịp thời cho đội ATTT.
- **Tích hợp quy trình ứng phó sự cố:** chuyển dữ liệu giám sát trực tiếp sang hệ thống IRP/SOAR để rút ngắn thời gian khoanh vùng mối đe dọa.
- **Khả năng mở rộng và độ bao phủ:** giám sát ở cả tầng mạng, host và ứng dụng; hỗ trợ mở rộng ngang và tích hợp với các hệ thống CNTT liên quan.
- **Tuân thủ:** tạo báo cáo chứng minh tuân thủ yêu cầu pháp lý, tiêu chuẩn ngành và phục vụ kiểm toán.

### 2.2 Nền tảng SIEM

SIEM là tổ hợp phần mềm thu thập tập trung, lưu trữ, chuẩn hóa, tương quan và phân tích sự kiện bảo mật từ nhiều nguồn: server, thiết bị mạng, firewall, ứng dụng, công cụ bảo vệ thông tin và môi trường cloud. Cơ chế cốt lõi phân biệt SIEM với một hệ thống thu thập log đơn thuần là **correlation**: từng sự kiện riêng lẻ có thể trông vô hại, nhưng khi xét chung theo quan hệ thời gian và logic, chúng có thể chỉ ra rõ ràng một cuộc tấn công. Ngoài phát hiện, SIEM còn cảnh báo cho nhân sự trực, hỗ trợ điều tra và ứng phó, lưu trữ log dài hạn, phục vụ kiểm toán và báo cáo tuân thủ.

```mermaid
flowchart TB
  subgraph S1["Thu thập và chuẩn hóa"]
    direction LR
    A["Data Collection<br/>thu thập log đa nguồn"] --> B["Ingestion<br/>đưa về kho tập trung"] --> C["Parsing & Normalization<br/>chuẩn hóa định dạng"]
  end
  subgraph S2["Phân tích và ứng phó"]
    direction LR
    D["Correlation & Analysis<br/>rule, tương quan, phát hiện"] --> E["Alerting & Visualization<br/>cảnh báo, dashboard"] --> F["Response<br/>ứng phó sự cố"]
  end
  S1 --> S2
```

*Hình 2. Pipeline xử lý sự kiện tổng quát của một hệ thống SIEM.*

### 2.3 Quan hệ giữa SIEM, SOC, HIDS, NIDS và XDR

**Bảng 2. Vai trò của các thành phần trong hệ sinh thái giám sát**

| Thành phần | Vai trò |
|---|---|
| SOC (Security Operations Center) | Cấu trúc tổ chức–kỹ thuật gồm con người, quy trình và công nghệ để giám sát liên tục và ứng phó sự cố; là chủ thể vận hành |
| SIEM | Công cụ kỹ thuật trung tâm của SOC: thu thập, chuẩn hóa và tương quan sự kiện từ nhiều nguồn |
| NIDS (Network IDS) | Phân tích lưu lượng giữa các node, cho tầm nhìn ở mức phân đoạn mạng; là nguồn dữ liệu cho SIEM |
| HIDS (Host-based IDS) | Cài trực tiếp trên host, giám sát log hệ thống, tiến trình và tính toàn vẹn file; là nguồn dữ liệu cho SIEM |
| XDR (Extended Detection and Response) | Tự động tương quan dữ liệu từ endpoint, cloud, email và mạng, thiên về phát hiện chủ động và ứng phó tự động; bổ trợ chứ không thay thế SIEM |

### 2.4 Một số giải pháp SIEM tiêu biểu

- **ELK Stack** (Elasticsearch, Logstash, Kibana): bộ công cụ mã nguồn mở bao trọn vòng đời dữ liệu log — thu thập, biến đổi, lưu trữ dài hạn và trực quan hóa realtime; bản thân không phải một SIEM hoàn chỉnh.
- **IBM QRadar:** SIEM thương mại cấp doanh nghiệp, mạnh về phân tích log, hoạt động mạng và hành vi người dùng (UBA — User Behavior Analytics), tự động ưu tiên hóa các bất thường.
- **Splunk:** nền tảng thương mại mạnh về xử lý khối lượng lớn dữ liệu không đồng nhất, phổ biến ở hạ tầng lớn.
- **Wazuh:** nền tảng bảo mật mã nguồn mở kết hợp SIEM và XDR, phát triển từ OSSEC với kiến trúc được thiết kế lại gồm Wazuh Agent, Wazuh Server, Wazuh Indexer (dựa trên OpenSearch) và Wazuh Dashboard. Wazuh bao quát phân tích log, phát hiện xâm nhập (HIDS), FIM, đánh giá cấu hình (SCA) và phát hiện lỗ hổng; agent chạy trên Windows, Linux và macOS; hỗ trợ đối chiếu PCI DSS, GDPR, CIS Benchmarks và tích hợp mở rộng như VirusTotal API.

### 2.5 Giải pháp thương mại và mã nguồn mở

Giải pháp thương mại thường sẵn sàng vận hành cao, có hỗ trợ kỹ thuật tốt và nhiều khả năng tích hợp, nhưng chi phí bản quyền lớn: tổng chi phí sở hữu (TCO) trong ba năm của nhiều nền tảng bắt đầu từ khoảng 50.000 USD, còn với IBM QRadar, AlienVault USM hay HP ArcSight có thể vượt 250.000 USD.

Giải pháp mã nguồn mở không tốn phí bản quyền và tùy biến sâu, phù hợp doanh nghiệp vừa và nhỏ, cơ sở nghiên cứu và đào tạo, đổi lại yêu cầu trình độ kỹ thuật cao hơn khi triển khai và vận hành. Đánh giá độc lập về sản phẩm mã nguồn mở cũng ít hơn, nên người triển khai phải tự cân nhắc hiệu năng xử lý sự kiện, khả năng mở rộng, độ linh hoạt của rule correlation, khả năng lưu trữ log và tích hợp với hạ tầng sẵn có.

### 2.6 So sánh Wazuh và ELK Stack

**Bảng 3. So sánh Wazuh và ELK Stack**

| Tiêu chí | Wazuh | ELK Stack |
|---|---|---|
| Mục đích | Giám sát bảo mật, phát hiện xâm nhập, tuân thủ, bảo vệ hệ thống | Thu thập, lưu trữ, tìm kiếm và trực quan hóa log |
| Chức năng chính | IDS/HIDS, FIM, SCA, kiểm soát tuân thủ | Quản lý log, tìm kiếm nhanh, phân tích dữ liệu |
| Thành phần | Wazuh Agent, Wazuh Server/Manager, Wazuh Indexer, Wazuh Dashboard | Elasticsearch, Logstash, Kibana |
| Xử lý dữ liệu | Hướng tới phân tích và giám sát bảo mật | Hiệu quả với khối lượng lớn và tìm kiếm nhanh |
| Chuyên môn hóa bảo mật | Cao: log-based detection, HIDS, FIM, SCA, threat intelligence, vulnerability detection | Cần cấu hình thêm rule, cảnh báo và connector |
| Tuân thủ / framework | Có sẵn mapping MITRE ATT&CK, PCI DSS... | Không có sẵn, phải tự xây rule và mapping |
| Tích hợp | Thường dùng cùng ELK/Elastic để mở rộng xử lý và trực quan hóa | Tích hợp được nhiều công cụ, có thể kết hợp với SIEM khác |

### 2.7 Lý do chọn Wazuh

Wazuh được chọn làm nền tảng trung tâm vì chức năng đáp ứng đúng nhiệm vụ nghiên cứu (thu thập log tập trung từ endpoint, giám sát trạng thái node, phát hiện hành vi tấn công điển hình, sinh cảnh báo và đánh giá hiệu quả phát hiện trong môi trường thực nghiệm có kiểm soát), không ràng buộc bản quyền, đủ khả năng mở rộng cho lab, có sẵn cơ chế bảo mật tích hợp, hỗ trợ đa nền tảng và tài liệu phong phú giúp tái lập kết quả.

## 3. Thiết kế hệ thống

### 3.1 Mô hình lab và sơ đồ mạng

Lab được triển khai trong VirtualBox theo mô hình phân đoạn ba vùng WAN, LAN và DMZ, mô phỏng hạ tầng của một tổ chức nhỏ có dịch vụ công khai, máy trạm nội bộ và phân hệ giám sát ATTT riêng. pfSense là gateway mặc định của LAN và DMZ, nên mọi lưu lượng từ endpoint ra ngoài — kể cả log mà agent gửi về Wazuh Server — đều đi qua firewall.

![Sơ đồ lab SIEM trên nền tảng Wazuh](../images/diagrams/lab-topology.png)

*Hình 3. Sơ đồ lab SIEM trên nền tảng Wazuh (bản gốc trong đồ án, nhãn tiếng Nga: ВС = WAN, ЛС = LAN, ДМЗ = DMZ, КЦФ = FIM). File nguồn draw.io: [`diagrams/lab-topology.drawio`](../diagrams/lab-topology.drawio).*

**Bảng 4. Thành phần và vị trí các node trong lab**

| # | Node | Hệ điều hành / phiên bản | Vùng mạng | Địa chỉ IP | Vai trò |
|---|---|---|---|---|---|
| 1 | Wazuh Server (Manager, Indexer, Dashboard) và DFIR-IRIS | Ubuntu 24.04, máy vật lý | Mạng ngoài / quản trị | 192.168.31.231 | Trung tâm SIEM: thu thập, phân tích, sinh alert, trực quan hóa |
| 2 | pfSense + Suricata | pfSense CE 2.7.2 | WAN / LAN / DMZ | 192.168.31.140 · 192.168.10.1 · 192.168.20.1 | Router, firewall, NAT, IDS/IPS, nguồn syslog |
| 3 | Windows Server 2022 (agent `WIN`) | Windows Server 2022 Standard Evaluation | LAN | 192.168.10.10 | Endpoint giám sát với Sysmon và FIM |
| 4 | Ubuntu (agent `UBU`) | Ubuntu 22.04.5 LTS | LAN | 192.168.10.20 | Endpoint giám sát với auditd, syslog, FIM, YARA |
| 5 | Web server DVWA (agent `debian-server`) | Debian GNU/Linux 13, Apache | DMZ | 192.168.20.10 | Web server công khai, đối tượng tấn công |
| 6 | Kali Linux | Kali Linux | WAN | 192.168.31.216 | Máy mô phỏng tấn công |

**Bảng 5. Cấu hình mạng trong VirtualBox**

| VM | Adapter | Kiểu kết nối | Tên mạng | Mục đích |
|---|---|---|---|---|
| pfSense | Adapter 1 | Bridged Adapter | `eno2` (card mạng máy thật) | WAN |
| pfSense | Adapter 2 | Internal Network | `SOC-LAN` | LAN |
| pfSense | Adapter 3 | Internal Network | `SOC-DMZ` | DMZ (interface OPT1) |
| Windows Server, Ubuntu | Adapter 1 | Internal Network | `SOC-LAN` | Nằm sau pfSense LAN |
| Debian DVWA | Adapter 1 | Internal Network | `SOC-DMZ` | Nằm trong DMZ |
| Kali Linux | Adapter 1 | Bridged hoặc NAT | — | Phía WAN |

Các chính sách chính trên pfSense:

- **NAT / port forwarding** trên WAN: sơ đồ thiết kế ghi WAN:80/443 → DVWA và WAN:22 → Ubuntu; trong thực nghiệm, DVWA được truy cập qua `192.168.31.140:8080`, còn SSH của Ubuntu qua `192.168.31.140:2222`.
- **Firewall rule** theo thiết kế: LAN được phép ra ngoài và tới Wazuh Server; DMZ được phép gửi log tới Wazuh nhưng bị chặn truy cập vào LAN. Tại thời điểm chụp Hình 4, interface OPT1 (DMZ) đang dùng rule tạm `TEMP allow DMZ outbound`.
- **Remote syslog:** pfSense gửi Firewall Events và System Events tới `192.168.31.231:514/UDP` (Status → System Logs → Settings); Wazuh Manager chỉ chấp nhận syslog từ `192.168.31.140/32`.

Cấu hình IP tĩnh của các endpoint nằm trong [`configs/network/`](../configs/network/).

![Rule tạm trên interface DMZ của pfSense](../images/setup/pfsense-dmz-firewall-rule.png)

*Hình 4. Rule tạm thời trên interface OPT1 (DMZ) của pfSense.*

### 3.2 Yêu cầu chức năng

- **Thu thập và hợp nhất log:** nhận tập trung sự kiện từ agent (Windows Server 2022, Ubuntu 22.04, Debian) và nhận log agentless của pfSense, Suricata qua syslog.
- **Phân tích và chuẩn hóa:** decode, normalize và phân loại sự kiện để đối chiếu rule; hỗ trợ Windows Event Log, Sysmon, auditd, syslog, web log và log mạng.
- **Phát hiện mối đe dọa:** dựa trên rule có sẵn và custom rule; danh mục gồm SSH brute-force, SQL injection, tiến trình trái phép, file thực thi đáng ngờ, rootkit và quét mạng.
- **File Integrity Monitoring:** theo dõi file và thư mục quan trọng; ghi nhận tạo mới, sửa, xóa và sinh alert tương ứng.
- **Trực quan hóa tập trung:** Wazuh Dashboard là điểm kiểm soát duy nhất cho trạng thái agent, tìm kiếm log và phân tích sự cố.
- **Cảnh báo và ứng phó:** alert mức cao được gửi qua Slack; tích hợp với nền tảng ứng phó sự cố DFIR-IRIS.
- **Kiểm chứng bằng kịch bản tấn công:** tấn công mô phỏng từ Kali vào LAN và DMZ, ghi lại đầy đủ log, alert và kết quả phát hiện để đánh giá.

### 3.3 Kiến trúc tổng thể

Wazuh dùng mô hình agent: agent gọn nhẹ trên node giám sát thu thập sự kiện và gửi về Wazuh Server; thiết bị không cài được agent (firewall, router, switch) được tích hợp qua syslog. Server decode và phân tích dữ liệu, sau đó chuyển kết quả sang Wazuh Indexer để đánh chỉ mục và lưu trữ; Wazuh Dashboard đảm nhiệm trực quan hóa và quản trị.

Wazuh hỗ trợ ba mô hình triển khai: **all-in-one** (mọi thành phần trên một server, phù hợp lab và hạ tầng nhỏ), **single-node** (server, indexer và dashboard trên các server riêng) và **multi-node** (dạng cụm, cho hạ tầng lớn cần high availability). Đồ án dùng mô hình all-in-one trên máy vật lý.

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

*Hình 5. Luồng dữ liệu của hệ thống SIEM đã xây dựng.*

![Kiến trúc và nguyên lý hoạt động của hệ thống SIEM](../images/diagrams/system-architecture.png)

*Hình 6. Kiến trúc và nguyên lý hoạt động (bản gốc trong slide bảo vệ, nhãn tiếng Nga). File nguồn draw.io: [`diagrams/system-architecture.drawio`](../diagrams/system-architecture.drawio).*

Thiết kế ban đầu (Hình 7) dự kiến cảnh báo qua Telegram bot, tra cứu VirusTotal và điều phối qua Shuffle (webhook/API). Ở bản cuối, kênh thông báo được chốt là Slack, nền tảng quản lý sự cố là DFIR-IRIS, còn việc kiểm tra file dùng YARA chạy cục bộ trên agent qua Active Response.

![Thiết kế ban đầu của lab](../images/diagrams/initial-design.png)

*Hình 7. Thiết kế ban đầu của lab. File nguồn draw.io: [`diagrams/initial-design.drawio`](../diagrams/initial-design.drawio).*

### 3.4 Các thành phần của Wazuh

**Wazuh Server** nhận luồng dữ liệu từ agent và nguồn log bên thứ ba, decode, chuẩn hóa, đối chiếu rule và sinh alert. Các khối chức năng chính:

- **Đăng ký agent:** khi agent kết nối lần đầu, dịch vụ đăng ký sinh key định danh, lưu thông tin agent và gán vào nhóm cấu hình, đảm bảo chỉ node tin cậy được tham gia.
- **Giao tiếp với agent:** kênh hai chiều — chiều lên nhận log, sự kiện, telemetry; chiều xuống đẩy cấu hình mới hoặc lệnh điều khiển.
- **Analysis engine:** decode → normalize → rule matching để nhận diện hành vi bất thường và dấu hiệu xâm phạm (IoC); correlation theo IP, hostname hoặc tài khoản. Đầu ra gồm event đã chuẩn hóa và alert.
- **Lưu trữ và chuyển tiếp:** event và alert được Filebeat chuyển sang Wazuh Indexer.

Alert được làm giàu (enrichment) bằng threat intelligence, MITRE ATT&CK, dữ liệu CVE, inventory của endpoint và mapping tiêu chuẩn PCI DSS, HIPAA, NIST 800-53. Server còn cung cấp RESTful API để quản lý agent và cluster, cấu hình, truy vấn dữ liệu và tích hợp với hệ thống ticketing, nền tảng thông báo, công cụ tự động hóa ứng phó.

**Wazuh Indexer** là kho tìm kiếm phân tán (dựa trên OpenSearch), đánh chỉ mục và lưu trữ dài hạn alert, chịu tải cao khi số agent tăng và hỗ trợ truy vấn linh hoạt khi điều tra.

| Index pattern | Nội dung |
|---|---|
| `wazuh-alerts-*` | Alert do Wazuh Server sinh ra |
| `wazuh-archives-*` | Toàn bộ event nhận được, kể cả event không sinh alert |
| `wazuh-monitoring-*` | Trạng thái kết nối của agent theo thời gian |
| `wazuh-statistics-*` | Thống kê hoạt động của Wazuh Server |

**Wazuh Dashboard** là giao diện web cho trực quan hóa, threat hunting, phát hiện mã độc, FIM, inventory và kiểm soát tuân thủ; quản lý agent (module bật/tắt, file log thu thập, đối tượng FIM, kiểm tra cấu hình); quản trị nền tảng (trạng thái, log, thống kê thành phần, cấu hình server, viết custom rule và decoder, công cụ Ruleset Test).

![Giao diện chính của Wazuh Dashboard](../images/setup/wazuh-dashboard-overview.png)

*Hình 8. Giao diện chính của Wazuh Dashboard.*

![Giám sát và cấu hình agent](../images/setup/wazuh-agent-monitoring.png)

*Hình 9. Màn hình giám sát và cấu hình agent.*

![Menu Server management](../images/setup/wazuh-server-management-menu.png)

*Hình 10. Menu Server management (Rules, Decoders, CDB Lists, Ruleset Test...).*

![Kiểm thử decoder và rule bằng Ruleset Test](../images/setup/wazuh-ruleset-test.png)

*Hình 11. Kiểm thử decoder/rule với một dòng log AppArmor bằng công cụ Ruleset Test.*

**Wazuh Agent** cài trên endpoint, có kiến trúc module; đồ án sử dụng:

- **Log Collector:** thu thập Windows Event Log, Sysmon, syslog, auth.log, auditd và log web server.
- **File Integrity Monitoring (syscheck):** phát hiện tạo, sửa, xóa file/thư mục quan trọng.
- **Security Configuration Assessment (SCA):** đối chiếu cấu hình với policy và khuyến nghị tiêu chuẩn.
- **System Inventory (Syscollector):** hệ điều hành, phần mềm đã cài, tiến trình, cổng đang mở.
- **Malware/Rootkit Detection (Rootcheck):** phát hiện heuristic tiến trình ẩn, file ẩn và các dấu hiệu rootkit.
- **Active Response:** tự động thực thi hành động khi rule thỏa điều kiện kích hoạt.

### 3.5 Nguyên lý hoạt động và các cổng giao tiếp

- Agent gửi event liên tục tới Server bằng giao thức OSSEC message qua cổng **1514** (lab dùng TCP); kênh được mã hóa đối xứng **AES** (khối 128 bit, khóa 256 bit). Agent đăng ký qua cổng **1515/TCP** (wazuh-authd).
- Analysis engine (wazuh-analysisd) decode và đối chiếu rule; mỗi event được gán rule ID và mô tả. Event thỏa rule trở thành alert, ghi vào `/var/ossec/logs/alerts/alerts.json`; manager bật `logall`/`logall_json` nên toàn bộ event còn được lưu tại `/var/ossec/logs/archives/archives.json` để phân tích hồi cứu.
- Filebeat chuyển alert sang Indexer qua **9200/TCP** với TLS bắt buộc.
- Dashboard gọi RESTful API của Server qua **55000/TCP** (TLS và xác thực user/password) để lấy cấu hình, trạng thái agent, đồng thời truy vấn trực tiếp Indexer.

**Bảng 6. Các cổng sử dụng trong lab**

| Cổng | Giao thức | Hướng | Mục đích |
|---|---|---|---|
| 1514 | TCP | Agent → Manager | Truyền event (mã hóa AES) |
| 1515 | TCP | Agent → Manager | Enrollment (wazuh-authd) |
| 514 | UDP | pfSense → Manager | Remote syslog (filterlog, Suricata) |
| 9200 | TCP/TLS | Filebeat → Indexer | Đánh chỉ mục alert |
| 55000 | TCP/TLS | Dashboard → Manager | Wazuh RESTful API |
| 443 | TCP/TLS | Analyst → Dashboard | Giao diện web |
| 8444 | TCP/TLS | Manager → DFIR-IRIS | API nhận alert (`/alerts/add`) |

## 4. Triển khai

### 4.1 Cài đặt Wazuh Server

Wazuh Server/Manager chạy trên máy vật lý Ubuntu 24.04 để có tài nguyên tính toán ổn định cho việc nhận log, phân tích event và quản lý agent. Trước khi cài đặt, máy được đặt IP tĩnh, hostname, cấu hình mạng và cài các phụ thuộc. Sau khi cài, lệnh `systemctl status wazuh-manager.service` xác nhận dịch vụ đã được nạp, bật tự khởi động và ở trạng thái `active (running)`; các daemon `wazuh-analysisd`, `wazuh-remoted`, `wazuh-logcollector`, `wazuh-syscheckd`, `wazuh-execd`, `wazuh-db` và `wazuh-modulesd` đều đã khởi chạy.

![Trạng thái dịch vụ Wazuh Manager](../images/setup/wazuh-manager-status.png)

*Hình 12. Trạng thái dịch vụ Wazuh Manager trên server.*

Điểm chính trong cấu hình manager ([`configs/wazuh-manager/ossec.conf`](../configs/wazuh-manager/ossec.conf)):

```xml
<remote>
  <connection>secure</connection>
  <port>1514</port>
  <protocol>tcp</protocol>
</remote>

<remote>
  <connection>syslog</connection>
  <port>514</port>
  <protocol>udp</protocol>
  <allowed-ips>192.168.31.140/32</allowed-ips>
  <local_ip>192.168.31.231</local_ip>
</remote>
```

- `jsonout_output`, `logall`, `logall_json` = `yes`; `log_alert_level` = 3.
- Bật `vulnerability-detection`, `syscollector`, `sca` và `rootcheck`.
- Khai báo command `yara_scan` và khối `active-response` gọi nó khi rule 100720/100721 kích hoạt (mục 4.6).
- Ruleset người dùng nằm ở `etc/decoders` và `etc/rules`; bổ sung CDB list `etc/lists/suspicious-programs`.
- Hai khối `<integration>` cho DFIR-IRIS và Slack (mục 4.8).

### 4.2 Cài đặt Wazuh Agent

Agent được cài trên ba endpoint — bằng gói cài đặt thủ công hoặc bằng lệnh sinh tự động trong mục **Deploy new agent** của Dashboard — và trỏ tới manager `192.168.31.231:1514/TCP`. Trạng thái agent được xác nhận qua service hệ thống và giao diện Dashboard.

**Bảng 7. Agent đã kết nối**

| ID | Tên agent | IP | Hệ điều hành | Phiên bản | Nguồn telemetry chính |
|---|---|---|---|---|---|
| 001 | `WIN` | 192.168.10.10 | Windows Server 2022 Standard Evaluation (10.0.20348.587) | v4.14.1 | Windows Event Log, Sysmon, PowerShell log, FIM, registry |
| 004 | `debian-server` | 192.168.20.10 | Debian GNU/Linux 13 | v4.14.3 | Apache access/error log, auth.log, journald, FIM |
| 007 | `UBU` | 192.168.10.20 | Ubuntu 22.04.5 LTS | v4.14.4 | auth.log, auditd, dpkg.log, FIM, YARA, script kiểm tra tiến trình ẩn |

![Ba agent ở trạng thái active trên Wazuh Dashboard](../images/setup/wazuh-agents-connected.png)

*Hình 13. Ba agent ở trạng thái active trên Wazuh Dashboard.*

### 4.3 Thu thập log trên từng nguồn

**Windows Server 2022** — [`configs/agents/windows-server-2022/ossec.conf`](../configs/agents/windows-server-2022/ossec.conf):

```xml
<localfile>
  <location>Microsoft-Windows-Sysmon/Operational</location>
  <log_format>eventchannel</log_format>
</localfile>

<localfile>
  <location>Security</location>
  <log_format>eventchannel</log_format>
  <query>Event/System[EventID=4688]</query>
</localfile>

<localfile>
  <location>Microsoft-Windows-PowerShell/Operational</location>
  <log_format>eventchannel</log_format>
  <query>Event/System[EventID=4103 or EventID=4104]</query>
</localfile>
```

- Ngoài các channel trên, agent thu thập Application, Security, System và `active-responses.log`. Ba channel Security/System/Application là bộ log nền tảng để giám sát đăng nhập, dịch vụ hệ thống và lỗi ứng dụng; Sysmon bổ sung dữ liệu về tạo tiến trình, kết nối mạng bất thường, PowerShell đáng ngờ, persistence và hành vi hậu khai thác.
- FIM realtime kèm `whodata` cho thư mục thử nghiệm `C:\Users\Administrator\Documents\FIM-Test` và thư mục Startup; FIM theo lịch cho các file hệ thống nhạy cảm (`cmd.exe`, `powershell.exe`, `net.exe`, `reg.exe`...) và các registry key autorun (`Run`, `RunOnce`, `Services`, `Winlogon`...).

**Ubuntu 22.04** — [`configs/agents/ubuntu-22.04/ossec.conf`](../configs/agents/ubuntu-22.04/ossec.conf):

```xml
<localfile>
  <log_format>syslog</log_format>
  <location>/var/log/auth.log</location>
</localfile>

<localfile>
  <log_format>audit</log_format>
  <location>/var/log/audit/audit.log</location>
</localfile>

<syscheck>
  <frequency>720</frequency>
  <alert_new_files>yes</alert_new_files>
  <directories check_all="yes" realtime="yes">/opt/wazuh-yara-test</directories>
  <directories check_all="yes" realtime="yes" whodata="yes" report_changes="yes">/etc,/usr/local/bin,/usr/local/sbin,/etc/systemd/system,/lib/systemd/system,/etc/cron.d,/etc/cron.daily,/var/spool/cron/crontabs,/root/.ssh,/tmp,/var/tmp</directories>
</syscheck>
```

- Thu thập thêm `dpkg.log`, `/var/log/suricata/eve.json` và `/var/ossec/logs/active-responses.log` (nơi ghi kết quả YARA).
- FIM realtime cho `/opt/wazuh-yara-test` (kịch bản 4); FIM realtime kèm `whodata` và `report_changes` cho `/etc`, `/usr/local/bin`, `/usr/local/sbin` và các vị trí hay bị lợi dụng để duy trì truy cập: systemd unit, cron, `/root/.ssh`, `/tmp`, `/var/tmp`.
- Rootcheck chạy mỗi 120 giây thay vì 12 giờ mặc định, để rút ngắn thời gian phát hiện trong lab.
- Hai lệnh `full_command` chạy mỗi 30 giây: `check_hidden_process_only.sh` và `check_hidden_technique_only.sh` (mục 4.7).

**Debian 13 + DVWA** — [`configs/agents/debian13-dvwa/ossec.conf`](../configs/agents/debian13-dvwa/ossec.conf):

```xml
<localfile>
  <log_format>apache</log_format>
  <location>/var/log/apache2/access.log</location>
</localfile>

<localfile>
  <log_format>syslog</log_format>
  <location>/var/log/apache2/error.log</location>
</localfile>
```

- Thu thập thêm journald, `auth.log`, `active-responses.log` và `dpkg.log`; FIM mặc định cho `/etc`, `/usr/bin`, `/usr/sbin`, `/bin`, `/sbin`, `/boot`.

**pfSense + Suricata** — nguồn agentless: pfSense gửi remote syslog (Firewall Events, System Events) về `192.168.31.231:514/UDP`; cảnh báo của Suricata chạy trên pfSense cũng được chuyển về qua kênh syslog này. Manager phân tích cảnh báo Suricata bằng decoder `pfsense-suricata` (rule 100210, 100211) và phân tích `filterlog` của firewall (rule 100220, 100221).

### 4.4 Bộ decoder và rule tùy chỉnh

Với các nguồn chuẩn — Linux syslog, Windows Event Log, log xác thực SSH và dữ liệu FIM — decoder và rule có sẵn của Wazuh đã đủ để phân tích và sinh alert. Các nguồn còn lại — log ứng dụng web, sự kiện Suricata từ pfSense, kết quả YARA và đầu ra của script tự viết — cần decoder riêng trong `local_decoder.xml` để trích xuất trường, sau đó là custom rule để nhận diện chính xác sự kiện cần giám sát. Rule được chia thành 8 file theo kịch bản trong [`configs/wazuh-manager/rules/`](../configs/wazuh-manager/rules/).

**Bảng 8. Decoder tùy chỉnh (`local_decoder.xml`)**

| Decoder | Nguồn log | Trường trích xuất |
|---|---|---|
| `check_unauth_process`, `check_unauth_process_suspicious` | Đầu ra lệnh kiểm tra tiến trình (`ossec: output: 'check_unauth_process'`) | `dstuser`, `pid`, `ppid`, `process_name`, `command` |
| `dvwa_apache_base` → `dvwa_apache_access` | Apache access log của DVWA (pcre2) | `srcip`, `timestamp`, `method`, `url`, `status`, `bytes`, `referrer`, `user_agent` |
| `yara_decoder` | Dòng `wazuh-yara: INFO - Scan result: ...` trong `active-responses.log` | `log_type`, `yara_rule`, `yara_scanned_file` |
| `nmap_scan_json` | Log JSON có `"scan_type":"nmap"` | Toàn bộ trường JSON (JSON_Decoder) |

**Bảng 9. Tương ứng kịch bản — nguồn log — rule**

| Kịch bản | Nguồn log | Cơ chế phân tích | Rule |
|---|---|---|---|
| SSH brute-force | `auth.log` (sshd) trên Ubuntu | Decoder/rule có sẵn, correlation theo IP nguồn | 100200, 100201 |
| Tấn công web, SQL injection | Apache access log của DVWA | Phân tích web-log, đối chiếu mẫu payload | 100710, 100711 |
| Tiến trình trái phép | Windows: Sysmon, Security log; Linux: lệnh kiểm tra tiến trình | Windows: phân tích có sẵn và local rule; Linux: `check_unauth_process` | Windows: 100001–100002; Linux: 100130–100137 |
| Tệp nhị phân đáng ngờ | Sự kiện FIM/syscheck và kết quả YARA | syscheck, `yara_decoder` | 100720–100723 |
| Rootkit / tiến trình ẩn | Rootcheck và đầu ra script kiểm tra | Nhóm rule rootcheck và ossec | 100830–100833, 100835 |
| Quét mạng, dò dịch vụ | filterlog của pfSense; cảnh báo Suricata từ pfSense | Đối chiếu filterlog; decoder `pfsense-suricata` | 100210, 100211, 100220, 100221 |

**Bảng 10. Danh sách custom rule**

| File | Rule ID | Level | Mô tả (description) | MITRE |
|---|---|---|---|---|
| `0101-dvwa_rules.xml` | 100710 | 0 | Grouping DVWA SQLi access log events (`noalert`) | — |
| | 100711 | 12 | Detect suspected SQL injection on DVWA from Apache access logs | T1190 |
| `0102-yara_rules.xml` | 100720 | 7 | File modified in monitored binary-check directory | — |
| | 100721 | 7 | New file added in monitored binary-check directory | — |
| | 100722 | 0 | YARA event grouping rule | — |
| | 100723 | 12 | Binary file "$(yara_scanned_file)" matched YARA rule "$(yara_rule)" | T1204 |
| `0103-nmap_rules.xml` | 100120 | 0 | Nmap JSON log grouped | — |
| | 100121 | 10 | Nmap scan marked high severity (target, open ports, CVE) | — |
| | 100122 | 8 | Nmap detected sensitive exposed service(s): 22, 23, 3389, 445 | — |
| `0104-process_rules.xml` | 100130 | 0 | Suspicious process log grouped | — |
| | 100131 | 11 | Tiến trình netcat (`nc`, `ncat`, `netcat`) | — |
| | 100132 | 12 | Lệnh kiểu reverse shell (`bash -i`, `/dev/tcp`, `python -c`, `perl -e`, `php -r`) | — |
| | 100133 | 12 | Tiến trình trái phép `socat`, `xmrig` | — |
| | 100134 | 12 | `python -m http.server`, `curl … \| bash`, `wget … \| bash` | — |
| | 100135 | 3 | Unauthorized process raw output received | — |
| | 100136 | 12 | Netcat listener detected on Ubuntu agent | — |
| | 100137 | 12 | Suspicious unauthorized command detected on Ubuntu agent | — |
| `0105-suricata-pfsense_rules.xml` | 100210 | 6 | Suricata alert forwarded from pfSense: $(suricata_signature) | — |
| | 100211 | 12 | Detect port scanning/Nmap activity via Suricata on pfSense | T1046 |
| `0106-ssh_bruteforce_rules.xml` | 100200 | 12 | Detected an SSH brute-force attack from the same IP address | T1110 |
| | 100201 | 14 | High-severity alert: ongoing SSH brute-force attack detected | T1110 |
| `0107-pfsense-portscan_rules.xml` | 100220 | 5 | pfSense blocked inbound TCP SYN packet | — |
| | 100221 | 12 | Suspected port scanning against pfSense based on firewall filterlog | T1046 |
| `0108-hidden-rootkit_rules.xml` | 100830 | 14 | HIGH SEVERITY: Rootkit signs detected by default Wazuh Rootcheck | — |
| | 100831 | 3 | Custom hidden process check executed | — |
| | 100832 | 12 | CRITICAL: Hidden process detected! (Exists in /proc but missing from ps output) | T1014 |
| | 100835 | 3 | Custom suspicious process hiding technique check executed | — |
| | 100833 | 13 | Detection of suspicious process hiding tools (e.g., libprocesshider) | T1574.006 |
| Rule Windows (XML không có trong tài liệu đồ án) | 100002 | 14 | ALERT: Critical - Unauthorized Command Prompt started by abnormal process! | T1059.003 |

Ví dụ: hai rule phát hiện SSH brute-force dùng correlation theo IP nguồn ([`0106-ssh_bruteforce_rules.xml`](../configs/wazuh-manager/rules/0106-ssh_bruteforce_rules.xml)):

```xml
<rule id="100200" level="12" frequency="6" timeframe="60">
  <if_matched_group>authentication_failed</if_matched_group>
  <same_source_ip />
  <description>Detected an SSH brute-force attack from the same IP address</description>
  <group>bruteforce,ssh,attack,authentication_failed,</group>
  <mitre>
    <id>T1110</id>
  </mitre>
</rule>

<rule id="100201" level="14" frequency="12" timeframe="120">
  <if_matched_sid>100200</if_matched_sid>
  <same_source_ip />
  <description>High-severity alert: ongoing SSH brute-force attack detected</description>
  <group>bruteforce,ssh,attack,critical,</group>
  <mitre>
    <id>T1110</id>
  </mitre>
</rule>
```

### 4.5 Phân cấp mức cảnh báo

Mỗi rule của Wazuh có level từ 0 đến 15 thể hiện mức nghiêm trọng. Level ảnh hưởng trực tiếp đến lọc và định tuyến alert: mặc định chỉ event từ level 3 trở lên được ghi vào `wazuh-alerts-*`, event thấp hơn chỉ nằm trong archive. Ngưỡng level được điều chỉnh theo từng kịch bản để vừa đảm bảo phát hiện tin cậy sự kiện quan trọng, vừa hạn chế false positive. Ngưỡng chuyển tiếp sang Slack và DFIR-IRIS đặt ở level 7.

**Bảng 11. Mức cảnh báo cho các sự kiện được phát hiện**

| Rule ID | Sự kiện | Level | Đánh giá |
|---|---|---|---|
| 100002 | `cmd.exe` được chạy bởi tiến trình bất thường trên Windows | 14 | Nghiêm trọng: có thể là thực thi lệnh trái phép và tấn công đang leo thang trên endpoint |
| 100200 | SSH brute-force: nhiều lần xác thực thất bại từ một IP | 12 | Cao: cần chặn nguồn hoặc siết kiểm soát truy cập |
| 100201 | SSH brute-force tiếp diễn sau cảnh báo đầu tiên | 14 | Nghiêm trọng: tấn công chủ động, bền bỉ, cần biện pháp ngay |
| 100210 | Cảnh báo Suricata chuyển tiếp từ pfSense | 6 | Trung bình: chỉ báo bất thường mạng cơ bản, cần phân tích ngữ cảnh |
| 100211 | Quét cổng / Nmap theo Suricata (portscan, portsweep, XMAS scan) | 12 | Cao: xác nhận giai đoạn trinh sát và dò dịch vụ |
| 100220 | pfSense chặn gói TCP SYN đi vào | 5 | Trung bình: có thể là thử kết nối đơn lẻ, cần tương quan thêm |
| 100711 | Dấu hiệu SQL injection trong request tới DVWA | 12 | Cao: khả năng khai thác lỗ hổng web, cần kiểm tra ngay |
| 100720 | File trong thư mục kiểm soát YARA bị sửa | 7 | Trung bình: cần xem ngữ cảnh thay đổi |
| 100721 | File mới xuất hiện trong thư mục kiểm soát YARA | 7 | Trung bình: có thể bình thường nhưng cần phân tích nội dung |
| 100723 | File khớp rule YARA | 12 | Cao: chỉ báo rõ file độc hại hoặc không mong muốn |
| 100832 | Tiến trình có trong `/proc` nhưng không hiện trong `ps` | 12 | Cao: dấu hiệu trực tiếp của kỹ thuật che giấu tiến trình, rootkit |
| 100833 | Phát hiện libprocesshider, `LD_PRELOAD` | 13 | Rất cao: cố ý dùng kỹ thuật né tránh phát hiện |

### 4.6 Chuỗi FIM → Active Response → YARA

Thư mục `/opt/wazuh-yara-test` trên Ubuntu được FIM giám sát realtime. Khi có file mới hoặc file bị sửa, rule có sẵn 554/550 khớp trước, sau đó custom rule con 100721/100720 (`if_sid`) sinh alert; manager đồng thời gọi Active Response `yara_scan` ngay trên agent đó (`<location>local</location>`). Script [`yara_scan.sh`](../scripts/agent-ubuntu/yara_scan.sh) đọc alert JSON từ stdin, lấy đường dẫn file bằng `jq` (`.parameters.alert.syscheck.path`), chờ 2 giây để quá trình ghi file hoàn tất, chạy YARA với bộ rule `/usr/local/bin/test_wazuh.yar` (thử tối đa 3 lần) và ghi kết quả vào `active-responses.log`. Logcollector gửi dòng này về manager, nơi `yara_decoder` trích xuất trường để rule 100722/100723 sinh alert cuối cùng.

```mermaid
sequenceDiagram
    autonumber
    participant A as Ubuntu agent
    participant M as Wazuh Manager
    participant Y as yara_scan.sh
    participant N as Slack và DFIR-IRIS
    A->>M: FIM event: file mới hoặc bị sửa trong /opt/wazuh-yara-test
    M->>M: rule 554/550 → 100721/100720 (level 7)
    M-->>N: alert level 7
    M->>Y: Active Response yara_scan (rules_id 100720,100721)
    Y->>Y: quét file bằng test_wazuh.yar, thử tối đa 3 lần
    Y->>A: ghi "wazuh-yara: INFO - Scan result: ..." vào active-responses.log
    A->>M: logcollector gửi dòng kết quả
    M->>M: yara_decoder → 100722 → 100723 (level 12)
    M-->>N: alert level 12
```

*Hình 14. Chuỗi phát hiện tệp nhị phân đáng ngờ bằng FIM, Active Response và YARA.*

### 4.7 Phát hiện tiến trình ẩn

Hai script trên Ubuntu được agent chạy như lệnh `full_command` mỗi 30 giây:

- [`check_hidden_process_only.sh`](../scripts/agent-ubuntu/check_hidden_process_only.sh) đọc PID trong `/tmp/hidden_malware_pid.txt`; nếu `/proc/<PID>` tồn tại mà `ps -p <PID>` không trả về kết quả, script in `WAZUH-PROC: pid=... name=... exists_in_proc=yes visible_in_ps=no`.
- [`check_hidden_technique_only.sh`](../scripts/agent-ubuntu/check_hidden_technique_only.sh) kiểm tra chuỗi `libprocesshider` trong `/etc/ld.so.preload` và sự tồn tại của `/usr/local/lib/libprocesshider.so`, in `WAZUH-PROC-SUSPICIOUS: ...` cho mỗi dấu hiệu.

Đầu ra có dạng `ossec: output: 'check_hidden_process_only': ...`, khớp rule có sẵn 530, tiếp đó rule 100831/100835 (level 3) xác định đúng lệnh kiểm tra, và rule 100832/100833 sinh alert khi có chuỗi `WAZUH-PROC` hoặc `WAZUH-PROC-SUSPICIOUS`.

```xml
<localfile>
  <log_format>full_command</log_format>
  <command>/usr/local/bin/check_hidden_process_only.sh</command>
  <alias>check_hidden_process_only</alias>
  <frequency>30</frequency>
</localfile>
```

### 4.8 Tích hợp DFIR-IRIS và Slack

Để vượt ra ngoài việc chỉ hiển thị alert trên Dashboard, Wazuh được tích hợp với hai hệ thống ngoài qua khối `<integration>` trong `ossec.conf`:

```xml
<integration>
  <name>custom-wazuh_iris.py</name>
  <hook_url>https://127.0.0.1:8444/alerts/add</hook_url>
  <level>7</level>
  <api_key>YOUR_DFIR_IRIS_API_KEY</api_key>
  <alert_format>json</alert_format>
</integration>

<integration>
  <name>slack</name>
  <hook_url>YOUR_SLACK_WEBHOOK_URL</hook_url>
  <level>7</level>
  <alert_format>json</alert_format>
</integration>
```

- **DFIR-IRIS** chạy bằng Docker (iris-web) trên cùng máy với Wazuh, HTTPS cổng 8444 (mẫu cấu hình: [`configs/dfir-iris/.env.example`](../configs/dfir-iris/.env.example)). Script `custom-wazuh_iris.py` đặt trong `/var/ossec/integrations/` gửi alert JSON tới API `/alerts/add`, xác thực bằng `api_key`; mỗi alert trong IRIS chứa rule ID, level, mô tả, agent, MITRE (ID, tactic, technique), location và full log.
- **Slack** dùng integration có sẵn của Wazuh qua Incoming Webhook; mỗi tin nhắn "WAZUH Alert" gồm mô tả rule, full log, agent, location, rule ID và level.
- Ngưỡng `level 7` cho cả hai kênh giúp lọc sự kiện ít giá trị để đội ATTT tập trung vào cảnh báo thực sự quan trọng. DFIR-IRIS đảm nhiệm đăng ký và quản lý sự cố theo quy trình, còn Slack là kênh thông báo nhanh; kết hợp lại, hai công cụ hỗ trợ vận hành quy trình SOC bán tự động.

## 5. Thực nghiệm và kết quả

Sáu kịch bản được thực hiện trong các ngày 09–11/04/2026, bao phủ cả tầng host và tầng mạng. Mỗi kịch bản gồm mục tiêu, cách thực hiện, cơ chế phát hiện và kết quả; lệnh tương ứng nằm trong [`scripts/attack-simulation/`](../scripts/attack-simulation/).

**Bảng 12. Kịch bản thực nghiệm**

| # | Kịch bản | Node / nguồn giám sát | Kết quả mong đợi |
|---|---|---|---|
| 1 | SSH brute-force | Ubuntu / `auth.log` | Phát hiện tấn công dò mật khẩu |
| 2 | SQL injection | Debian DVWA / Apache access log | Phát hiện tấn công web |
| 3 | Tiến trình trái phép | Windows / Sysmon | Phát hiện tiến trình đáng ngờ |
| 4 | Tệp nhị phân đáng ngờ | Ubuntu / FIM + YARA | Phát hiện đối tượng độc hại |
| 5 | Tiến trình ẩn / rootkit | Ubuntu / script kiểm tra | Phát hiện tiến trình ẩn và kỹ thuật che giấu |
| 6 | Quét mạng | pfSense + Suricata | Phát hiện hoạt động trinh sát mạng |

### 5.1 Kịch bản 1 — SSH brute-force

**Mục tiêu:** kiểm tra khả năng phát hiện truy cập trái phép ở mức endpoint.

**Thực hiện:** từ Kali, Hydra dò mật khẩu của user `sun` qua cổng 2222 trên WAN của pfSense (được NAT về SSH của Ubuntu):

```bash
hydra -l sun -P rockyou.txt ssh://192.168.31.140 -s 2222 -V
```

`/var/log/auth.log` trên Ubuntu ghi nhận liên tiếp các lần xác thực thất bại, ví dụ:

```text
Apr  9 08:01:41 Ubuntu sshd[31122]: PAM 5 more authentication failures; logname= uid=0 euid=0 tty=ssh ruser= rhost=192.168.31.216  user=sun
```

**Phát hiện:** rule **100200** (level 12) kích hoạt khi chuỗi sự kiện thuộc nhóm `authentication_failed` từ cùng một IP đạt ngưỡng `frequency="6"` trong `timeframe="60"` giây; khi tấn công tiếp diễn, rule **100201** (level 14, `frequency="12"`, `timeframe="120"`) nâng mức nghiêm trọng. Cả hai được map **T1110 — Brute Force** (tactic Credential Access).

![Hydra dò mật khẩu SSH từ Kali](../images/scenarios/01-ssh-bruteforce/kali-hydra-ssh.png)

*Hình 15. Tấn công SSH brute-force từ Kali Linux vào Ubuntu.*

![Alert 100200 và 100201 trên Wazuh Dashboard](../images/scenarios/01-ssh-bruteforce/wazuh-dashboard-alerts.png)

*Hình 16. Alert 100200 và 100201 trên Wazuh Dashboard.*

![Thông báo Slack cho rule 100200](../images/scenarios/01-ssh-bruteforce/slack-100200.png)

*Hình 17. Thông báo Slack cho rule 100200.*

![Thông báo Slack cho rule 100201](../images/scenarios/01-ssh-bruteforce/slack-100201.png)

*Hình 18. Thông báo Slack cho rule 100201.*

![Alert 100200 trong DFIR-IRIS](../images/scenarios/01-ssh-bruteforce/dfir-iris-100200.png)

*Hình 19. Alert 100200 trong DFIR-IRIS.*

![Alert 100201 trong DFIR-IRIS](../images/scenarios/01-ssh-bruteforce/dfir-iris-100201.png)

*Hình 20. Alert 100201 trong DFIR-IRIS.*

### 5.2 Kịch bản 2 — SQL injection vào DVWA

**Mục tiêu:** kiểm tra khả năng phát hiện tấn công ứng dụng web.

**Thực hiện:** từ terminal Kali, dùng `curl` lấy `user_token`, đăng nhập DVWA, đặt security level `low` rồi gửi payload tới endpoint `vulnerabilities/sqli/` (toàn bộ các bước trong [`02_dvwa_sqli.sh`](../scripts/attack-simulation/02_dvwa_sqli.sh)):

```bash
curl -s -b cookies.txt \
  "http://192.168.31.140:8080/DVWA/vulnerabilities/sqli/?id=1'%20OR%20'1'%3D'1&Submit=Submit"
```

Apache access log trên `debian-server` ghi nhận request độc hại; dòng log trong alert (gửi từ form DVWA trên trình duyệt của Kali):

```text
192.168.31.216 - - [09/Apr/2026:07:22:54 -0400] "GET /DVWA/vulnerabilities/sqli/?id=1%27+OR+%271%27%3D%271&Submit=Submit HTTP/1.1" 302 730 "http://192.168.31.140:8080/DVWA/vulnerabilities/sqli/" "Mozilla/5.0 (X11; Linux x86_64; rv:140.0) Gecko/20100101 Firefox/140.0"
```

**Phát hiện:** request tới `/dvwa/vulnerabilities/sqli/` được gom bởi rule 100710 (level 0, không sinh alert); rule **100711** (level 12) khớp mẫu payload SQLi (pcre2: `%27 OR %27x%27=%27x`, `UNION SELECT`, `information_schema`, `sleep(`, `benchmark(`) trong `/var/log/apache2/access.log` và được map **T1190 — Exploit Public-Facing Application** (Initial Access).

![Gửi request SQL injection bằng curl từ Kali](../images/scenarios/02-sql-injection/kali-curl-sqli.png)

*Hình 21. Gửi request SQL injection tới DVWA từ terminal Kali Linux.*

![Alert 100711 trên Wazuh Dashboard](../images/scenarios/02-sql-injection/wazuh-dashboard-alert.png)

*Hình 22. Alert 100711 trên Wazuh Dashboard.*

![Thông báo Slack cho rule 100711](../images/scenarios/02-sql-injection/slack-100711.png)

*Hình 23. Thông báo Slack cho rule 100711.*

![Alert 100711 trong DFIR-IRIS](../images/scenarios/02-sql-injection/dfir-iris-100711.png)

*Hình 24. Alert 100711 trong DFIR-IRIS.*

### 5.3 Kịch bản 3 — Tiến trình trái phép trên Windows

**Mục tiêu:** kiểm tra khả năng phát hiện tiến trình trái phép trên endpoint Windows.

**Thực hiện:** trên Windows Server 2022 (có Wazuh Agent và Sysmon), từ PowerShell sao chép `cmd.exe` vào `C:\Users\Public\` với tên `backdoor.exe` rồi chạy trực tiếp — mô phỏng kỹ thuật đổi tên công cụ hợp lệ và chạy từ thư mục không tin cậy để né cơ chế phát hiện thông thường:

```powershell
copy C:\Windows\System32\cmd.exe C:\Users\Public\backdoor.exe
Start-Process C:\Users\Public\backdoor.exe
```

**Phát hiện:** Sysmon ghi sự kiện tạo tiến trình gồm đường dẫn file thực thi, tên tiến trình, command line, tiến trình cha và tài khoản người dùng. Bên cạnh rule có sẵn 67027 (*A process was created*, level 3), custom rule **100002** (level 14) — *ALERT: Critical - Unauthorized Command Prompt started by abnormal process!* — kích hoạt và được map **T1059.003 — Windows Command Shell** (Execution).

![Tạo và chạy backdoor.exe trên Windows](../images/scenarios/03-unauthorized-process/windows-powershell-backdoor.png)

*Hình 25. Tạo và chạy tiến trình trái phép trên Windows.*

![Alert 67027 và 100002 trên Wazuh Dashboard](../images/scenarios/03-unauthorized-process/wazuh-dashboard-alerts.png)

*Hình 26. Alert 67027 và 100002 trên Wazuh Dashboard.*

![Thông báo Slack cho rule 100002](../images/scenarios/03-unauthorized-process/slack-100002.png)

*Hình 27. Thông báo Slack cho rule 100002 (nội dung event Sysmon dạng JSON).*

![Alert 100002 trong DFIR-IRIS](../images/scenarios/03-unauthorized-process/dfir-iris-100002.png)

*Hình 28. Alert 100002 trong DFIR-IRIS.*

### 5.4 Kịch bản 4 — Tệp nhị phân đáng ngờ (FIM + YARA)

**Mục tiêu:** kiểm tra khả năng phát hiện file đáng ngờ xuất hiện trên endpoint.

**Thực hiện:** trên Ubuntu, tạo `test1.bin` trong thư mục được giám sát rồi ghi thêm nội dung:

```bash
echo 'WAZUH_YARA_TEST_STRING' | sudo tee /opt/wazuh-yara-test/test1.bin >/dev/null
echo 'MORE_DATA' | sudo tee -a /opt/wazuh-yara-test/test1.bin >/dev/null
```

**Phát hiện:** khi file được tạo, FIM sinh **100721** (level 7); Active Response chạy YARA, file khớp rule `test_wazuh_yara` nên sinh **100723** (level 12, **T1204 — User Execution**). Khi file bị sửa, FIM sinh thêm **100720** (level 7) kèm thuộc tính thay đổi (kích thước 23 → 33 byte, mtime, md5, sha1, sha256), và YARA xác nhận lại nên 100723 kích hoạt lần nữa. Toàn bộ chuỗi chạy đúng như thiết kế ở mục 4.6.

![Tạo và sửa test1.bin trên Ubuntu](../images/scenarios/04-suspicious-binary/ubuntu-create-test-file.png)

*Hình 29. Tạo và sửa file test1.bin trong thư mục được giám sát.*

![Alert 100721, 100720, 100723 trên Wazuh Dashboard](../images/scenarios/04-suspicious-binary/wazuh-dashboard-alerts.png)

*Hình 30. Alert 100721, 100720 và 100723 trên Wazuh Dashboard.*

![Slack: file mới và kết quả YARA](../images/scenarios/04-suspicious-binary/slack-100721-100723.png)

*Hình 31. Slack: file mới (100721) và kết quả khớp YARA (100723).*

![Slack: file bị sửa và kết quả YARA](../images/scenarios/04-suspicious-binary/slack-100720-100723.png)

*Hình 32. Slack: file bị sửa (100720) và kết quả khớp YARA (100723).*

![DFIR-IRIS: alert 100723 và 100721](../images/scenarios/04-suspicious-binary/dfir-iris-100723-100721.png)

*Hình 33. DFIR-IRIS: alert 100723 và 100721.*

![DFIR-IRIS: alert 100723 và 100720](../images/scenarios/04-suspicious-binary/dfir-iris-100723-100720.png)

*Hình 34. DFIR-IRIS: alert 100723 và 100720.*

### 5.5 Kịch bản 5 — Tiến trình ẩn / rootkit

**Mục tiêu:** kiểm tra khả năng phát hiện tiến trình bị che giấu.

**Thực hiện:** trên Ubuntu, thư viện `libprocesshider` được nạp qua cơ chế `LD_PRELOAD` (`/etc/ld.so.preload`) để ẩn tiến trình có tên `evil_script.py`. Script [`run_hidden_test.sh`](../scripts/attack-simulation/run_hidden_test.sh) sao chép `/bin/sleep` thành `/tmp/evil_script.py`, chạy nền và lưu PID. Kiểm tra cho thấy tiến trình vẫn tồn tại trong `/proc` nhưng không xuất hiện trong `ps`:

```text
$ [ -d /proc/$PID ] && echo "OK: /proc/$PID exists" || echo "FAIL: /proc/$PID missing"
OK: /proc/14094 exists
$ ps -p $PID -o pid,ppid,user,comm,args
    PID    PPID USER     COMMAND         COMMAND
```

**Phát hiện:** `check_hidden_process_only.sh` phát hiện sai lệch giữa `/proc` và `ps` → **100832** (level 12, **T1014 — Rootkit**, tactic Defense Evasion); `check_hidden_technique_only.sh` phát hiện `libprocesshider` trong `/etc/ld.so.preload` và file thư viện trên hệ thống → **100833** (level 13, **T1574.006 — Dynamic Linker Hijacking**; tactic Persistence, Privilege Escalation, Defense Evasion). Cả hai alert hiển thị trên Dashboard và được đẩy sang Slack, DFIR-IRIS.

![Tiến trình có trong /proc nhưng không có trong ps](../images/scenarios/05-hidden-process/ubuntu-proc-vs-ps.png)

*Hình 35. Tiến trình evil_script.py tồn tại trong /proc nhưng không có trong đầu ra của ps.*

![Script run_hidden_test.sh](../images/scenarios/05-hidden-process/run-hidden-test-script.png)

*Hình 36. Nội dung script run_hidden_test.sh.*

![Alert 100832 và 100833 trên Wazuh Dashboard](../images/scenarios/05-hidden-process/wazuh-dashboard-alerts.png)

*Hình 37. Alert 100832 và 100833 trên Wazuh Dashboard.*

![Thông báo Slack cho rule 100833 và 100832](../images/scenarios/05-hidden-process/slack-100833-100832.png)

*Hình 38. Thông báo Slack cho rule 100833 và 100832.*

![Alert 100832 và 100833 trong DFIR-IRIS](../images/scenarios/05-hidden-process/dfir-iris-100832-100833.png)

*Hình 39. Alert 100832 và 100833 trong DFIR-IRIS.*

**Lần thử ban đầu.** Ảnh ngày 10/04/2026 trong thư mục [`early-iteration/`](../images/scenarios/05-hidden-process/early-iteration/) cho thấy rule 100832 khi đó nhận đầu ra của lệnh `check_unauth_process` — liệt kê mọi tiến trình — nên cảnh báo cả các tiến trình hệ thống hợp lệ như `systemd`, `kworker`. Ở cấu hình cuối, việc kiểm tra được tách thành hai script chuyên biệt nêu trên.

![Lần thử ban đầu: alert 100832 trên Dashboard](../images/scenarios/05-hidden-process/early-iteration/wazuh-dashboard-alert.png)

*Hình 40. Lần thử ban đầu: alert 100832 trên Wazuh Dashboard.*

![Lần thử ban đầu: Slack liệt kê cả tiến trình hợp lệ](../images/scenarios/05-hidden-process/early-iteration/slack-100832.png)

*Hình 41. Lần thử ban đầu: thông báo Slack liệt kê cả tiến trình hệ thống hợp lệ.*

### 5.6 Kịch bản 6 — Quét mạng

**Mục tiêu:** kiểm tra khả năng phát hiện hoạt động trinh sát mạng.

**Thực hiện:** từ Kali quét WAN của pfSense:

```bash
nmap -sS -sV -O -Pn -T4 192.168.31.140
```

**Phát hiện:** Suricata trên pfSense sinh cảnh báo `ET SCAN NMAP OS Detection Probe` (SID 1:2018489, Classification: Attempted Information Leak) và chuyển về Wazuh qua syslog → rule **100211** (level 12, **T1046 — Network Service Discovery**, tactic Discovery). Đồng thời xuất hiện **100210** (level 6) cho các cảnh báo Suricata khác, ví dụ `SURICATA ICMPv4 unknown code`, và **100220** (level 5) khi firewall chặn gói TCP SYN đi vào. Các alert này thuộc agent `000` (chính manager) với location `192.168.31.140` — tức nguồn syslog pfSense.

![Lệnh Nmap từ Kali](../images/scenarios/06-network-scan/kali-nmap.png)

*Hình 42. Quét mạng và dò dịch vụ bằng Nmap từ Kali Linux vào pfSense.*

![Alert 100211, 100210, 100220 trên Wazuh Dashboard](../images/scenarios/06-network-scan/wazuh-dashboard-alerts.png)

*Hình 43. Alert 100211, 100210 và 100220 trên Wazuh Dashboard.*

![Thông báo Slack cho rule 100211](../images/scenarios/06-network-scan/slack-100211.png)

*Hình 44. Thông báo Slack cho rule 100211.*

![Alert 100211 trong DFIR-IRIS](../images/scenarios/06-network-scan/dfir-iris-100211.png)

*Hình 45. Alert 100211 trong DFIR-IRIS.*

### 5.7 Thông báo tự động qua Slack và DFIR-IRIS

Trong cả sáu kịch bản, alert từ level 7 trở lên đều được chuyển kịp thời qua cả hai kênh. Thông báo Slack đến theo thời gian thực, giúp rút ngắn thời gian phát hiện và phản ứng mà không cần liên tục theo dõi Dashboard. Song song, DFIR-IRIS tự động tạo alert card để phục vụ điều tra tiếp theo. Nhờ vậy, hệ thống hỗ trợ trọn chu trình xử lý sự kiện — từ phát hiện ban đầu đến ghi nhận và điều tra — trong quy trình SOC.

### 5.8 Tổng hợp kết quả

**Bảng 13. Tổng hợp kết quả thực nghiệm**

| # | Kịch bản | Nguồn dữ liệu | Rule kích hoạt (level) | MITRE ATT&CK | Dashboard | DFIR-IRIS | Slack |
|---|---|---|---|---|---|---|---|
| 1 | SSH brute-force trên Ubuntu | `/var/log/auth.log` | 100200 (12), 100201 (14) | T1110 | Có | Có | Có |
| 2 | SQL injection vào DVWA | Apache access log trên `debian-server` | 100711 (12) | T1190 | Có | Có | Có |
| 3 | Tiến trình trái phép trên Windows | Sysmon, Windows Event Log | 100002 (14) | T1059.003 | Có | Có | Có |
| 4 | Tệp nhị phân đáng ngờ | FIM/syscheck, `active-responses.log`, YARA | 100721 (7), 100720 (7), 100723 (12) | T1204 | Có | Có | Có |
| 5 | Tiến trình ẩn / rootkit | Đầu ra script kiểm tra trên Ubuntu | 100832 (12), 100833 (13) | T1014, T1574.006 | Có | Có | Có |
| 6 | Quét mạng và dò dịch vụ | Suricata và filterlog của pfSense | 100211 (12), 100210 (6), 100220 (5) | T1046 | Có | Có | Có |

Toàn bộ chuỗi xử lý — thu thập log bởi agent, phân tích và tương quan ở manager, trực quan hóa trên Dashboard, tự động chuyển alert sang DFIR-IRIS và Slack — hoạt động đúng trong mọi kịch bản. Kết quả khẳng định tính khả thi của giải pháp cho giám sát ATTT tập trung ở hạ tầng quy mô nhỏ và vừa.

## 6. Đánh giá

### 6.1 So sánh với các nền tảng SIEM khác

**Bảng 14. So sánh giải pháp đã xây dựng với các nền tảng SIEM khác**

| Tiêu chí | Giải pháp trên Wazuh | ELK Stack | Splunk | IBM QRadar |
|---|---|---|---|---|
| Chi phí triển khai | Thấp, không phí bản quyền; chi phí chủ yếu là cấu hình và vận hành | Thấp/trung bình, nhưng phần bảo mật cần cấu hình thêm | Cao, nhất là khi khối lượng dữ liệu tăng | Cao, hướng tới doanh nghiệp lớn |
| Chuyên môn hóa ATTT | Cao: SIEM/XDR, IDS/HIDS, FIM, SCA, phát hiện lỗ hổng, tích hợp phân tích mối đe dọa | Thấp/trung bình: mạnh về xử lý và trực quan hóa log, không phải hệ thống ATTT chuyên dụng | Cao ở phân tích và correlation, đặc biệt với dữ liệu lớn | Rất cao: correlation phát triển, phân tích hành vi, ưu tiên hóa sự cố |
| Tốc độ triển khai | Trung bình; dựng được lab mà không cần mua bản quyền | Trung bình; dựng nhanh nhưng chức năng bảo mật cần cấu hình thêm | Nhanh hơn ở hạ tầng trưởng thành, phụ thuộc bản quyền và kiến trúc | Thường nhanh ở tổ chức lớn có đủ nguồn lực và chuyên gia |
| Cơ chế bảo mật dựng sẵn | Có sẵn | Phần lớn không có, phải bổ sung | Tùy module và cấu hình | Có sẵn, rất phát triển |
| Tự động hóa ứng phó | Qua tích hợp Slack và DFIR-IRIS | Thường cần connector ngoài và logic bổ sung | Có, chủ yếu trong hệ sinh thái thương mại | Hỗ trợ tốt trong môi trường doanh nghiệp |
| Độ linh hoạt tùy biến | Cao | Rất cao | Trung bình | Trung bình |
| Phạm vi phù hợp | Tổ chức vừa và nhỏ, lab đào tạo, triển khai thử nghiệm | Phân tích log, dashboard, observability | Hạ tầng lớn, dữ liệu không đồng nhất | SOC doanh nghiệp lớn có quy trình trưởng thành |

Giải pháp đã xây dựng nằm giữa các nền tảng phân tích log đa dụng và SIEM doanh nghiệp đầy đủ chức năng. So với ELK Stack, nó chuyên về bảo mật ngay từ mức cơ bản: phát hiện xâm nhập, kiểm soát toàn vẹn file, kiểm tra cấu hình và phát hiện lỗ hổng đều có sẵn. So với IBM QRadar và Splunk, chiều sâu phân tích và correlation hành vi kém hơn, nhưng tổng chi phí sở hữu thấp hơn nhiều — yếu tố quyết định với tổ chức ngân sách hạn chế.

### 6.2 Ưu điểm

- Không phí bản quyền, toàn bộ thành phần là mã nguồn mở và chạy được trên một máy vật lý.
- Bao phủ cả tầng host (Windows, Linux), ứng dụng web và tầng mạng (pfSense, Suricata).
- Phát hiện đúng cả sáu loại tấn công mô phỏng, có mapping MITRE ATT&CK.
- Kết hợp thông báo realtime (Slack) và quản lý sự cố (DFIR-IRIS), tiến gần mô hình SOC thực tế.
- Cấu hình, rule và script được tách file rõ ràng, dễ tái lập.

### 6.3 Hạn chế và hướng cải tiến

- Phụ thuộc vào việc viết và tinh chỉnh rule thủ công; đòi hỏi quản trị viên có trình độ chuyên môn cao hơn.
- Chiều sâu phân tích tích hợp (UBA, correlation nhiều bước) kém các nền tảng enterprise.
- Ngưỡng level, `frequency` và `timeframe` được tinh chỉnh cho lab; môi trường thật cần xây dựng baseline và đo false positive trên dữ liệu thực tế.
- Script phát hiện tiến trình ẩn dựa vào file PID do kịch bản thử nghiệm tạo ra. Khi triển khai thực tế cần so sánh toàn bộ `/proc` với đầu ra của `ps` (hoặc dùng công cụ chuyên dụng như `unhide`) kèm danh sách loại trừ, tránh lặp lại tình trạng false positive như ở lần thử ban đầu.
- Severity của alert trong DFIR-IRIS chưa phản ánh đúng mức nghiêm trọng (alert level 12 hiển thị *Low*, level 7 hiển thị *Unspecified*) và classification luôn là *Abusive-Content: spam*; nên chỉnh ánh xạ `rule.level` → severity và classification theo nhóm rule trong script tích hợp.
- Regex của rule 100711 nhận dấu nháy ở dạng URL-encode (`%27`); nên bổ sung dạng nháy thô `'`, mã hóa kép và các mẫu payload SQLi phổ biến khác để giảm khả năng bỏ sót.
- Secret (API key, webhook URL, mật khẩu DFIR-IRIS) nên được quản lý tập trung thay vì ghi trực tiếp trong file cấu hình.

## 7. Kết luận

Đồ án đã đạt mục tiêu đề ra: xây dựng hệ thống giám sát ATTT lớp SIEM trên nền tảng Wazuh, phân tích tập trung sự kiện và tự động hóa xử lý sự cố để nâng cao hiệu quả phát hiện và ứng phó mối đe dọa an ninh mạng.

Ở phần lý thuyết, đồ án đã phân tích các cách tiếp cận giám sát ATTT và ứng dụng công cụ SIEM, khảo sát kiến trúc và chức năng của Wazuh, đồng thời chỉ ra sự cần thiết của hệ thống thu thập, xử lý và tương quan sự kiện tập trung cho hạ tầng tổ chức nhỏ; từ đó xác định yêu cầu và thành phần của hệ thống.

Ở phần thực hành, đồ án đã thiết kế và triển khai lab gồm Wazuh Server, agent trên Windows Server 2022, Ubuntu 22.04 và Debian, firewall pfSense tích hợp IDS Suricata, web server DVWA và máy tấn công Kali Linux; cấu hình xử lý nhiều nguồn telemetry (Sysmon, log Windows và Linux, Apache log, sự kiện Suricata, dữ liệu FIM và kết quả quét YARA). Thực nghiệm xác nhận hệ thống phát hiện được SSH brute-force, SQL injection, tiến trình trái phép, tệp nhị phân đáng ngờ, tiến trình ẩn và hoạt động rootkit, cũng như quét mạng.

Giá trị thực tiễn của đồ án là một lab có thể tái lập để mô phỏng mối đe dọa, luyện tập kịch bản phát hiện tấn công và minh họa khả năng của SIEM cho hạ tầng tổ chức nhỏ. Hướng phát triển tiếp theo:

- mở rộng nguồn telemetry và phạm vi giám sát;
- bổ sung cơ chế ứng phó tự động (Active Response chặn IP, cô lập host);
- nâng cao độ chính xác của correlation và giảm false positive;
- tích hợp sâu hơn với nền tảng quản lý sự cố (tự động tạo case, playbook).

## Phụ lục A. Cấu trúc repo và vị trí triển khai

| File trong repo | Vị trí trên hệ thống | Ghi chú |
|---|---|---|
| `configs/wazuh-manager/ossec.conf` | `/var/ossec/etc/ossec.conf` (manager) | Đã thay API key và webhook bằng placeholder |
| `configs/wazuh-manager/decoders/local_decoder.xml` | `/var/ossec/etc/decoders/local_decoder.xml` | |
| `configs/wazuh-manager/rules/*.xml` | `/var/ossec/etc/rules/` | 8 file rule theo kịch bản |
| `configs/agents/windows-server-2022/ossec.conf` | `C:\Program Files (x86)\ossec-agent\ossec.conf` | Agent `WIN` |
| `configs/agents/ubuntu-22.04/ossec.conf` | `/var/ossec/etc/ossec.conf` (agent) | Agent `UBU` |
| `configs/agents/debian13-dvwa/ossec.conf` | `/var/ossec/etc/ossec.conf` (agent) | Agent `debian-server` |
| `configs/dfir-iris/.env.example` | `iris-web/.env` | Mật khẩu và secret thay bằng `change_me` |
| `configs/network/` | `/etc/netplan/`, `/etc/network/interfaces` | IP tĩnh của Ubuntu và Debian |
| `scripts/agent-ubuntu/yara_scan.sh` | `/var/ossec/active-response/bin/yara_scan.sh` | Active Response |
| `scripts/agent-ubuntu/check_hidden_*.sh` | `/usr/local/bin/` | Chạy bởi `full_command` |
| `scripts/attack-simulation/` | Kali, Windows, Ubuntu | Lệnh của sáu kịch bản |
| `diagrams/*.drawio` | — | Mở bằng diagrams.net |

## Phụ lục B. MITRE ATT&CK được phát hiện

| Technique | Tên | Tactic | Rule |
|---|---|---|---|
| T1110 | Brute Force | Credential Access | 100200, 100201 |
| T1190 | Exploit Public-Facing Application | Initial Access | 100711 |
| T1059.003 | Command and Scripting Interpreter: Windows Command Shell | Execution | 100002 |
| T1204 | User Execution | Execution | 100723 |
| T1014 | Rootkit | Defense Evasion | 100832 |
| T1574.006 | Hijack Execution Flow: Dynamic Linker Hijacking | Persistence, Privilege Escalation, Defense Evasion | 100833 |
| T1046 | Network Service Discovery | Discovery | 100211, 100221 |

## Tài liệu tham khảo

1. iTG Technologies. The crucial role of security monitoring. URL: <https://www.itg.uk.com/services/cyber-security>
2. Check Point Software. Cyber Security Monitoring: Understand the Key Components. URL: <https://www.checkpoint.com/cyber-hub/network-security/what-are-security-management-platforms/what-is-network-security-management/network-security-monitoring/>
3. Gurucul. What is SIEM in Cyber Security? URL: <https://gurucul.com>
4. CloudSEK. What Is Cyber Security Monitoring? URL: <https://www.cloudsek.com/knowledgebase>
5. SecHard. The Real Costs of Manual Security Management: Time, Risks, and Resources. URL: <https://sechard.com/blog/the-real-costs-of-manual-security-management-time-risks-and-resources/>
6. Swimlane. Top Four Causes of Unsustainable Security Operations, 2023. URL: <https://swimlane.com/blog/top-4-causes-of-unsustainable-security-operations-2/>
7. Rathore H. Securing Distributed Systems: Challenges and Innovations in Network Defense // JETIR, 2023, Vol. 10, Issue 12.
8. Dragos. What You Need in ICS Network Visibility & Monitoring Software. URL: <https://hub.dragos.com/guide/ot-network-visibility-monitoring-buyers-guide>
9. National Cyber Security Centre. Logging and protective monitoring. URL: <https://www.ncsc.gov.uk/>
10. Microsoft Security. What Is SIEM? URL: <https://www.microsoft.com/en-gb/security/business/security-101/what-is-siem>
11. Kent K., Souppaya M. Guide to Computer Security Log Management. NIST SP 800-92, 2006.
12. Admass W.S., Munaye Y.Y., Diro A.A. Cyber security: State of the art, challenges and future directions // Cyber Security and Applications, 2024, Vol. 2, Art. 100031. DOI: 10.1016/j.csa.2023.100031
13. Theori. The True Cost of Siloed Security Tools, 2024. URL: <https://theori.io/blog>
14. Splunk. SIEM: Security Information & Event Management Explained, 2025. URL: <https://www.splunk.com/>
15. Gupta R. Security Monitoring with Wazuh. Birmingham: Packt Publishing, 2024.
16. SentinelOne. 10 Cyber Security Trends For 2026. URL: <https://www.sentinelone.com/cybersecurity-101/>
17. CISA. Cybersecurity Incident & Vulnerability Response Playbooks, 2021. URL: <https://www.cisa.gov>
18. Cichonski P., Millar T., Scarfone K., Grance T. Computer Security Incident Handling Guide. NIST SP 800-61 Rev. 2, 2012. DOI: 10.6028/NIST.SP.800-61r2
19. Imaneakhamal. Into the SIEM Architecture and Data Flow // Medium. URL: <https://medium.com/>
20. ENISA. ENISA Threat Landscape 2025. URL: <https://www.enisa.europa.eu/>
21. Nieles M., Dempsey K., Pillitteri V.Y. An Introduction to Information Security. NIST SP 800-12 Rev. 1, 2017. DOI: 10.6028/NIST.SP.800-12r1
22. CREST. What is a Security Operations Centre? URL: <https://www.crest-approved.org/>
23. AlienVault. How to build a Security Operations Center (on a budget). URL: <https://www.alienvault.com/>
24. World Economic Forum. Global Cybersecurity Outlook 2026. Geneva, 2026. URL: <https://www.weforum.org/>
25. Airbus Protect. MDR, SOC, EDR, XDR, SOAR and SIEM — what does it mean? URL: <https://www.protect.airbus.com/insights/blog/>
