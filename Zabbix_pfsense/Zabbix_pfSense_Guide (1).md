# 🧩 PART 1 – INSTALL AND DEPLOY ZABBIX TO MONITOR PFSENSE

## 🎯 Objective

- Install **Zabbix Server** on **Ubuntu LAN** (e.g., `192.168.1.10`)
- Install **Zabbix Agent** on **pfSense** (e.g., `192.168.1.1`)
- Monitor **CPU, RAM, WAN/LAN traffic, and pfSense uptime**

---

## 1️⃣ Environment Setup

| Component      | IP              | Role                                  |
|------------------|-----------------|-------------------------------------------|
| Ubuntu Server    | 192.168.1.10  | Zabbix Server                             |
| pfSense          | 192.168.1.1    | Firewall + Zabbix Agent + OpenVPN         |
| Client           | Internet / External Laptop | Remote VPN Access               |

---
![](./images/image_21.png)

## 2️⃣ Install Zabbix Server on Ubuntu

### 🔹 Step 1: Update the system
```bash
sudo apt update && sudo apt upgrade -y
```

### 🔹 Step 2: Install Zabbix from the official repository
```bash
wget https://repo.zabbix.com/zabbix/6.4/ubuntu/pool/main/z/zabbix-release/zabbix-release_6.4-1+ubuntu$(lsb_release -rs)_all.deb
sudo dpkg -i zabbix-release_6.4-1+ubuntu*.deb
sudo apt update
```

### 🔹 Step 3: Install required packages
```bash
sudo apt install zabbix-server-mysql zabbix-frontend-php zabbix-apache-conf zabbix-sql-scripts zabbix-agent mysql-server -y
```

### 🔹 Step 4: Create the Zabbix database
```bash
sudo mysql -uroot -p
```

Inside MySQL:
```sql
CREATE DATABASE zabbix CHARACTER SET utf8mb4 COLLATE utf8mb4_bin;
CREATE USER 'zabbix'@'localhost' IDENTIFIED BY 'zabbixpass';
GRANT ALL PRIVILEGES ON zabbix.* TO 'zabbix'@'localhost';
FLUSH PRIVILEGES;
EXIT;
```

### 🔹 Step 5: Import schema
```bash
zcat /usr/share/zabbix-sql-scripts/mysql/server.sql.gz | mysql -uzabbix -pzabbixpass zabbix
```

### 🔹 Step 6: Configure Zabbix Server
Open file:
```bash
sudo nano /etc/zabbix/zabbix_server.conf
```
Edit the line:
```
DBPassword=zabbixpass
```
![](./images/image_3.png)

### 🔹 Step 7: Enable and start services
```bash
sudo systemctl restart zabbix-server zabbix-agent apache2
sudo systemctl enable zabbix-server zabbix-agent apache2
```
![](./images/image_1.png)

