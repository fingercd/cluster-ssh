# SSH Configuration Templates

## ~/.ssh/config Template

### Basic Single Server
```
Host myserver
    HostName your-server.example.com
    Port 22
    User your-username
    IdentityFile ~/.ssh/id_ed25519
    ServerAliveInterval 60
    ServerAliveCountMax 3
```

### With Custom Port
```
Host myserver
    HostName 192.168.1.100
    Port 2222
    User admin
    IdentityFile ~/.ssh/id_ed25519
    ServerAliveInterval 60
```

### With Jump Host (Bastion)
```
Host bastion
    HostName bastion.example.com
    Port 22
    User admin
    IdentityFile ~/.ssh/id_ed25519

Host internal-server
    HostName 10.0.0.50
    Port 22
    User deploy
    ProxyJump bastion
    IdentityFile ~/.ssh/id_ed25519
```

### Multiple Servers in Same Network
```
Host jump-host
    HostName 10.0.0.1
    Port 22
    User admin
    IdentityFile ~/.ssh/id_ed25519

Host node1
    HostName 10.0.1.1
    User user
    ProxyJump jump-host

Host node2
    HostName 10.0.1.2
    User user
    ProxyJump jump-host

Host node3
    HostName 10.0.1.3
    User user
    ProxyJump jump-host
```

## SSH Key Setup

### Generate ED25519 Key (Recommended)
```bash
ssh-keygen -t ed25519 -C "your-email@example.com"
```
- Default location: `~/.ssh/id_ed25519`
- Set a strong passphrase when prompted

### Copy Key to Server
```bash
ssh-copy-id -i ~/.ssh/id_ed25519.pub user@server
```

### Manual Key Copy (if ssh-copy-id unavailable)
```bash
cat ~/.ssh/id_ed25519.pub | ssh user@server "mkdir -p ~/.ssh && chmod 700 ~/.ssh && cat >> ~/.ssh/authorized_keys && chmod 600 ~/.ssh/authorized_keys"
```

### Set Correct Permissions
```bash
chmod 700 ~/.ssh
chmod 600 ~/.ssh/id_ed25519
chmod 644 ~/.ssh/id_ed25519.pub
chmod 600 ~/.ssh/authorized_keys
chmod 644 ~/.ssh/config
chmod 644 ~/.ssh/known_hosts
```

## Password Authentication (Not Recommended)

If you must use password authentication, store the password in an environment variable:

### Linux/macOS
```bash
# Add to ~/.bashrc or ~/.zshrc
export SERVER_OPS_PASSWORD="your-password-here"
```

### Windows (PowerShell)
```powershell
# Add to $PROFILE
$env:SERVER_OPS_PASSWORD = "your-password-here"
```

### Using sshpass with Environment Variable
```bash
sshpass -p "$SERVER_OPS_PASSWORD" ssh user@server "command"
```

> **Security Warning**: Never store passwords in plain text files, skill files, or version control. Always use environment variables or SSH key authentication.

## SSH Connection Testing

### Test Basic Connectivity
```bash
ssh -o ConnectTimeout=5 -o BatchMode=yes myserver "echo 'Connection OK'"
```

### Test with Verbose Output (Debug)
```bash
ssh -vvv myserver "echo 'Connection OK'"
```

### Test Key Authentication
```bash
ssh -o PreferredAuthentications=publickey myserver "echo 'Key auth OK'"
```

### Check Key Fingerprint
```bash
ssh-keygen -lf ~/.ssh/id_ed25519.pub
```

### Verify Server Host Key
```bash
ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub  # On server
ssh-keygen -R myserver  # Remove old key from known_hosts if needed
```

## ProxyJump / ProxyCommand

### Modern Way (OpenSSH 7.3+)
```bash
ssh -J bastion user@internal-server
```

### Legacy Way
```bash
ssh -o ProxyCommand="ssh -W %h:%p bastion" user@internal-server
```

### SCP Through Jump Host
```bash
scp -o ProxyJump=bastion local_file user@internal-server:/remote/path/
```

### Rsync Through Jump Host
```bash
rsync -avz -e "ssh -J bastion" local_dir/ user@internal-server:/remote/dir/
```

## Troubleshooting SSH

### Permission Issues
```bash
# Fix key permissions
chmod 600 ~/.ssh/id_*
chmod 700 ~/.ssh
```

### Host Key Changed
```bash
# Remove old entry
ssh-keygen -R hostname
# Reconnect to accept new key
ssh hostname
```

### Connection Timeout
```bash
# Check if port is open
nc -zv hostname 22
# Or with timeout
timeout 5 bash -c "echo > /dev/tcp/hostname/22" && echo "Port open" || echo "Port closed"
```

### Debug Authentication
```bash
# Server-side (check /var/log/auth.log or journalctl)
sudo journalctl -u sshd -f
# Client-side verbose
ssh -vvv user@hostname
```
