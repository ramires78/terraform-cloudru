#!/bin/bash
# Запускаем на Маке после terraform apply.
set -e
cd "$(dirname "$0")"

BUILD=$(terraform output -raw build_ip)
PROD=$(terraform output -raw prod_ip)
KEY=${SSH_KEY:-$HOME/.ssh/id_ed25519}
REPO='ssh://git@repo.cloud.ru/bff05599-f09b-4436-be35-975d31d7d8ce/app42-java.git'

# На первой машине ставим Maven и собираем приложение из Cloud.ru Repo.
ssh -A -i "$KEY" ubuntu@"$BUILD" "sudo apt-get update && sudo apt-get install -y git maven openjdk-17-jdk && GIT_SSH_COMMAND='ssh -o StrictHostKeyChecking=accept-new' git clone '$REPO' app42 && cd app42 && mvn -B package"

# Забираем готовый JAR и отправляем на вторую машину.
mkdir -p artifacts
scp -i "$KEY" ubuntu@"$BUILD":app42/target/app42.jar artifacts/app42.jar
scp -i "$KEY" artifacts/app42.jar ubuntu@"$PROD":/tmp/app42.jar

# На второй машине запускаем приложение как службу.
ssh -i "$KEY" ubuntu@"$PROD" 'sudo apt-get update && sudo apt-get install -y openjdk-17-jre-headless && sudo mv /tmp/app42.jar /opt/app42.jar && sudo tee /etc/systemd/system/app42.service >/dev/null <<EOF
[Unit]
Description=Java App42
After=network.target
[Service]
ExecStart=/usr/bin/java -jar /opt/app42.jar
Restart=always
[Install]
WantedBy=multi-user.target
EOF
sudo systemctl daemon-reload && sudo systemctl enable --now app42'

echo "Приложение: http://$PROD:8080/"

