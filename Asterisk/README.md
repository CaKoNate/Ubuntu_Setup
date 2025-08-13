# Asterisk VoIP Installation Guide for Ubuntu

## Overview
This guide provides step-by-step instructions for installing and configuring Asterisk on Ubuntu to create a complete VoIP system with advanced features including group calling, messaging, call blocking, and missed call notifications.

**Important Note:** This guide is specifically designed for **Asterisk 16.2.1**. If you install the latest version of Asterisk, some commands and configurations may not work as expected because newer versions prioritize PJSIP over traditional SIP, which may cause compatibility issues with the configurations provided in this guide. For guaranteed compatibility, it's recommended to use Asterisk 16.2.1.

## System Requirements
- Ubuntu 18.04 LTS or later
- Minimum 2GB RAM
- 20GB free disk space
- Root or sudo access
- Internet connection

## Installation

### 1. Update System and Install Dependencies
```bash
sudo apt update && sudo apt upgrade -y
sudo apt install -y build-essential wget libedit-dev libjansson-dev libxml2-dev uuid-dev libsqlite3-dev pkg-config
```

### 2. Download and Install Asterisk 16.2.1
```bash
sudo wget http://downloads.asterisk.org/pub/telephony/asterisk/releases/asterisk-16.2.1.tar.gz
sudo tar xvfz asterisk-16.2.1.tar.gz
cd asterisk-16.2.1/
sudo contrib/scripts/get_mp3_source.sh
sudo contrib/scripts/install_prereq install
sudo ./configure --libdir=/usr/lib64 --with-pjproject-bundled
sudo make menuselect
sudo make && sudo make install
sudo make samples
sudo make config
sudo ldconfig
```

### 3. Start Asterisk for First Time
Start Asterisk under root privileges:
```bash
sudo asterisk
```

**Important:** Do not close the terminal after running the above command. Open a new terminal and run:
```bash
sudo asterisk -r
```

This will connect you to the Asterisk CLI where you can manage and monitor the system.

## Configuration

**Note:** This configuration is optimized for Asterisk 16.2.1 and uses both traditional SIP and PJSIP configurations for maximum compatibility.

### Edit Configuration Files
Open and edit the following configuration files:

```bash
sudo gedit /etc/asterisk/pjsip.conf
sudo gedit /etc/asterisk/extensions.conf  
sudo gedit /etc/asterisk/voicemail.conf
```

**Copy the content for these 3 files from my Git repository** and paste them into the respective files above.

### Reload Asterisk Configuration
After editing the configuration files, connect to Asterisk CLI and reload:

```bash
sudo asterisk -rvvvv
```

In the Asterisk CLI, run:
```
reload
```

Then check if peers are registered:
```
sip show peers
```

### Download and Configure SIP Client
1. Download **MicroSIP** from: https://www.microsip.org/
2. Install and open MicroSIP
3. Configure the account settings as shown in the example:
   - **Account Name**: 7001
   - **SIP Server**: 192.168.204.137 (your server IP)
   - **Username**: 7001
   - **Domain**: 192.168.204.137 (your server IP)  
   - **Login**: 7001
   - **Password**: **** (your configured password)
   - **Transport**: UDP
   - **Register Refresh**: 300
   - **Keep-Alive**: 15

4. Click **Save** to register the account

## Service Management

### Start and Enable Asterisk
```bash
sudo systemctl start asterisk
sudo systemctl enable asterisk
sudo systemctl status asterisk
```

### Restart Asterisk
```bash
sudo systemctl restart asterisk
```

### Asterisk CLI Access
```bash
sudo asterisk -rvvv
```

## Testing and Usage

**Important Note:** When running `sip show endpoints`, you must see extensions 7001 and 7002 listed. When adding accounts in MicroSIP, the account should show as "online". If it shows "no found", the configuration is incorrect.

### 🎯 VoIP System Features Implementation

### ✅ 1. Group Calling
Call multiple people simultaneously using paging or ring groups.

**Configuration (extensions.conf):**
```ini
exten => 700,1,Dial(SIP/7001&SIP/7002,20)
exten => 700,2,Hangup()
```
➡ Dial 700, both 7001 and 7002 will ring simultaneously for 20 seconds.

### ✅ 2. Individual Calling
**Recommended simplified dialplan for extensions:**
```ini
exten => _7XXX,1,Dial(SIP/${EXTEN},20)
exten => _7XXX,n,Voicemail(${EXTEN}@main,u)
exten => _7XXX,n,Hangup()
```

### ✅ 3. Messaging
To send/receive SIP messages, enable textsupport in Asterisk and use softphones that support SIP MESSAGE (like Linphone, Jami, or Zoiper Pro).

