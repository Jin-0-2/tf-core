#!/bin/bash
set -euo pipefail

# 1. JDK 21 + git + jq 설치
dnf install -y java-21-amazon-corretto-headless git jq

# 2. 디렉토리 준비
APP_DIR=/opt/gallery
REPO_DIR=/home/ec2-user/workspace
mkdir -p "$${APP_DIR}"
chown -R ec2-user:ec2-user "$${APP_DIR}"

# 3. 소스 클론 + 빌드
sudo -u ec2-user bash -lc "
set -euo pipefail
cd /home/ec2-user
rm -rf workspace
git clone --filter=blob:none --sparse https://github.com/Jin-0-2/tf-core.git workspace
cd workspace
git sparse-checkout init --no-cone
git sparse-checkout set workloads/gallery-spring-boot
cd workloads/gallery-spring-boot
chmod +x ./mvnw
./mvnw clean package -DskipTests -Dbuild.finalName=gallery
"

# 4. JAR 복사
cp "$${REPO_DIR}/workloads/gallery-spring-boot/target/gallery.jar" "$${APP_DIR}/gallery.jar"
chown ec2-user:ec2-user "$${APP_DIR}/gallery.jar"

# 5. Secrets Manager에서 DB 비밀번호 조회 → 환경 파일로 저장
#    (커맨드라인 인자로 넘기면 ps로 노출되고, 비밀번호의 $ % 문자를 systemd가 해석해 버린다)
DB_SECRET_ARN="${db_secret_arn}"
DB_SECRET_REGION="$(echo "$${DB_SECRET_ARN}" | cut -d: -f4)"
DB_PASSWORD="$(aws secretsmanager get-secret-value \
  --region "$${DB_SECRET_REGION}" \
  --secret-id "$${DB_SECRET_ARN}" \
  --query SecretString --output text | jq -r .password)"

install -m 600 -o root -g root /dev/null "$${APP_DIR}/gallery.env"
printf 'SPRING_DATASOURCE_PASSWORD=%s\n' "$${DB_PASSWORD}" >"$${APP_DIR}/gallery.env"
unset DB_PASSWORD

# 6. systemd 서비스 등록
cat >/etc/systemd/system/gallery.service <<EOF
[Unit]
Description=Gallery Spring Boot
After=network.target

[Service]
Type=simple
User=ec2-user
CapabilityBoundingSet=CAP_NET_BIND_SERVICE
AmbientCapabilities=CAP_NET_BIND_SERVICE
WorkingDirectory=/opt/gallery
EnvironmentFile=/opt/gallery/gallery.env
ExecStart=/usr/bin/java -jar /opt/gallery/gallery.jar --spring.profiles.active=${profile} --server.port=${server_port} --spring.datasource.url=jdbc:mariadb://${db_host}:${db_port}/${db_name} --spring.datasource.username=${db_username} --app.storage.type=s3 --app.storage.s3.bucket=${s3_bucket}
Restart=always
RestartSec=5
SuccessExitStatus=143

[Install]
WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable --now gallery.service
