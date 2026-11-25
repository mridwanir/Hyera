TIMESTAMP=$(date +"%Y%m%d_%H%M%S")
SRC="$HOME/hyera/n8n-data/database.sqlite"
DEST="$HOME/hyera/backups/database_${TIMESTAMP}.sqlite"
python3 -c "import sqlite3; src=sqlite3.connect('$SRC'); dst=sqlite3.connect('$DEST'); src.backup(dst); dst.close(); src.close()"
find "$HOME/hyera/backups" -name "database_*.sqlite" -type f -mtime +7 -delete
