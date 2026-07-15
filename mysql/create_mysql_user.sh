#!/bin/bash
set -e
set -a
source "$(dirname "$0")/.env"
set +a

mysql -u root -p <<EOF
CREATE USER '${MYSQL_API_USER}'@'${MYSQL_API_HOST}' IDENTIFIED BY '${MYSQL_API_PASSWORD}';
GRANT SELECT ON ${MYSQL_API_DATABASE}.* TO '${MYSQL_API_USER}'@'${MYSQL_API_HOST}';
FLUSH PRIVILEGES;
EOF

echo "MySQL хэрэглэгч '${MYSQL_API_USER}'@'${MYSQL_API_HOST}' амжилттай үүслээ."
