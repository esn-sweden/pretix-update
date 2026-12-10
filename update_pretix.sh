#!/bin/bash

# Exit immediately if a command exits with a non-zero status.
set -e

if [[ $EUID -ne 0 ]]; then
   echo "This script must be run as root." 
   exit 1
fi


echo "Creating backup..."
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
BACKUP_DIR="/var/pretix/backups/pre_update_$TIMESTAMP"

mkdir -p "$BACKUP_DIR"
chmod 700 "$BACKUP_DIR"

sudo -u postgres pg_dump pretix > "$BACKUP_DIR/pretix_db.sql"
rsync -a /var/pretix/data/ "$BACKUP_DIR/data_dir_backup/"

echo "Backup successfully saved to $BACKUP_DIR"

# Execute all lines until 'EOF' as the pretix user
sudo -u pretix bash << 'EOF'
set -e 

source /var/pretix/venv/bin/activate

echo "Upgrading packages..."
pip3 install -U pip
pip3 install -U --upgrade-strategy eager pretix gunicorn

echo "Running migrations..."
python -m pretix migrate
python -m pretix rebuild
python -m pretix updateassets
EOF


echo "Restarting system services..."
systemctl restart pretix-web pretix-worker

echo "Done! Pretix is now updated and restarted."
