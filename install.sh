#!/bin/bash
#
# Full auto installation for calldial_server
#

echo "======================================="
echo " Updating system..."
echo "======================================="
apt update && apt upgrade -y

echo "======================================="
echo " Installing MySQL Server..."
echo "======================================="
apt install -y mysql-server

DB_PASS="StrongPassword123!"

echo "======================================="
echo " Creating MySQL DB + User..."
echo "======================================="
mysql -u root <<MYSQL_SCRIPT
CREATE DATABASE calldial CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
CREATE USER 'calldialuser'@'localhost' IDENTIFIED BY '$DB_PASS';
GRANT ALL PRIVILEGES ON calldial.* TO 'calldialuser'@'localhost';
FLUSH PRIVILEGES;
MYSQL_SCRIPT

echo "Database ready."

echo "======================================="
echo " Installing Node.js LTS..."
echo "======================================="
curl -fsSL https://deb.nodesource.com/setup_lts.x | bash -
apt install -y nodejs build-essential

echo "======================================="
echo " Installing PM2..."
echo "======================================="
npm install -g pm2

echo "======================================="
echo " Cloning calldial_server..."
echo "======================================="
cd /root
git clone https://github.com/CapitalCoding/calldial_server.git
cd calldial_server

echo "======================================="
echo " Installing dependencies..."
echo "======================================="
npm install

echo "======================================="
echo " Writing .env..."
echo "======================================="
cat <<EOF >/root/calldial_server/.env
DB_HOST=127.0.0.1
DB_PORT=3306
DB_USERNAME=calldialuser
DB_PASSWORD=$DB_PASS
DB_NAME=calldial

JWT_SECRET=your-super-secret-jwt-key
JWT_EXPIRES_IN=7d

NODE_ENV=development
PORT=3000
EOF

echo ".env created."

echo "======================================="
echo " Fixing app.module.ts ENV variable names..."
echo "======================================="

sed -i "s/process.env.MYSQL_HOST/process.env.DB_HOST/g" src/app.module.ts
sed -i "s/process.env.MYSQL_PORT/process.env.DB_PORT/g" src/app.module.ts
sed -i "s/process.env.MYSQL_USER/process.env.DB_USERNAME/g" src/app.module.ts
sed -i "s/process.env.MYSQL_PASSWORD/process.env.DB_PASSWORD/g" src/app.module.ts
sed -i "s/process.env.MYSQL_DB/process.env.DB_NAME/g" src/app.module.ts

echo "app.module.ts updated."

echo "======================================="
echo " Building project..."
echo "======================================="
npm run build

echo "======================================="
echo " Starting with PM2..."
echo "======================================="
pm2 start dist/main.js --name "calldial_server"
pm2 save
pm2 startup systemd -u root --hp /root

echo "======================================="
echo " INSTALLATION COMPLETE!"
echo "======================================="
echo " Service running: pm2 logs calldial_server"
echo " Restart app : pm2 restart calldial_server"
echo " Stop app    : pm2 stop calldial_server"
