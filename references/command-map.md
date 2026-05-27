# Natural Language to Command Mapping

Complete reference for mapping user requests to SSH command sequences.
Each entry includes: trigger phrases, commands, risk level, and expected output.

---

## 1. System Status

### "查看服务器状态" / "服务器还好吗" / "server status" / "how's the server"
```bash
uptime && free -h && df -h
```
Risk: `[READ-ONLY]`
Output: Load average, memory usage, disk usage summary.

### "系统运行了多久" / "uptime"
```bash
uptime
```
Risk: `[READ-ONLY]`

### "系统信息" / "system info" / "uname"
```bash
uname -a && cat /etc/os-release
```
Risk: `[READ-ONLY]`

---

## 2. Disk Usage

### "磁盘快满了" / "查看磁盘" / "disk usage" / "disk full"
```bash
df -h && echo "--- Top directories ---" && du -sh /* 2>/dev/null | sort -rh | head -20
```
Risk: `[READ-ONLY]`
Output: Filesystem usage + top 20 directories by size.

### "找大文件" / "find large files"
```bash
find / -type f -size +100M -exec ls -lh {} \; 2>/dev/null | sort -k5 -rh | head -20
```
Risk: `[READ-ONLY]`

### "某目录大小" / "directory size of X"
```bash
du -sh <path> && ls -lhS <path> | head -20
```
Risk: `[READ-ONLY]`

---

## 3. Memory

### "内存占用最高" / "top memory" / "内存爆了"
```bash
ps aux --sort=-%mem | head -20
```
Risk: `[READ-ONLY]`
Output: Top 20 processes by memory usage.

### "内存使用情况" / "memory usage"
```bash
free -h && cat /proc/meminfo | head -10
```
Risk: `[READ-ONLY]`

### "swap使用" / "swap usage"
```bash
swapon --show && free -h
```
Risk: `[READ-ONLY]`

---

## 4. CPU

### "CPU占用最高" / "top cpu" / "CPU爆了"
```bash
ps aux --sort=-%cpu | head -20
```
Risk: `[READ-ONLY]`
Output: Top 20 processes by CPU usage.

### "CPU信息" / "cpu info"
```bash
lscpu | head -20 && cat /proc/loadavg
```
Risk: `[READ-ONLY]`

### "实时监控" / "实时top" / "live monitor"
```bash
top -bn1 | head -35
```
Risk: `[READ-ONLY]`

---

## 5. Process Management

### "查看某进程" / "find process X"
```bash
ps aux | grep -i "<process_name>" | grep -v grep
```
Risk: `[READ-ONLY]`

### "杀掉某进程" / "kill process X"
```bash
kill <PID>
```
Risk: `[HIGH-RISK]` — Preview required. PID must be confirmed by user.

### "强制杀掉" / "kill -9 X"
```bash
kill -9 <PID>
```
Risk: `[DESTRUCTIVE]` — Preview + secondary confirmation. PID must be confirmed.

### "僵尸进程" / "zombie processes"
```bash
ps aux | awk '$8=="Z" {print}'
```
Risk: `[READ-ONLY]`

---

## 6. Service Management (systemd)

### "XX服务状态" / "service status X"
```bash
systemctl status <service> --no-pager
```
Risk: `[READ-ONLY]`

### "重启XX服务" / "restart service X"
```bash
sudo systemctl restart <service>
```
Risk: `[HIGH-RISK]` — Preview required.

### "停止XX服务" / "stop service X"
```bash
sudo systemctl stop <service>
```
Risk: `[HIGH-RISK]` — Preview required.

### "启动XX服务" / "start service X"
```bash
sudo systemctl start <service>
```
Risk: `[HIGH-RISK]` — Preview required.

### "设置开机启动" / "enable service X"
```bash
sudo systemctl enable <service>
```
Risk: `[LOW-RISK]`

### "取消开机启动" / "disable service X"
```bash
sudo systemctl disable <service>
```
Risk: `[HIGH-RISK]` — Preview required.

