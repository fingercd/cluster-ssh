# Troubleshooting Guide

Decision trees for common server problems. Follow the steps in order.

---

## 1. SSH Connection Failures

```
SSH connection fails
|-- "Connection refused"
|   |-- Check if SSH is running: sudo systemctl status sshd
|   |-- Check port: ss -tulnp | grep :22
|   |-- Check firewall: sudo ufw status or sudo iptables -L -n
|   +-- Wrong port? Check: grep "^Port " /etc/ssh/sshd_config
|
|-- "Connection timed out"
|   |-- Ping test: ping -c 4 <host>
|   |-- Traceroute: traceroute <host>
|   |-- Check local firewall/routing
|   +-- Is the server actually up? Check console/IPMI
|
|-- "Permission denied (publickey)"
|   |-- Check key exists: ls -la ~/.ssh/id_*
|   |-- Check permissions: chmod 600 ~/.ssh/id_*; chmod 700 ~/.ssh
|   |-- Check key on server: cat ~/.ssh/authorized_keys (on server)
|   |-- Test with verbose: ssh -vvv user@host
|   +-- Regenerate key: ssh-keygen -t ed25519 && ssh-copy-id user@host
|
|-- "Host key verification failed"
|   |-- Remove old key: ssh-keygen -R <host>
|   +-- Then reconnect: ssh user@host
|
+-- "Too many authentication failures"
    |-- Specify key explicitly: ssh -i ~/.ssh/id_ed25519 user@host
    +-- Or configure in ~/.ssh/config: IdentityFile ~/.ssh/id_ed25519
```

---

## 2. Disk Full

```
Disk full / "No space left on device"
|-- Check usage: df -h
|-- Find large directories: du -sh /* 2>/dev/null | sort -rh | head -10
|
|-- /var/log too large?
|   |-- Check: du -sh /var/log/* | sort -rh | head -10
|   |-- Clean old journals: sudo journalctl --vacuum-time=7d
|   |-- Rotate logs: sudo logrotate -f /etc/logrotate.conf
|   +-- Remove old logs: sudo find /var/log -name "*.gz" -delete
|
|-- /tmp too large?
|   |-- sudo find /tmp -type f -atime +7 -delete
|   +-- sudo find /var/tmp -type f -atime +30 -delete
|
|-- Docker using too much space?
|   |-- Check: docker system df
|   |-- Prune: docker system prune -f
|   +-- Remove unused images: docker image prune -a -f
|
|-- Package cache?
|   |-- Debian/Ubuntu: sudo apt clean
|   +-- CentOS/RHEL: sudo yum clean all
|
+-- Large files in /home?
    |-- find /home -type f -size +500M -exec ls -lh {} \;
    +-- User needs to clean up or move to external storage
```

---

## 3. High CPU Usage

```
High CPU usage
|-- Find top processes: ps aux --sort=-%cpu | head -20
|-- Check load average: uptime
|   |-- Load > CPU cores = overloaded
|   +-- Check: nproc for CPU count
|
|-- Is it a known process?
|   |-- Web server? Normal under high traffic
|   |-- Database? Check for slow queries
|   +-- Compile job? Expected, wait for completion
|
|-- Unknown process?
|   |-- Check: ls -la /proc/<PID>/exe
|   |-- Check: cat /proc/<PID>/cmdline
|   |-- Is it legitimate? If not, investigate for compromise
|   +-- Kill if safe: kill <PID> (preview mode)
|
|-- Zombie processes?
|   |-- ps aux | awk '$8=="Z"'
|   +-- Kill parent: kill -9 <PPID>
|
+-- iowait high?
    |-- Check: iostat -x 1 5 or iotop
    |-- Disk bottleneck? Check: smartctl -a /dev/sda
    +-- Consider SSD upgrade or load distribution
```

---

## 4. High Memory Usage

```
High memory usage / OOM killer
|-- Check: free -h
|-- Top memory processes: ps aux --sort=-%mem | head -20
|
|-- Cache vs Used?
|   |-- buff/cache is normal -- Linux uses free RAM for cache
|   |-- Available = free + reclaimable cache
|   +-- If Available is low, real problem
|
|-- Swap usage?
|   |-- swapon --show
|   |-- High swap = thrashing, add RAM or reduce memory usage
|   +-- Adjust swappiness: sysctl vm.swappiness=10
|
|-- Memory leak?
|   |-- Monitor: watch -n 5 'ps aux --sort=-%mem | head -10'
|   |-- Process keeps growing, restart it
|   +-- Report to application developer
|
|-- OOM killer triggered?
|   |-- Check: dmesg | grep -i "oom\|killed"
|   |-- journalctl -k | grep -i oom
|   +-- Increase RAM or add swap, or limit app memory
|
+-- Java/Node.js app?
    |-- Java: Check -Xmx settings
    |-- Node.js: Check --max-old-space-size
    +-- Container: Check memory limits in docker-compose/cgroup
```

---

## 5. Service Won't Start

