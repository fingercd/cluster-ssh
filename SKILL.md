---
name: server-ops
description: |
  Execute Linux server operations and troubleshooting via natural language.
  Use when the user asks about: server status, disk/memory/CPU usage,
  service management (systemctl/docker), log analysis (journalctl),
  file operations, network diagnostics, deployment tasks, or SSH connections.
  Covers single-server administration with safety-first preview mode for
  all destructive operations.
license: MIT
metadata:
  version: "1.0.0"
  compatibility: "Requires SSH access to a Linux server. Supports Ubuntu/Debian, CentOS/RHEL, Alpine."
---

# Server Operations Skill

Natural-language interface for single-Linux-server administration. Every write operation passes through a preview gate before execution.

## Connection Setup

When the user first mentions their server or asks to connect:

1. Check if `~/.ssh/config` has a Host entry matching their description
2. If not, ask for: hostname/IP, port (default 22), username, auth method (key/password)
3. Recommend SSH key auth (`ssh-keygen -t ed25519 && ssh-copy-id user@host`). If password, instruct setting `SERVER_OPS_PASSWORD` env var — **never store passwords in skill files or version control**
4. Test connection: `ssh -o ConnectTimeout=5 <host> "echo connected"`

For SSH config templates, load `references/ssh-config-template.md`.

## Command Execution Rules

### Risk Classification

Before executing ANY command, classify it:

**[READ-ONLY]** — Information gathering:
`df`, `free`, `top`, `ps`, `ss`, `netstat`, `lsof`, `ping`, `curl`, `git status`, `journalctl` (view), `systemctl status`, `ls`, `cat`, `grep`, `find`, `du`, `w`, `who`, `last`, `uptime`
→ Execute directly. Report results concisely.

**[LOW-RISK]** — Minor changes, easily reversible:
`git pull`, `git fetch`, `systemctl reload`, `apt update` (no upgrade)
→ Execute but report what changed.

**[HIGH-RISK]** — Service impact or deployment:
`systemctl restart/stop/start`, `docker compose up/down`, `apt/yum install/update/upgrade`, `kill` (non -9), `chmod`, `chown`, `nginx -s reload`, `crontab -e`
→ **ALWAYS preview mode**:
1. State target server (host/IP)
2. List exact commands, one per line
3. Describe expected impact (one sentence)
4. Label risk: `[HIGH-RISK]`
5. Ask: "Confirm execution? (yes/no)"
6. Only proceed on explicit "yes" / "confirm" / "execute" / "go"

**[DESTRUCTIVE]** — Data loss risk:
`rm -rf`, `rm` with glob, `kill -9`, `mkfs`, `fdisk`, `dd`, `systemctl disable`, `userdel`, `truncate`, `> file` (overwrite), database DROP/TRUNCATE
→ **ALWAYS preview + secondary confirmation**:
1. Full preview as above
2. Additional warning: "DESTRUCTIVE OPERATION"
3. Require user to type the exact command or say "delete <target>" to confirm

**[FORBIDDEN]** — Never execute automatically:
- `rm -rf /` or any recursive-delete-root variant
- `dd if=` any disk write
- `mkfs.*` format filesystem
- `fdisk` / `parted` partition operations
- `reboot` / `shutdown` without double confirmation
- `> /dev/sd*` or similar raw device writes
- `curl ... | bash` or `wget -O - | bash` (must download + review first)

→ Respond: "This operation is restricted. Please execute manually if required."

### Preview Mode Format

```
Preview Mode
Target: {host}
Commands:
   1. {command}  — {impact description}
Risk: [HIGH-RISK]
Proceed? (yes/no)
```

### Bypassing Preview

User may say "直接执行", "跳过确认", "skip preview", "just do it" — then execute directly but still report results. This bypass applies to the current request only.

## Natural Language Mapping

Map user speech to command sequences. See `references/command-map.md` for the full table (20+ scenarios). Quick reference:

