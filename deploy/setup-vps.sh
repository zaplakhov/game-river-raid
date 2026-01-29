#!/bin/bash

# River Raid - VPS Setup Script for Ubuntu 24.04 LTS
# Creates user 'den', installs Micro + Oh My Zsh (robbyrussell),
# cleans system aggressively, installs Docker, configures Coolify.io

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

print_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

if [[ $EUID -ne 0 ]]; then
    print_error "This script must be run as root"
    exit 1
fi

echo -e "${BLUE}"
cat << "EOF"
╔══════════════════════════════════════════════════════════╗
║                                                              ║
║   River Raid - Retro Strike: VPS Setup Script                  ║
║                                                              ║
║   This script will:                                          ║
║   1. Create user 'den' with sudo access                       ║
║   2. Install Micro text editor (default)                       ║
║   3. Install Oh My Zsh with robbyrussell theme               ║
║   4. Clean system aggressively (safe cleanup)                  ║
║   5. Install Docker + Docker Compose                           ║
║   6. Configure Coolify.io for GitHub Actions                     ║
║                                                              ║
╚══════════════════════════════════════════════════════════╝
EOF
echo -e "${NC}"

read -p "Continue with setup? (y/n): " -n 1 -r
echo
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    print_error "Aborted by user"
    exit 1
fi

# Step 1: Update system
print_info "Step 1/11: Updating system..."
apt update && apt upgrade -y

# Step 2: Create user 'den'
print_info "Step 2/11: Creating user 'den' with sudo access..."
if id "den" &>/dev/null; then
    print_warning "User 'den' already exists"
else
    adduser den
    usermod -aG sudo den
    echo "den ALL=(ALL) NOPASSWD:ALL" >> /etc/sudoers.d/den
    chmod 0440 /etc/sudoers.d/den
    print_info "User 'den' created successfully"
fi

# Step 3: Install Zsh
print_info "Step 3/11: Installing Zsh..."
apt install -y zsh

# Step 4: Install Oh My Zsh
print_info "Step 4/11: Installing Oh My Zsh..."
if [ ! -d /home/den/.oh-my-zsh ]; then
    su - den -c "sh -c '$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)'"
    print_info "Oh My Zsh installed successfully"
else
    print_warning "Oh My Zsh already installed"
fi

# Step 5: Set robbyrussell theme
print_info "Step 5/11: Setting robbyrussell theme..."
su - den -c 'echo "ZSH_THEME=\"robbyrussell\"" >> ~/.zshrc'
print_info "Theme set to robbyrussell"

# Step 6: Install Micro text editor
print_info "Step 6/11: Installing Micro text editor..."
cd /tmp
curl https://getmic.ro | bash
print_info "Micro text editor installed"

# Step 7: Configure Micro as default editor
print_info "Step 7/11: Configuring Micro as default editor..."
su - den -c 'echo "export EDITOR=micro" >> ~/.zshrc'
su - den -c 'echo "export VISUAL=micro" >> ~/.zshrc'
su - den -c 'echo "alias vi=micro" >> ~/.zshrc'
su - den -c 'echo "alias vim=micro" >> ~/.zshrc'
su - den -c 'echo "alias nano=micro" >> ~/.zshrc'
print_info "Micro configured as default editor"

# Step 8: Aggressive system cleanup
print_info "Step 8/11: Performing aggressive system cleanup..."

# Remove unused packages
print_info "Removing unused packages..."
apt autoremove -y
apt autoclean -y
apt clean -y
apt-get clean -y

# Clean apt cache
print_info "Cleaning apt cache..."
rm -rf /var/cache/apt/archives/*
rm -rf /var/lib/apt/lists/*

# Clean temporary files
print_info "Cleaning temporary files..."
rm -rf /tmp/*
rm -rf /var/tmp/*

# Clean journal logs (older than 3 days)
print_info "Cleaning systemd journal logs (older than 3 days)..."
journalctl --vacuum-time=3d

# Check disk space after cleanup
print_info "Disk space after cleanup:"
df -h /

print_info "System cleanup completed!"

# Step 9: Install Docker
print_info "Step 9/11: Installing Docker..."
curl -fsSL https://get.docker.com -o get-docker.sh
sh get-docker.sh
usermod -aG docker den
systemctl enable docker
systemctl start docker
print_info "Docker installed: $(docker -v)"

# Step 10: Install Docker Compose
print_info "Step 10/11: Installing Docker Compose..."
curl -L "https://github.com/docker/compose/releases/latest/download/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
chmod +x /usr/local/bin/docker-compose
print_info "Docker Compose installed: $(docker-compose -v)"

# Step 11: Setup SSH for user 'den'
print_info "Step 11/11: Setting up SSH for user 'den'..."
print_warning "Please add your SSH public key to /home/den/.ssh/authorized_keys"
print_warning "Run: cat ~/.ssh/id_ed25519.pub (on your local machine)"
read -p "Press Enter after adding SSH key..."

mkdir -p /home/den/.ssh
chown -R den:den /home/den/.ssh
chmod 700 /home/den/.ssh
touch /home/den/.ssh/authorized_keys
chmod 600 /home/den/.ssh/authorized_keys
chown den:den /home/den/.ssh/authorized_keys

# Disable root SSH login
print_info "Disabling root SSH login..."
sed -i 's/#PermitRootLogin yes/PermitRootLogin no/' /etc/ssh/sshd_config
systemctl restart sshd
print_info "Root SSH login disabled"

print_info "VPS base setup completed!"
echo ""
echo -e "${YELLOW}========================================${NC}"
echo -e "${YELLOW}Next steps (manual):${NC}"
echo -e "${YELLOW}========================================${NC}"
echo ""
echo "1. Connect as user 'den':"
echo "   ssh den@$(hostname -I | awk '{print $1}')"
echo ""
echo "2. Setup Coolify.io for GitHub Actions:"
echo "   a) Go to: https://coolify.io"
echo "   b) Create project and connect GitHub repo"
echo "   c) Install Coolify.io agent:"
echo "      curl -fsSL https://cdn.coollabs.io/coolify/install.sh | sudo bash"
echo ""
echo "3. Clone repository as user 'den':"
echo "   cd /home/den"
echo "   git clone https://github.com/zaplakhov/game-river-raid.git"
echo ""
echo "4. Create .env file:"
echo "   cd /home/den/game-river-raid"
echo "   echo DOMAIN=river.79z.ru >> .env"
echo "   echo EMAIL=denis.zaplakhov@gmail.com >> .env"
echo ""
echo "5. Run initial deploy:"
echo "   cd /home/den/game-river-raid"
echo "   docker-compose up -d"
echo ""
echo "6. Setup Let's Encrypt SSL manually (if needed):"
echo "   cd /home/den/game-river-raid"
echo "   mkdir -p certbot/conf certbot/www"
echo "   docker run --rm -v \$(pwd)/certbot/conf:/etc/letsencrypt -v \$(pwd)/certbot/www:/var/www/certbot -p 80:80 certbot/certbot:latest certonly --webroot --webroot-path /var/www/certbot --email denis.zaplakhov@gmail.com --agree-tos --no-eff-email -d river.79z.ru"
echo ""
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}VPS setup completed successfully!${NC}"
echo -e "${GREEN}========================================${NC}"