### "查看所有服务" / "list services"
```bash
systemctl list-units --type=service --state=running
```
Risk: `[READ-ONLY]`

### "查看失败的服务" / "failed services"
```bash
systemctl --failed --no-pager
```
Risk: `[READ-ONLY]`

---

## 7. Log Analysis

### "XX服务日志" / "service logs X"
```bash
journalctl -u <service> -n 100 --no-pager
```
Risk: `[READ-ONLY]`

### "实时跟踪日志" / "tail logs X"
```bash
journalctl -u <service> -f --no-pager
```
Risk: `[READ-ONLY]`
Note: Long-running, use Ctrl+C to stop.

### "今天的错误日志" / "today's errors"
```bash
journalctl --since today -p err --no-pager
```
Risk: `[READ-ONLY]`

### "某时间段日志" / "logs between X and Y"
```bash
journalctl --since "2024-01-01 00:00:00" --until "2024-01-02 00:00:00" --no-pager
```
Risk: `[READ-ONLY]`

### "最近登录失败" / "failed logins"
```bash
grep "Failed password" /var/log/auth.log 2>/dev/null | tail -20 || journalctl -u sshd | grep "Failed" | tail -20
```
Risk: `[READ-ONLY]`

### "内核错误" / "kernel errors"
```bash
dmesg | grep -iE "error|fail|warn" | tail -30
```
Risk: `[READ-ONLY]`

---

## 8. Docker

### "查看容器" / "docker containers" / "docker ps"
```bash
docker ps -a
```
Risk: `[READ-ONLY]`

### "容器日志" / "docker logs X"
```bash
docker logs --tail 100 <container>
```
Risk: `[READ-ONLY]`

### "重启容器" / "restart container X"
```bash
docker restart <container>
```
Risk: `[HIGH-RISK]` — Preview required.

### "停止容器" / "stop container X"
```bash
docker stop <container>
```
Risk: `[HIGH-RISK]` — Preview required.

### "删除容器" / "remove container X"
```bash
docker rm <container>
```
Risk: `[DESTRUCTIVE]` — Preview + confirmation.

### "Docker磁盘占用" / "docker disk usage"
```bash
docker system df && docker system df -v
```
Risk: `[READ-ONLY]`

### "清理Docker" / "prune docker"
```bash
docker system prune -f
```
Risk: `[DESTRUCTIVE]` — Preview required. Removes unused data.

### "Docker Compose部署" / "docker compose up"
```bash
cd <path> && docker compose up -d --build
```
Risk: `[HIGH-RISK]` — Preview required.

---

## 9. Network

### "测试网络" / "ping X"
```bash
ping -c 4 <host>
```
Risk: `[READ-ONLY]`

### "HTTP测试" / "curl X"
```bash
curl -sI <url> | head -20
```
Risk: `[READ-ONLY]`

### "端口占用" / "port X 被谁用"
```bash
ss -tulnp | grep :<port>
```
Risk: `[READ-ONLY]`

### "查看所有监听端口" / "listening ports"
```bash
ss -tulnp
```
Risk: `[READ-ONLY]`

### "路由追踪" / "traceroute X"
```bash
traceroute -m 20 <host>
```
Risk: `[READ-ONLY]`

### "DNS查询" / "dig X"
```bash
dig <domain> +short
```
Risk: `[READ-ONLY]`

### "防火墙规则" / "iptables"
```bash
sudo iptables -L -n --no-pager 2>/dev/null || sudo nft list ruleset 2>/dev/null
```
Risk: `[READ-ONLY]`

---

## 10. SSL / TLS

### "SSL证书到期" / "check ssl cert"
```bash
echo | openssl s_client -servername <domain> -connect <domain>:443 2>/dev/null | openssl x509 -noout -dates
```
Risk: `[READ-ONLY]`

### "证书详情" / "ssl cert details"
```bash
echo | openssl s_client -servername <domain> -connect <domain>:443 2>/dev/null | openssl x509 -noout -text | head -30
```
Risk: `[READ-ONLY]`

---

## 11. Scheduled Tasks (Cron)

