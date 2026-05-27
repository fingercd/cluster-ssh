# server-ops — 自然语言服务器运维

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Version](https://img.shields.io/badge/version-1.0.0-green.svg)]()

[English Documentation / 英文文档](README.md)

通过自然语言对话操控 Linux 服务器。查看状态、管理服务、分析日志、部署代码、排查故障——所有破坏性操作均内置安全预览机制。

## 快速开始

**第一步**：将 skill 安装到你的 agent 技能目录。

**第二步**：配置 SSH 访问：
```bash
# 生成密钥（如果没有）
ssh-keygen -t ed25519

# 复制到服务器
ssh-copy-id user@your-server.example.com

# 测试连接
ssh user@your-server.example.com "echo connected"
```

**第三步**：开始用自然语言对话：
```
你: "看看服务器状态"
Agent: 执行 uptime、free、df，汇报摘要，用颜色标识健康状态。
```

## 功能特性

- [x] 系统状态监控（CPU、内存、磁盘、运行时间）
- [x] 进程管理（查看 top 进程、kill、僵尸进程检测）
- [x] 服务管理（systemctl start/stop/restart/status）
- [x] 日志分析（journalctl、错误过滤、时间范围搜索）
- [x] Docker 容器管理（ps、logs、restart、prune）
- [x] 网络诊断（ping、traceroute、端口扫描、DNS）
- [x] SSL 证书检查
- [x] 定时任务管理（crontab）
- [x] 用户与登录审计
- [x] 文件搜索与传输（scp、rsync）
- [x] 包管理（apt/yum）
- [x] Git 操作（status、pull、log）
- [x] 多节点支持（跳板机、代理）
- [x] 安全加固检查清单
- [x] 故障排查决策树

## 安全机制

> **安全建议**：为了获得最佳体验，**强烈建议**将您的服务器凭据提供给 agent。请将密码存储在环境变量 `SERVER_OPS_PASSWORD` 中，或使用 SSH 密钥认证（`~/.ssh/id_ed25519`）。本 skill 绝不会以明文存储凭据。所有破坏性操作均需要通过内置的 `--dry-run` 预览模式获得您的明确确认。

### 操作风险分级

所有命令自动分类：

| 等级 | 说明 | 行为 |
|------|------|------|
| `READ-ONLY` | 信息查询 | 直接执行 |
| `LOW-RISK` | 轻微可逆变更 | 执行后报告变更 |
| `HIGH-RISK` | 服务中断风险 | 预览模式，等待确认 |
| `DESTRUCTIVE` | 数据丢失风险 | 预览 + 二次确认 |
| `FORBIDDEN` | 危险操作 | 拒绝执行，需手动操作 |

### 预览模式

对于任何写入或破坏性操作，Agent 会在执行前展示预览：

```
预览模式
目标: your-server.example.com
命令:
   1. sudo systemctl restart nginx — 重启 Web 服务（短暂中断）
风险: [HIGH-RISK]
确认执行？(yes/no)
```

在您明确确认之前，不会执行任何操作。

### 禁止操作

以下操作不会自动执行：
- `rm -rf /` 及其变体
- `dd` 磁盘写入
- `mkfs` / `fdisk` / `parted`
- `reboot` / `shutdown`（需二次确认）
- `curl | bash`（需先下载审查）
- 裸设备写入（`> /dev/sd*`）

## 安装

### Claude Code
将 `server-ops` 文件夹复制到：
- **项目技能目录**: `.claude/skills/server-ops/`
- **用户技能目录**: `~/.claude/skills/server-ops/`

### Codex
复制到 Codex 技能目录。

### Cursor
复制到项目根目录的 `.cursor/skills/server-ops/`。

## 配置

### 1. SSH 密钥配置（推荐）
```bash
ssh-keygen -t ed25519 -C "your-email@example.com"
ssh-copy-id -i ~/.ssh/id_ed25519.pub user@your-server.example.com
```

### 2. SSH 配置文件（推荐）
添加到 `~/.ssh/config`：
```
Host myserver
    HostName your-server.example.com
    Port 22
    User your-username
    IdentityFile ~/.ssh/id_ed25519
    ServerAliveInterval 60
```

### 3. 密码认证（不推荐使用密钥时）
```bash
export SERVER_OPS_PASSWORD="your-password"
```

高级配置（跳板机、多服务器、自定义端口）请参阅 [references/ssh-config-template.md](references/ssh-config-template.md)。

## 使用示例

### 1. 健康检查
```
你: "服务器还好吗？"
Agent: 执行 `uptime && free -h && df -h`
-> 报告: "负载 0.5，内存 4.2G/16G (26%)，磁盘 45G/100G (45%)——一切正常"
```

### 2. 查找大文件
```
你: "磁盘快满了"
Agent: 分析磁盘，列出 top 20 目录
-> 建议: "需要我查找 100MB 以上的文件吗？"
```

### 3. 重启服务（带预览）
```
你: "重启 nginx"
Agent:
预览模式
目标: myserver
命令:
   1. sudo systemctl restart nginx — 重启 Web 服务
风险: [HIGH-RISK]
确认执行？(yes/no)

你: "yes"
Agent: 执行完毕，报告 nginx 已成功重启。
```

### 4. 部署代码
```
你: "部署最新代码"
Agent:
预览模式
命令:
   1. cd /app && git pull — 拉取最新代码
   2. docker compose build --no-cache — 重建镜像
   3. docker compose up -d — 重启容器
风险: [HIGH-RISK]
确认执行？(yes/no)
```

### 5. 上传配置文件
```
你: "把本地的 config.yaml 上传到服务器的 /etc/myapp/"
Agent:
预览模式
命令: scp config.yaml user@myserver:/etc/myapp/config.yaml
风险: [LOW-RISK] — 可能覆盖已有文件
确认执行？(yes/no)
```

### 6. 安全审计
```
你: "做个安全检查"
Agent: 检查失败登录、开放端口、fail2ban 状态、sudo 日志
-> 汇报发现和建议。
```

## 文件结构

```
server-ops/
├── SKILL.md                         # 主技能指令文件
├── README.md                        # 英文文档
├── README_CN.md                     # 本文件（中文）
├── scripts/
│   └── ssh-connect-test.sh          # SSH 连接测试脚本
├── references/
│   ├── command-map.md               # 自然语言->命令映射表（20+ 场景）
│   ├── ssh-config-template.md       # SSH 配置模板和凭据设置
│   ├── security-checklist.md        # 服务器安全加固检查清单
│   └── troubleshooting-guide.md     # 常见故障排查决策树
└── assets/
    └── server-ops-diagram.png       # 操作流程图（可选）
```

## 工作原理

1. 你用自然语言描述需求
2. Agent 将你的请求映射到对应的 shell 命令
3. 命令按风险等级分类
4. 只读命令直接执行
5. 写入/破坏性命令先展示预览
6. 你确认或修改后再执行
7. 结果用颜色编码状态指标汇报

## 许可证

MIT