**Enable message support in sip.conf:**
```ini
[7001]
...
type=friend
host=dynamic
secret=7001
context=internal
...
; Add this line for Asterisk 16+
accept_outofcall_message=yes
auth_message_requests=yes
```

**Dialplan for messaging (extensions.conf):**
```ini
[internal]
exten => _7XXX,message,MessageSend(sip:${EXTEN},${MESSAGE(from)})
same => n,Hangup()
```

### ✅ 4. Call Blocking (Departments cannot call Director back)
Assuming:
- Director is extension 7001
- Department is 7002 (or group of other extensions)

Director can call anyone, but others cannot call director back.

**Configuration in extensions.conf:**
```ini
[internal]
; Director calls freely
exten => 7002,1,Dial(SIP/7002,20)
exten => 7002,n,Hangup()

; Others trying to call 7001 (director)
exten => 7001,1,NoOp(Check who is calling)
 same => n,Set(CALLER=${CALLERID(num)})
 same => n,GotoIf($["${CALLER}" = "7002"]?blocked:allowed)
 same => n(blocked),Playbook(vm-sorry)
 same => n,Hangup()
 same => n(allowed),Dial(SIP/7001,20)
 same => n,Hangup()
```

### ✅ 5. Send Missed Calls to Gmail (Voicemail Email)
When there's voicemail, Asterisk calls a script that logs email content to `/var/log/fake_voicemail.log`, simulating the email sending process.

**Step 1: Create fake sendmail script**
```bash
sudo nano /usr/local/bin/fake_sendmail.sh
```

**Script content:**
```bash
#!/bin/bash
LOGFILE="/var/log/fake_voicemail.log"
TIMESTAMP=$(date)
echo "==================" >> "$LOGFILE"
echo "FAKE Voicemail at $TIMESTAMP" >> "$LOGFILE"
# Filter important lines in 24h in base64/audio file
grep -E "To:|Subject:|You have a missed call" >> "$LOGFILE"
echo "_______________" >> "$LOGFILE"
echo "Audio file: msgXXXX.wav (base64 content not displayed)" >> "$LOGFILE"
echo "_______________" >> "$LOGFILE"
```

**Make script executable:**
```bash
sudo chmod +x /usr/local/bin/fake_sendmail.sh
```

**Step 2: Configure voicemail.conf to use fake script**
```bash
sudo nano /etc/asterisk/voicemail.conf
```

**Configuration:**
```ini
[general]
format=wav
serveremail=voip@fake.local
attach=yes
emailbody=You have a missed call from ${CALLERID} at ${VM_DATE}
emailsubject=Missed call to mailbox ${VM_MAILBOX}
mailcmd=/usr/local/bin/fake_sendmail.sh

[main]
7001 => 1234,Nguyen Binh,binhn7468@gmail.com
7002 => 1234,Phong,phong@example.com
```

**Step 3: Reload Asterisk**
```bash
sudo asterisk -rx "voicemail reload"
```

**Test:**
1. Call from 7001 to 7002
2. Don't answer → voicemail
3. Check log:
```bash
sudo cat /var/log/fake_voicemail.log
```

## Firewall Configuration
```bash
sudo ufw allow 5060/udp
sudo ufw allow 10000:20000/udp
sudo ufw reload
```

## Troubleshooting

### Check Asterisk Status
```bash
sudo asterisk -rvvv
core show endpoints
pjsip show endpoints
core show channels
```

### View Logs
```bash
sudo tail -f /var/log/asterisk/messages
sudo tail -f /var/log/asterisk/full
```

### Common Issues
1. **Registration Failed**: Check firewall settings and SIP credentials
2. **No Audio**: Verify RTP port ranges and NAT configuration
3. **Email Not Working**: Check Postfix configuration and DNS settings
4. **Call Blocking Not Working**: Verify dialplan logic and caller ID detection

## Security Recommendations
1. Change default passwords
2. Implement fail2ban for SIP attacks
3. Use TLS encryption for SIP signaling
4. Restrict access to management interfaces
5. Regular security updates

## Additional Features
- Call recording
- Call queues
- Interactive Voice Response (IVR)
- Integration with CRM systems
- Mobile app integration

## Support
For additional support and advanced configurations, consult:
- Asterisk 16 documentation: https://wiki.asterisk.org/wiki/display/AST/Asterisk+16+Documentation
- Asterisk documentation: https://docs.asterisk.org/
- Community forums: https://community.asterisk.org/
- Commercial support options

**Version Compatibility Warning:** If you decide to use a different version of Asterisk (especially newer versions), be prepared to:
- Modify configuration files according to the version-specific syntax
- Update SIP configurations as newer versions may deprecate traditional SIP in favor of PJSIP
- Adjust dialplan syntax and function calls
- Verify module availability and dependencies