### "查看定时任务" / "crontab list"
```bash
crontab -l 2>/dev/null || echo "No crontab for current user"
```
Risk: `[READ-ONLY]`

### "查看所有用户的cron" / "all crontabs"
```bash
for user in $(cut -f1 -d: /etc/passwd); do echo "=== $user ==="; sudo crontab -u $user -l 2>/dev/null; done
```
Risk: `[READ-ONLY]`

### "编辑定时任务" / "edit crontab"
```bash
crontab -e
```
Risk: `[HIGH-RISK]` — Preview required. Show current crontab first, then ask user to specify the new entry.

---

## 12. User Management

### "谁在线" / "who's logged in"
```bash
w && echo "---" && who
```
Risk: `[READ-ONLY]`

### "最近登录" / "last logins"
```bash
last -20
```
Risk: `[READ-ONLY]`

### "当前用户" / "whoami"
```bash
whoami && id
```
Risk: `[READ-ONLY]`

---

## 13. File Operations

### "查找文件" / "find file X"
```bash
find / -name "<filename>" -type f 2>/dev/null | head -20
```
Risk: `[READ-ONLY]`

### "最近修改的文件" / "recently modified"
```bash
find <path> -type f -mtime -1 -ls 2>/dev/null | head -20
```
Risk: `[READ-ONLY]`

### "文件内容搜索" / "grep in files"
```bash
grep -rn "<pattern>" <path> 2>/dev/null | head -30
```
Risk: `[READ-ONLY]`

---

## 14. Package Management

### "更新软件包列表" / "apt update"
```bash
sudo apt update
```
Risk: `[HIGH-RISK]` — Preview required.

### "升级所有软件包" / "apt upgrade"
```bash
sudo apt update && sudo apt upgrade -y
```
Risk: `[HIGH-RISK]` — Preview required.

### "安装软件" / "install X"
```bash
sudo apt install -y <package>
```
Risk: `[HIGH-RISK]` — Preview required.

### "卸载软件" / "remove X"
```bash
sudo apt remove -y <package>
```
Risk: `[HIGH-RISK]` — Preview required.

---

## 15. Git Operations

### "Git状态" / "git status"
```bash
git status
```
Risk: `[READ-ONLY]`

### "拉取代码" / "git pull"
```bash
git pull
```
Risk: `[LOW-RISK]`

### "查看提交历史" / "git log"
```bash
git log --oneline -20
```
Risk: `[READ-ONLY]`

---

## 16. File Transfer

### "上传文件" / "upload X to Y"
```bash
scp <local_path> <user>@<host>:<remote_path>
```
Risk: `[LOW-RISK]` — Preview if overwriting existing file.

### "下载文件" / "download X"
```bash
scp <user>@<host>:<remote_path> <local_path>
```
Risk: `[READ-ONLY]`

### "同步目录" / "rsync X"
```bash
rsync -avz --progress <src> <user>@<host>:<dest>
```
Risk: `[LOW-RISK]` — Preview required.

---

## 17. Security

### "安全审计" / "security check"
```bash
lastb | tail -20 && echo "---" && ss -tulnp && echo "---" && sudo fail2ban-client status 2>/dev/null
```
Risk: `[READ-ONLY]`

### "查看sudo日志" / "sudo logs"
```bash
grep "sudo" /var/log/auth.log 2>/dev/null | tail -20 || journalctl | grep sudo | tail -20
```
Risk: `[READ-ONLY]`

---

## 18. Cleanup

### "清理旧日志" / "clean old logs"
```bash
sudo journalctl --vacuum-time=7d && sudo find /var/log -name "*.log.*" -mtime +30 -delete
```
Risk: `[DESTRUCTIVE]` — Preview + confirmation required.

### "清理临时文件" / "clean temp"
```bash
sudo find /tmp -type f -atime +7 -delete
```
Risk: `[DESTRUCTIVE]` — Preview + confirmation required.

### "清理APT缓存" / "clean apt cache"
```bash
sudo apt clean && sudo apt autoremove -y
```
Risk: `[HIGH-RISK]` — Preview required.
