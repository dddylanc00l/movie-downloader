#!/bin/bash
# Deployment script for Raspberry Pi
# Run this on your Windows machine to prepare files, then transfer

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "=== VidCore Bot Raspberry Pi Deployment ==="
echo ""
echo "Checking dependencies..."

# Check Python version
if command -v python3 &> /dev/null; then
    PYTHON_VERSION=$(python3 --version | awk '{print $2}')
    echo "✓ Python 3 found: $PYTHON_VERSION"
else
    echo "✗ Python 3 not found. Please install Python 3.9 or later."
    exit 1
fi

# Create requirements.txt
cat > "$SCRIPT_DIR/requirements.txt" << 'EOF'
# Discord Bot Dependencies
discord.py>=2.3.2
pyperclip>=1.8.2
requests>=2.31.0
yt_dlp>=2024.4.16
Pillow>=10.0.0
EOF

echo "✓ Created requirements.txt"

# Create systemd service file
cat > "$SCRIPT_DIR/moviebot.service" << 'EOF'
[Unit]
Description=VidCore Movie Discord Bot
After=network.target

[Service]
Type=simple
User=grap
Group=grap
WorkingDirectory=/home/grap/moviebot
ExecStart=/home/grap/moviebot/venv/bin/python /home/grap/moviebot/bot.py
Restart=on-failure
RestartSec=10
StandardOutput=journal
StandardError=journal
SyslogIdentifier=moviebot
Environment="PYTHONUNBUFFERED=1"

[Install]
WantedBy=multi-user.target
EOF

echo "✓ Created moviebot.service"

# Create a deployment checklist
cat > "$SCRIPT_DIR/DEPLOYMENT_CHECKLIST.md" << 'EOF'
# VidCore Bot Raspberry Pi Deployment Checklist

## Prerequisites
- [x] Python 3.9+ installed (`python3 --version`)
- [x] pip installed (`pip3 --version`)
- [x] Chromium browser installed (`/usr/bin/chromium`)
- [x] FFmpeg installed (`ffmpeg -version`)
- [x] Git installed

## Deployment Steps

### 1. Create Virtual Environment
```bash
python3 -m venv venv
source venv/bin/activate
```

### 2. Install Dependencies
```bash
pip install --upgrade pip
pip install -r requirements.txt
```

### 3. Copy Files to /home/grap/moviebot
- [x] bot.py
- [x] credentials.txt (configure with your Discord token)
- [x] bot_state.json (will be created on first run)
- [x] moviebot.service (systemd service file)
- [x] requirements.txt
- [x] deploy_raspberry_pi.sh

### 4. Set Permissions
```bash
chmod +x deploy_raspberry_pi.sh
chmod +x bot.py
```

### 5. Install Systemd Service
```bash
sudo cp moviebot.service /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable moviebot
sudo systemctl start moviebot
```

### 6. Verify Service Status
```bash
sudo systemctl status moviebot
```

### 7. Check Logs
```bash
sudo journalctl -u moviebot -f
```

## Troubleshooting

### Service won't start?
```bash
sudo systemctl status moviebot
sudo journalctl -u moviebot --no-pager
```

### Check if venv exists
```bash
ls -la /home/grap/moviebot/
# Should show: venv, bot.py, credentials.txt, etc.
```

### Reinstall dependencies
```bash
cd /home/grap/moviebot
source venv/bin/activate
pip install --upgrade pip
pip install -r requirements.txt
```

## Important Notes

