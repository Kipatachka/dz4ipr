ФИО: Семененко Сергей Сергеевич

Ожидаемая оценка 8 + 2 за Terraform

В Yandex Cloud через Terraform созданы сеть dz4-tf-network, три подсети (10.20.0.0/24, 10.20.1.0/24, 10.20.2.0/24), две ВМ и балансировщик, на первой ВМ (10.20.1.20) через SSH выполнены hostname и ip -brief address, IP второй ВМ 10.20.2.10, для SSH использовались временные внешние IP первой ВМ 153.51.180.157 и 153.51.168.220 (скриншоты 1-7)

Схема: клиент - балансировщик (итоговый IP 51.250.71.214:80) - две ВМ (порт 8080), серверы автоматически запускаются и отвечают server1 или server2, обе ВМ проходят проверки работоспособности (скрины 9, 12)

После остановки первого сервера все 10 запросов обработал второй, после запуска первого снова отвечали оба (10, 11)

На скриншотах 4-6 у обеих ВМ нет публичных IP, порт 8080 доступен только балансировщику (8), запрос из первой ВМ ко 2 завершился таймаутом (7)

Балансировка проверена через Cloud Shell, отвечают обе ВМ (12)

Запуск из папки проекта:

export YC_TOKEN=$(yc iam create-token)

export YC_CLOUD_ID=$(yc config get cloud-id)

export YC_FOLDER_ID=$(yc config get folder-id)

export TF_CLI_CONFIG_FILE="$PWD/terraform.rc"

export TF_VAR_admin_cidr="$(curl -4fsS https://api.ipify.org)/32"

export TF_VAR_ssh_key_path="$HOME/.ssh/dz4_yandex.pub"

terraform init

terraform plan -var="temporary_ssh=true"

terraform apply -var="temporary_ssh=true"

После проверки по SSH выйти из ВМ и убрать публичный IP:

terraform apply -var="temporary_ssh=false"

Удаление ресурсов:

terraform destroy -var="temporary_ssh=false"