| User says | Commands | Risk |
|-----------|----------|------|
| "服务器还好吗" / "server status" | `uptime && free -h && df -h` | READ-ONLY |
| "磁盘快满了" / "disk usage" | `df -h && du -sh /* 2>/dev/null \| sort -rh \| head -20` | READ-ONLY |
| "内存最高的进程" / "top memory" | `ps aux --sort=-%mem \| head -20` | READ-ONLY |
| "CPU最高的进程" / "top cpu" | `ps aux --sort=-%cpu \| head -20` | READ-ONLY |
| "XX服务日志" / "service logs" | `journalctl -u <svc> -n 100 --no-pager` | READ-ONLY |
| "端口XX谁在用" / "port usage" | `ss -tulnp \| grep :<port>` | READ-ONLY |
| "重启nginx" | `sudo systemctl restart nginx` | HIGH-RISK (preview) |
| "更新系统" / "update system" | `sudo apt update && sudo apt upgrade -y` | HIGH-RISK (preview) |
| "清理日志" / "clean logs" | `journalctl --vacuum-time=7d` | DESTRUCTIVE (preview) |
| "部署代码" / "deploy" | `cd /app && git pull && docker compose up -d --build` | HIGH-RISK (preview) |
| "查看Docker容器" | `docker ps` | READ-ONLY |
| "测试网络" / "ping test" | `ping -c 4 <host>` | READ-ONLY |

## Error Handling

- **SSH failure**: Check key permissions (`chmod 600 ~/.ssh/id_*`), `known_hosts`, network, port. Provide diagnostic checklist.
- **Command timeout (>30s)**: Use `timeout 30 <cmd>` or switch to `nohup` + background polling.
- **Permission denied**: Suggest `sudo` but mark as `[HIGH-RISK]` preview.
- **Service not found**: Run `systemctl list-units --type=service` or `docker ps -a` to find correct name.
- **Exit code != 0**: Capture and explain common codes (1=general, 2=misuse, 126=permission, 127=not found, 130=SIGINT).

## Output Formatting

Present output in markdown code blocks with brief interpretation:
- OK / Active / Healthy / Normal
- Warning / High usage >80% / Approaching limit
- Critical / Failed / Down / Full

Always lead with a one-line summary before raw output.

## Node Switching (Multi-Server Support)

If the user's environment has multiple nodes (e.g., a jump host + compute nodes):
1. Ask which node to target before executing
2. Support SSH jump/proxy: `ssh -J jump-host target-node "command"`
3. Default to the user's preferred node if configured
4. For file transfer between local and remote: use `scp` or `rsync` via the jump host

## File Transfer

Support bidirectional file transfer:
- **Upload**: `scp [-r] local_path user@host:remote_path` or `rsync -avz`
- **Download**: `scp [-r] user@host:remote_path local_path` or `rsync -avz`
- For jump hosts: `scp -o ProxyJump=jump-host local_path target:remote_path`
- Always confirm paths before transfer; preview for overwrites on existing files

## References

Load these files on demand:
- `references/command-map.md` — Full natural language to command mapping (20+ scenarios)
- `references/ssh-config-template.md` — ~/.ssh/config templates and credential setup
- `references/security-checklist.md` — Server security hardening checklist
- `references/troubleshooting-guide.md` — Common troubleshooting decision trees

## Examples

**Example 1: Quick health check**
User: "看看服务器怎么样"
Agent: `ssh myserver "uptime && free -h && df -h"` [READ-ONLY]
Reports summary with color-coded indicators.

**Example 2: Service restart with preview**
User: "重启nginx"
Agent:
```
Preview Mode
Target: myserver (192.168.1.100)
Commands:
   1. sudo systemctl restart nginx — Restart Nginx web server (brief downtime)
Risk: [HIGH-RISK]
Proceed? (yes/no)
```
User: "yes"
Agent: Executes, reports exit code and new status.

**Example 3: Find large files**
User: "磁盘满了，帮我找大文件"
Agent: `ssh myserver "df -h && du -sh /* 2>/dev/null | sort -rh | head -20"` [READ-ONLY]
Then suggests: "Want me to find files over 100MB?"

**Example 4: Deploy code**
User: "部署最新代码到生产环境"
Agent: Shows preview of `git pull && docker compose build && docker compose up -d` [HIGH-RISK]
Waits for confirmation before executing.

**Example 5: File upload**
User: "把本地的 config.yaml 上传到服务器的 /etc/myapp/"
Agent:
```
Preview Mode
Command: scp config.yaml user@myserver:/etc/myapp/config.yaml
Risk: [LOW-RISK] — Will overwrite existing file if present
Proceed? (yes/no)
```
