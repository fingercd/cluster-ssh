# Server Security Hardening Checklist

Quick-reference checklist for securing a Linux server. Run each check, fix issues found.

---

## 1. SSH Hardening

### 1.1 Disable Password Authentication
```bash
# Check current setting
grep "PasswordAuthentication" /etc/ssh/sshd_config

# Fix: Edit /etc/ssh/sshd_config
PasswordAuthentication no
ChallengeResponseAuthentication no
```

### 1.2 Disable Root Login
```bash
# Check
grep "PermitRootLogin" /etc/ssh/sshd_config

# Fix
PermitRootLogin no
```

### 1.3 Change Default Port (Optional)
```bash
# Check
grep "^Port " /etc/ssh/sshd_config

# Fix: Change to non-standard port (e.g., 2222)
Port 2222
```

### 1.4 Limit SSH Users
```bash
# Allow only specific users
AllowUsers deploy admin
# Or use AllowGroups
AllowGroups ssh-users
```

### 1.5 Key-Based Authentication Only
```bash
PubkeyAuthentication yes
AuthorizedKeysFile .ssh/authorized_keys
```

### 1.6 Restart SSH
```bash
sudo systemctl restart sshd
```

> Test new SSH settings in a separate session before closing your current one!

---

## 2. Firewall

### 2.1 UFW (Ubuntu/Debian)
```bash
# Status
sudo ufw status verbose

# Enable with defaults
sudo ufw default deny incoming
sudo ufw default allow outgoing
sudo ufw allow ssh        # or: sudo ufw allow 2222/tcp
sudo ufw allow http
sudo ufw allow https
sudo ufw enable
```

### 2.2 firewalld (CentOS/RHEL)
```bash
# Status
sudo firewall-cmd --state
sudo firewall-cmd --list-all

# Enable
sudo systemctl enable firewalld
sudo systemctl start firewalld

# Add services
sudo firewall-cmd --permanent --add-service=ssh
sudo firewall-cmd --permanent --add-service=http
sudo firewall-cmd --permanent --add-service=https
sudo firewall-cmd --reload
```

### 2.3 iptables (Manual)
```bash
# View rules
sudo iptables -L -n -v

# Basic rules
sudo iptables -A INPUT -i lo -j ACCEPT
sudo iptables -A INPUT -m state --state ESTABLISHED,RELATED -j ACCEPT
sudo iptables -A INPUT -p tcp --dport 22 -j ACCEPT
sudo iptables -A INPUT -p tcp --dport 80 -j ACCEPT
sudo iptables -A INPUT -p tcp --dport 443 -j ACCEPT
sudo iptables -A INPUT -j DROP

# Save
sudo iptables-save > /etc/iptables/rules.v4
```

---

## 3. Fail2Ban

### 3.1 Install
```bash
sudo apt install -y fail2ban     # Debian/Ubuntu
sudo yum install -y fail2ban     # CentOS/RHEL
```

### 3.2 Configure
```bash
# Create local config
sudo cp /etc/fail2ban/jail.conf /etc/fail2ban/jail.local

# Edit /etc/fail2ban/jail.local
[DEFAULT]
bantime = 3600
findtime = 600
maxretry = 5

[sshd]
enabled = true
port = ssh
filter = sshd
logpath = /var/log/auth.log
maxretry = 3
```

### 3.3 Enable and Check
```bash
sudo systemctl enable fail2ban
sudo systemctl start fail2ban
sudo fail2ban-client status
sudo fail2ban-client status sshd
```

### 3.4 Unban IP
```bash
sudo fail2ban-client set sshd unbanip 192.168.1.100
```

---

## 4. System Updates

### 4.1 Enable Automatic Security Updates (Ubuntu)
```bash
sudo apt install -y unattended-upgrades
sudo dpkg-reconfigure -plow unattended-upgrades
```

### 4.2 Check Pending Updates
```bash
# Ubuntu/Debian
apt list --upgradable 2>/dev/null

# CentOS/RHEL
sudo yum check-update
```

