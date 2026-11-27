#!/bin/bash

# Запускаем после terraform apply.
# Первая виртуалка собирает Java, вторая запускает.

set -e

cd "$(dirname "$0")"

# Получаем IP виртуалок из Terraform.
BUILD=${BUILD_IP:?Не указан IP сборочного сервера}
PROD=${PROD_IP:?Не указан IP продового сервера}

# Наш SSH-ключ.
KEY="$HOME/.ssh/cloud_ru"

# Забираем свежий код из Cloud.ru Repo на Мак.
git -C "$HOME/app42-java" pull

# Копируем исходники на сборочную виртуалку.
ssh -i "$KEY" ubuntu@"$BUILD" "mkdir -p ~/app42"

scp -i "$KEY" "$HOME/app42-java/pom.xml" ubuntu@"$BUILD":~/app42/
scp -i "$KEY" -r "$HOME/app42-java/src" ubuntu@"$BUILD":~/app42/

# Устанавливаем Java и Maven, собираем приложение.
ssh -i "$KEY" ubuntu@"$BUILD" \
  "sudo apt-get update &&
   sudo apt-get install -y openjdk-17-jdk maven &&
   cd ~/app42 &&
   mvn -B package"

# Забираем готовый JAR со сборочной виртуалки.
mkdir -p artifacts

scp -i "$KEY" \
  ubuntu@"$BUILD":app42/target/app42.jar \
  artifacts/app42.jar

# Передаём JAR на продовую виртуалку.
scp -i "$KEY" \
  artifacts/app42.jar \
  ubuntu@"$PROD":/tmp/app42.jar

# Устанавливаем Java на проде.
ssh -i "$KEY" ubuntu@"$PROD" \
  "sudo apt-get update &&
   sudo apt-get install -y openjdk-17-jre-headless &&
   sudo mv /tmp/app42.jar /opt/app42.jar"

# Создаём службу для запуска приложения.
ssh -i "$KEY" ubuntu@"$PROD" \
  'sudo tee /etc/systemd/system/app42.service >/dev/null <<EOF
[Unit]
Description=Java App42
After=network.target

[Service]
ExecStart=/usr/bin/java -jar /opt/app42.jar
Restart=always

[Install]
WantedBy=multi-user.target
EOF'

# Запускаем приложение.
ssh -i "$KEY" ubuntu@"$PROD" \
  "sudo systemctl daemon-reload &&
   sudo systemctl enable --now app42"

echo "Готово! Приложение: http://$PROD:8080/"