```
Service fails to start
|-- Check status: systemctl status <service> --no-pager -l
|-- Check logs: journalctl -u <service> -n 50 --no-pager
|
|-- "Address already in use"
|   |-- Find what's using the port: ss -tulnp | grep :<port>
|   |-- Kill the conflicting process or change port
|   +-- Or: fuser -k <port>/tcp
|
|-- "Permission denied"
|   |-- Check file ownership: ls -la /etc/<service>/
|   |-- Check port binding: ports < 1024 need root or capabilities
|   +-- Fix: sudo chown -R <user>:<group> /path/to/service
|
|-- "Configuration error"
|   |-- Test config: <service> -t (nginx) or <service> configtest
|   |-- Check syntax: nginx -t, apachectl configtest
|   +-- Fix config and retry
|
|-- "Missing dependency"
|   |-- Check: ldd /usr/sbin/<service>
|   |-- Install missing: sudo apt install <package>
|   +-- Or: sudo ldconfig
|
|-- "Disk full"
|   +-- Follow Disk Full troubleshooting above
|
+-- "Certificate expired"
    |-- Check: openssl x509 -in /path/cert.pem -noout -dates
    +-- Renew: certbot renew or manually update certificate
```

---

## 6. Network Issues

```
Network connectivity problems
|-- Local connectivity?
|   |-- ping 127.0.0.1 -- loopback test
|   |-- ip addr show -- interface up?
|   +-- ip route show -- default gateway set?
|
|-- LAN connectivity?
|   |-- ping <gateway-ip> -- can reach router?
|   |-- arp -n -- MAC address table
|   +-- Check cable / WiFi connection
|
|-- DNS resolution?
|   |-- nslookup google.com
|   |-- dig google.com
|   |-- Check: cat /etc/resolv.conf
|   +-- Try: ping 8.8.8.8 (IP works but hostname doesn't = DNS issue)
|
|-- External connectivity?
|   |-- ping 8.8.8.8 -- can reach internet?
|   |-- traceroute 8.8.8.8 -- where does it stop?
|   +-- curl -I https://google.com -- HTTP works?
|
|-- Specific host unreachable?
|   |-- traceroute <host> -- find the hop that fails
|   |-- mtr <host> -- continuous traceroute
|   +-- Firewall blocking? Check iptables/nftables
|
+-- Slow connection?
    |-- speedtest-cli or curl -o /dev/null http://test.bin
    |-- iftop or nload -- bandwidth monitor
    +-- Check for packet loss: ping -c 100 <host> | tail
```

---

## 7. Slow Server

```
Server feels slow
|-- Check load: uptime
|-- Check CPU: top -bn1 | head -5
|-- Check memory: free -h
|-- Check disk I/O: iostat -x 1 5 or iotop -bn1
|-- Check network: iftop or nload
|
|-- High CPU -> See "High CPU Usage" above
|-- High memory -> See "High Memory Usage" above
|-- High I/O?
|   |-- Find heavy I/O processes: iotop -bn1 | head -20
|   |-- Check disk health: smartctl -a /dev/sda
|   +-- Consider: SSD, RAID, or load distribution
|
+-- Network saturated?
    |-- iftop -- who's using bandwidth?
    |-- nethogs -- per-process bandwidth
    +-- Check for DDoS: netstat -ntu | awk '{print $5}' | cut -d: -f1 | sort | uniq -c | sort -rn | head
```

---

## 8. Docker Issues

```
Docker problems
|-- "Cannot connect to Docker daemon"
|   |-- Check: sudo systemctl status docker
|   |-- Start: sudo systemctl start docker
|   +-- Permission? Add user to docker group: sudo usermod -aG docker $USER
|
|-- Container keeps restarting
|   |-- Check logs: docker logs --tail 50 <container>
|   |-- Check health: docker inspect --format='{{.State.Health.Status}}' <container>
|   +-- Check resources: docker stats <container>
|
|-- Image pull fails
|   |-- Check network: ping registry-1.docker.io
|   |-- Check auth: docker login
|   +-- Disk full? docker system prune
|
|-- Container disk full
|   |-- docker exec <container> df -h
|   |-- Clean inside: docker exec <container> rm -rf /tmp/*
|   +-- Or increase container volume
|
+-- Docker uses too much disk
    |-- docker system df
    |-- docker system prune -a -f (removes unused images)
    +-- docker volume prune -f (removes unused volumes)
```

---

## 9. Quick Diagnostic Commands

Run these when you don't know what's wrong:

```bash
# One-shot system overview
echo "=== System ===" && uname -a && \
echo "=== Uptime ===" && uptime && \
echo "=== Memory ===" && free -h && \
echo "=== Disk ===" && df -h && \
echo "=== CPU ===" && top -bn1 | head -5 && \
echo "=== Network ===" && ss -tulnp && \
echo "=== Failed Services ===" && systemctl --failed --no-pager && \
echo "=== Recent Errors ===" && journalctl -p err -n 10 --no-pager && \
echo "=== Docker ===" && docker ps -a 2>/dev/null || echo "Docker not running"
```
