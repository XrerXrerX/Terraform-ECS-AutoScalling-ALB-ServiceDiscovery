#!/bin/bash

# Update system
yum update -y

# Install essential packages
yum install -y \
    openssh-server \
    openssh-clients \
    htop \
    vim \
    wget \
    curl \
    unzip \
    git \
    jq \
    aws-cli

# Configure SSH for better security
cat > /etc/ssh/sshd_config << 'EOF'
Port 22
Protocol 2
HostKey /etc/ssh/ssh_host_rsa_key
HostKey /etc/ssh/ssh_host_ecdsa_key
HostKey /etc/ssh/ssh_host_ed25519_key
UsePrivilegeSeparation yes
KeyRegenerationInterval 3600
ServerKeyBits 1024
SyslogFacility AUTH
LogLevel INFO
LoginGraceTime 120
PermitRootLogin no
StrictModes yes
RSAAuthentication yes
PubkeyAuthentication yes
AuthorizedKeysFile .ssh/authorized_keys
IgnoreRhosts yes
RhostsRSAAuthentication no
HostbasedAuthentication no
PermitEmptyPasswords no
ChallengeResponseAuthentication no
PasswordAuthentication no
X11Forwarding yes
X11DisplayOffset 10
PrintMotd no
PrintLastLog yes
TCPKeepAlive yes
AcceptEnv LANG LC_*
Subsystem sftp /usr/lib/openssh/sftp-server
UsePAM yes
ClientAliveInterval 300
ClientAliveCountMax 2
EOF

# Restart SSH service
systemctl restart sshd
systemctl enable sshd

# Set hostname
hostnamectl set-hostname ${hostname}

# Create SSH directory for ec2-user
mkdir -p /home/ec2-user/.ssh
chown ec2-user:ec2-user /home/ec2-user/.ssh
chmod 700 /home/ec2-user/.ssh

# Create the SSH private key file
cat > /home/ec2-user/.ssh/your-key-name.pem << 'EOF'
-----BEGIN RSA PRIVATE KEY-----
your-private-key
EOF

# Set proper permissions for the key file
chown ec2-user:ec2-user /home/ec2-user/.ssh/your-key-name.pem
chmod 600 /home/ec2-user/.ssh/your-key-name.pem

# Create SSH config for easier access to private instances
cat > /home/ec2-user/.ssh/config << 'EOF'
# SSH Config for Private Instances
# This file contains configurations for connecting to private instances

# Default settings for all hosts
Host *
    StrictHostKeyChecking no
    UserKnownHostsFile /dev/null
    ServerAliveInterval 60
    ServerAliveCountMax 3

# Example configurations for private instances
# Uncomment and modify as needed

# Host private-app
#     HostName <PRIVATE-IP>
#     User ec2-user
#     IdentityFile ~/.ssh/your-key-name.pem
#     IdentitiesOnly yes

# Host private-mysql
#     HostName <PRIVATE-IP>
#     User ec2-user
#     IdentityFile ~/.ssh/your-key-name.pem
#     IdentitiesOnly yes

# Host private-ecs
#     HostName <PRIVATE-IP>
#     User ec2-user
#     IdentityFile ~/.ssh/your-key-name.pem
#     IdentitiesOnly yes
EOF

# Set proper permissions for SSH config
chown ec2-user:ec2-user /home/ec2-user/.ssh/config
chmod 600 /home/ec2-user/.ssh/config

# Create a welcome message
cat > /etc/motd << 'EOF'
╔══════════════════════════════════════════════════════════════╗
║                    BASTION HOST SERVER                      ║
║                                                              ║
║  This is a secure bastion host for accessing private        ║
║  instances in the VPC.                                       ║
║                                                              ║
║  SSH Key Location: ~/.ssh/your-key-name.pem                 ║
║                                                              ║
║  To connect to private instances:                            ║
║  ssh -i ~/.ssh/your-key-name.pem ec2-user@<private-ip>      ║
║                                                              ║
║  Or use SSH config file for easier access.                  ║
╚══════════════════════════════════════════════════════════════╝
EOF

# Create helper scripts
cat > /home/ec2-user/connect-to-private.sh << 'EOF'
#!/bin/bash

echo "Bastion Host - Private Instance Connection Helper"
echo "================================================"
echo ""
echo "Available commands:"
echo "1. List ECS tasks: aws ecs list-tasks --cluster <cluster-name>"
echo "2. Get task details: aws ecs describe-tasks --cluster <cluster-name> --tasks <task-id>"
echo "3. Connect to private instance: ssh -i ~/.ssh/your-key-name.pem ec2-user@<private-ip>"
echo ""
echo "Example:"
echo "ssh -i ~/.ssh/your-key-name.pem ec2-user@10.0.1.100"
echo ""
echo "To find private IPs:"
echo "aws ecs list-tasks --cluster ld-hijau-cluster"
echo "aws ecs describe-tasks --cluster ld-hijau-cluster --tasks <task-id>"
echo ""
EOF

chmod +x /home/ec2-user/connect-to-private.sh
chown ec2-user:ec2-user /home/ec2-user/connect-to-private.sh

# Create a script to find and connect to ECS tasks
cat > /home/ec2-user/find-and-connect.sh << 'EOF'
#!/bin/bash

CLUSTER_NAME="ld-hijau-cluster"
REGION="ap-southeast-1"

echo "Finding ECS tasks in cluster: $CLUSTER_NAME"
echo "============================================"

# List all tasks
TASKS=$(aws ecs list-tasks --cluster $CLUSTER_NAME --region $REGION --query 'taskArns' --output text 2>/dev/null)

if [ -z "$TASKS" ]; then
    echo "No tasks found in cluster"
    exit 1
fi

echo "Found tasks:"
for task in $TASKS; do
    TASK_ID=$(echo $task | cut -d'/' -f3)
    TASK_STATUS=$(aws ecs describe-tasks --cluster $CLUSTER_NAME --tasks $task --region $REGION --query 'tasks[0].lastStatus' --output text)
    TASK_IP=$(aws ecs describe-tasks --cluster $CLUSTER_NAME --tasks $task --region $REGION --query 'tasks[0].attachments[0].details[?name==`privateIPv4Address`].value|[0]' --output text)
    
    echo "Task: $TASK_ID"
    echo "Status: $TASK_STATUS"
    echo "Private IP: $TASK_IP"
    echo "SSH Command: ssh -i ~/.ssh/your-key-name.pem ec2-user@$TASK_IP"
    echo "---"
done

echo ""
echo "To connect to a specific task, use:"
echo "ssh -i ~/.ssh/your-key-name.pem ec2-user@<private-ip>"
EOF

chmod +x /home/ec2-user/find-and-connect.sh
chown ec2-user:ec2-user /home/ec2-user/find-and-connect.sh

# Install AWS CLI v2 if not already installed
if ! command -v aws &> /dev/null; then
    curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip"
    unzip awscliv2.zip
    ./aws/install
    rm -rf aws awscliv2.zip
fi

# Configure AWS CLI for the region
mkdir -p /home/ec2-user/.aws
cat > /home/ec2-user/.aws/config << 'EOF'
[default]
region = ap-southeast-1
output = json
EOF

chown -R ec2-user:ec2-user /home/ec2-user/.aws

echo "Bastion host setup completed successfully!"
echo "SSH key has been installed at: /home/ec2-user/.ssh/your-key-name.pem"
echo "You can now connect to private instances using this key." 