### 4.3 Last Update Check
```bash
# Check when packages were last updated
stat /var/cache/apt/pkgcache.bin 2>/dev/null | grep Modify
# or
rpm -qa --last | head -10
```

---

## 5. User & Permission Audit

### 5.1 Users with UID 0 (Root-level)
```bash
awk -F: '$3 == 0 {print $1}' /etc/passwd
```
> Should only show `root`

### 5.2 Users with Empty Passwords
```bash
awk -F: '($2 == "" || $2 == "!") {print $1}' /etc/shadow 2>/dev/null
```
> Should return nothing

### 5.3 Sudo Users
```bash
grep -E '^sudo|^wheel' /etc/group
```

### 5.4 Recently Modified System Files
```bash
find /etc -type f -mtime -7 -ls 2>/dev/null
```

### 5.5 World-Writable Files
```bash
find / -xdev -type f -perm -0002 2>/dev/null | head -20
```

### 5.6 SUID/SGID Files
```bash
find / -xdev \( -perm -4000 -o -perm -2000 \) -type f 2>/dev/null | head -20
```

---

## 6. Service Audit

### 6.1 Running Services
```bash
systemctl list-units --type=service --state=running
```

### 6.2 Listening Ports
```bash
ss -tulnp
```

### 6.3 Disable Unnecessary Services
```bash
# Example: disable if not needed
sudo systemctl disable --now cups        # Print server
sudo systemctl disable --now avahi-daemon # mDNS
sudo systemctl disable --now bluetooth   # Bluetooth
```

---

## 7. Logging & Monitoring

### 7.1 Ensure rsyslog is Running
```bash
sudo systemctl status rsyslog
```

### 7.2 Log Rotation
```bash
cat /etc/logrotate.conf
```

### 7.3 Check for Log Tampering
```bash
# Compare log file sizes with what's expected
ls -la /var/log/auth.log /var/log/syslog
```

### 7.4 Audit Logs (auditd)
```bash
# Install
sudo apt install -y auditd

# Check status
sudo systemctl status auditd

# View recent events
sudo ausearch -ts recent
```

---

## 8. Network Security

### 8.1 IP Forwarding
```bash
cat /proc/sys/net/ipv4/ip_forward
```
> Should be `0` unless this is a router/gateway

### 8.2 SYN Flood Protection
```bash
echo "net.ipv4.tcp_syncookies = 1" | sudo tee -a /etc/sysctl.conf
sudo sysctl -p
```

### 8.3 Disable ICMP Redirect
```bash
echo "net.ipv4.conf.all.accept_redirects = 0" | sudo tee -a /etc/sysctl.conf
sudo sysctl -p
```

---

## 9. File Integrity

### 9.1 Install AIDE (Intrusion Detection)
```bash
sudo apt install -y aide
sudo aideinit
```

### 9.2 Check Critical File Hashes
```bash
sha256sum /etc/passwd /etc/shadow /etc/sudoers
```
> Save these and compare periodically

---

## 10. Quick Security Score

Run this to get a quick security assessment:

```bash
echo "=== Security Quick Check ==="
echo -n "SSH root login: "; grep -c "PermitRootLogin no" /etc/ssh/sshd_config || echo "ENABLED (bad)"
echo -n "Password auth: "; grep -c "PasswordAuthentication no" /etc/ssh/sshd_config || echo "ENABLED (bad)"
echo -n "Firewall: "; (sudo ufw status 2>/dev/null || sudo firewall-cmd --state 2>/dev/null) | head -1
echo -n "Fail2ban: "; systemctl is-active fail2ban 2>/dev/null || echo "not installed"
echo -n "Auto updates: "; systemctl is-active unattended-upgrades 2>/dev/null || echo "not configured"
echo -n "Users with UID 0: "; awk -F: '$3==0{print $1}' /etc/passwd | tr '\n' ' '
echo ""
echo -n "Listening ports: "; ss -tulnp | grep -c LISTEN
echo " open ports"
```