### 🔹 Step 8: Access the Web UI
Open your browser → [http://192.168.10.100/zabbix](http://192.168.10.100/zabbix)

**Default Login:**
```
Username: Admin
Password: zabbix
```
![](./images/image_2.png)

---

## 3️⃣ Configure Zabbix Agent on pfSense

### 🔹 Step 1: Install package
- Go to **System → Package Manager → Available Packages**
- Search for **“Zabbix Agent”**
- Install the version matching the server (e.g., Zabbix 6.4)
![](./images/image_4.png)

### 🔹 Step 2: Configure Agent
Go to **Services → Zabbix Agent → Settings**

| Configuration Field | Value |
|-----------------|----------|
| Enable Zabbix Agent | ✅ |
| Listen IP | 0.0.0.0 |
| Server | 192.168.10.100 |
| ServerActive | 192.168.10.100 |
| Hostname | pfSense |
| Listen Port | 10050 |

→ **Save and Restart the Zabbix Agent Service.**
![](./images/image_5.png)

### 🔹 Step 3: Add host in Zabbix Web
Go to **Zabbix Web → Configuration → Hosts → Create Host**

| Field | Value |
|---------|----------|
| Hostname | pfSense |
| Groups | Network Devices |
| Agent interface | 192.168.10.1:10050 |
| Template | Template OS Linux / Template Net pfSense |

→ **Save** → wait a few minutes → you should see a **“green Z”** (online).

---
![](./images/image_6.png)
## ✅ Expected Results
- Zabbix displays pfSense metrics: **CPU %, RAM, network throughput, uptime**
- You can create **graphs monitoring WAN/LAN traffic**
![](./images/image_7.png)
---

# 🔐 PART 2 – DEPLOY OPENVPN ON PFSENSE (REMOTE SSH FROM THE INTERNET)

## 🎯 Objective
When outside the LAN, use **OpenVPN** to connect to pfSense and **SSH into the Ubuntu LAN server using PuTTY.**

---

## 1️⃣ Enable OpenVPN Server on pfSense

### 🔹 Step 1: Open menu
`VPN → OpenVPN → Wizards`

### 🔹 Step 2: Create CA (Certificate Authority)
- Create new CA  
  - Name: **MyVPN_CA**  
  - Common Name: **pfSenseCA**
![](./images/image_8.png)

### 🔹 Step 3: Create Server Certificate
- Create new certificate: **pfSenseVPN_Server**

### 🔹 Step 4: Select Interface
| Parameter | Value |
|----------|----------|
| Interface | WAN |
| Protocol | UDP |
| Port | 1194 |
| Tunnel Network | 10.8.0.0/24 |
| Local Network | 192.168.10.0/24 |
| Allow clients to access server LAN | ✅ |
| DNS Server | 192.168.10.1 |

→ **Finish wizard → Apply.**

---
![](./images/image_9.png)

## 2️⃣ Create VPN User
Go to **System → User Manager → Add**

| Field | Value |
|--------|----------|
| Username | vpnuser |
| Password | 123456 |
| Enable user certificate | ✅ → Add a new certificate for this user |

---

![](./images/image_10.png)

## 3️⃣ Download Client Configuration File
Go to **VPN → OpenVPN → Client Export**

- Choose user: **vpnuser**
- Download file: `pfSense-UDP4-1194-vpnuser-config.ovpn`

---
![](./images/image_11.png)

## 4️⃣ Install and Configure Client on External Device

### 🔸 Windows
1. Install **OpenVPN GUI**  
Download OpenVPN GUI from the [official website](https://openvpn.net/community/).

2. Copy the `.ovpn` file to:  
   ```
   C:\Program Files\OpenVPN\config
   ```
![](./images/image_12.png)

3. Run **OpenVPN GUI → Run as Administrator → Connect**
![](./images/image_13.png)
![](./images/image_14.png)

If you see “Connected” → check IP:
```bash
ipconfig
```
You should get IP **10.8.0.x**

---
![](./images/image_15.png)

## 5️⃣ Verify Connection
On the client (after connecting to VPN):
```bash
ping 10.8.0.1   # Server IP
```
![](./images/image_16.png)

If the ping is successful → you are now inside the LAN ✅  
Then open **PuTTY → SSH → 192.168.1.10**  
→ Successfully log in to Ubuntu 🎉

---
![](./images/image_17.png)

### ⚠️ Important Notes (Troubleshooting Tips)

- **Windows client with dual network adapters:**  
  If your Windows client uses **two network adapters** (one **NAT** and one **Local**, e.g., `192.168.1.x`), the **return path** of the UDP packets may be routed incorrectly, causing the error:  
  ```
  TLS key negotiation failed to occur within 60 seconds (check your network connectivity)
  TLS handshake failed
  ```
👉 **Solution:** Disable the **NAT network adapter** before connecting to OpenVPN.

- **Firewall Rules:**  
  Ensure your **pfSense firewall rules** allow **ICMP (ping)** and **OpenVPN traffic** through the WAN and LAN interfaces.
![](./images/image_20.png)
- **Check OpenVPN Interface:**  
  Verify that the **interface `ovpns1`** (or similar) exists.  
  If it’s missing, **assign it** immediately under **Interfaces → Assignments**, then **restart the OpenVPN service**.
![](./images/image_18.png)
- **Verify Connection Status:**  
  Go to **Status → OpenVPN** on pfSense.  
  You should see the **client listed as “Connected”** when the VPN link is established successfully.
![](./images/image_19.png)

## 🧾 Summary of Results
- ✅ Zabbix successfully monitors pfSense (CPU, RAM, network)
- ✅ OpenVPN works → remote SSH from the Internet into LAN
- ✅ Completed deployment and monitoring requirements of the internal network

---
📆 **Network Security Lab Project – Zabbix & OpenVPN on pfSense**