1. **credentials.txt**: Keep this file private! Never commit to Git.
2. **bot_state.json**: This file stores download state. Don't delete it.
3. **movie_downloads.pkl**: Stores completed movie download metadata.
4. **tmp/**: Temporary download folder. Can be cleaned if space needed.
5. **CHROME_USER_DATA**: Chromium user data is stored in /home/grap/.config/chromium

## Service Management

```bash
# Start service
sudo systemctl start moviebot

# Stop service
sudo systemctl stop moviebot

# Restart service
sudo systemctl restart moviebot

# Check status
sudo systemctl status moviebot

# View logs
sudo journalctl -u moviebot -f

# Disable service (temporary)
sudo systemctl disable moviebot
```

## Directory Structure
```
/home/grap/moviebot/
├── bot.py              # Main bot script
├── credentials.txt     # Discord token (configure!)
├── bot_state.json      # Bot state persistence
├── download_progress.pkl  # Download progress
├── movie_downloads.pkl  # Movie metadata
├── tmp/               # Temporary downloads
├── venv/              # Python virtual environment
└── requirements.txt   # Dependencies
```
EOF

echo "✓ Created DEPLOYMENT_CHECKLIST.md"

# Create README for Raspberry Pi
cat > "$SCRIPT_DIR/README_PI.md" << 'EOF'
# VidCore Bot - Raspberry Pi Deployment

## Quick Start

1. **Transfer files to Raspberry Pi**
   ```bash
   # Option A: SCP all files
   scp -r bot.py credentials.txt bot_state.json moviebot.service requirements.txt deploy_raspberry_pi.sh grap@raspberrypi_ip:/home/grap/moviebot/
   
   # Option B: Use USB drive or network share
   # Copy files to /home/grap/moviebot/ on the Pi
   ```

2. **On Raspberry Pi, run setup**
   ```bash
   cd /home/grap/moviebot
   sudo chmod +x deploy_raspberry_pi.sh
   # (Edit deploy_raspberry_pi.sh to copy back to Pi, or run manually)
   ```

3. **Setup virtual environment and install deps**
   ```bash
   python3 -m venv venv
   source venv/bin/activate
   pip install --upgrade pip
   pip install -r requirements.txt
   ```

4. **Configure credentials**
   - Edit `credentials.txt` on the Pi with your Discord bot token
   - Ensure paths point to correct locations (see CONFIG section below)

5. **Setup systemd service**
   ```bash
   sudo cp moviebot.service /etc/systemd/system/
   sudo systemctl daemon-reload
   sudo systemctl enable moviebot
   sudo systemctl start moviebot
   ```

6. **Check status**
   ```bash
   sudo systemctl status moviebot
   ```

## Configuration

Edit `credentials.txt` on the Raspberry Pi:

```
# Discord Developer Portal -> your application -> Bot -> Reset Token
DISCORD_TOKEN=your_bot_token_here

# OpenSubtitles.com -> Consumer key
OPENSUBTITLES_API_KEY=your_api_key_here

# Allowed user ID (Discord user ID who can use commands)
# Get your user ID: https://discord.com/app
ALLOWED_USER_ID=123456789012345678
```

## Paths

Edit `bot.py` if your paths differ:

```python
MOVIES_FOLDER    = "/mnt/minecraft-backups/videos"  # Where downloads go
CHROME_PATH      = "/usr/bin/chromium"               # Chromium location
CHROME_USER_DATA = "/home/grap/.config/chromium"     # Browser data
```

## First Run

1. Make sure the Pi is running and connected to network
2. Service should auto-start: `sudo systemctl start moviebot`
3. Check logs: `sudo journalctl -u moviebot -f`
4. In Discord, use the bot commands (see `/help`)

## Troubleshooting

### Bot not responding?
```bash
# Check if service is running
sudo systemctl status moviebot

# Check logs for errors
sudo journalctl -u moviebot --no-pager | tail -50

# Restart service
sudo systemctl restart moviebot
```

### Permission denied errors?
```bash
# Ensure correct ownership
sudo chown -R grap:grap /home/grap/moviebot
sudo chown -R grap:grap /home/grap/.config/chromium
```

### No Python dependencies?
```bash
cd /home/grap/moviebot
source venv/bin/activate
pip install --upgrade pip
pip install -r requirements.txt
```

### Service crashes on startup?
```bash
# Run bot manually to see errors
cd /home/grap/moviebot
source venv/bin/activate
python bot.py
```

## Monitoring

### View service status
```bash
sudo systemctl status moviebot
```

### Real-time logs
```bash
sudo journalctl -u moviebot -f
```

### Past logs (last 100 lines)
```bash
sudo journalctl -u moviebot -n 100
```

## Updates

To update the bot after changes:

1. On your development machine, make changes to `bot.py`
2. Transfer updated `bot.py` to the Pi:
   ```bash
   scp bot.py grap@raspberrypi_ip:/home/grap/moviebot/
   ```
3. The service will automatically use the new `bot.py` on next restart

## Backup Important Files

Before making major changes, backup:
```bash
cp bot_state.json /home/grap/moviebot/bot_state.json.backup
cp movie_downloads.pkl /home/grap/moviebot/movie_downloads.pkl.backup
```
EOF

echo "✓ Created README_PI.md"

echo ""
echo "=== Deployment files created ==="
echo "Files ready to transfer to Raspberry Pi:"
echo "  - bot.py"
echo "  - credentials.txt (configure on Pi!)"
echo "  - bot_state.json (auto-generated)"
echo "  - moviebot.service (systemd service)"
echo "  - requirements.txt (dependencies)"
echo "  - moviebot.service (systemd service)"
echo "  - README_PI.md (deployment guide)"
echo "  - DEPLOYMENT_CHECKLIST.md (detailed steps)"
echo ""
echo "=== Next Steps ==="
echo "1. Transfer these files to /home/grap/moviebot/ on your Raspberry Pi"
echo "2. Configure credentials.txt on the Pi with your Discord token"
echo "3. Run: python3 -m venv venv && source venv/bin/activate && pip install -r requirements.txt"
echo "4. Copy moviebot.service to /etc/systemd/system/"
echo "5. Run: sudo systemctl daemon-reload && sudo systemctl enable moviebot && sudo systemctl start moviebot"
echo "6. Check status: sudo systemctl status moviebot"
echo ""
echo "For detailed instructions, see README_PI.md"
