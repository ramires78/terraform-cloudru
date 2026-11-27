# Terraform Cloud.ru — домашка

Terraform создаёт две виртуалки:

- **tf-build** — собирает Java через Maven.
- **tf-prod** — запускает готовый JAR.

Java-код лежит в **Cloud.ru Evolution Repo**. Папка `java-app` — исходники, которые надо один раз залить в `app42-java` в Evolution Repo. В GitHub сдаём эту домашку целиком.

## Что сделать

1. Добавить содержимое `java-app` в Evolution Repo `app42-java`.
2. Добавить публичный SSH-ключ Мака в Evolution Repo. Для клонирования нужен работающий `ssh-agent` с этим ключом.
3. В Cloud.ru взять ID существующей подсети и группы безопасности. Группа должна разрешать SSH (22) и приложение (8080), а также исходящие подключения.
4. Сделать настройки:

```bash
cp terraform.tfvars.example terraform.tfvars
nano terraform.tfvars
```

5. Создать новый ключ доступа сервисного аккаунта Cloud.ru и передать секреты через переменные окружения (не в Git):

```bash
export TF_VAR_auth_key_id='ВАШ_KEY_ID'
export TF_VAR_auth_secret='ВАШ_SECRET'
```

6. Поднять две ВМ:

```bash
terraform init
terraform validate
terraform apply
```

7. Запустить сборку и приложение (на Маке с настроенным ssh-agent):

```bash
bash deploy.sh
```

Адрес приложения: `http://IP_ПРОДА:8080/`. IP можно посмотреть командой `terraform output`.

## Удаление

```bash
terraform destroy
```

`.tfvars`, state и ключи в Git не добавлять. Если Cloud.ru временно не создаёт ВМ из-за ограничений, это не ошибка Terraform.


## Зеркало Terraform

Провайдер Cloud.ru скачиваем через зеркало Cloud.ru.

```bash
export TF_CLI_CONFIG_FILE="$PWD/terraform.rc"
terraform init
```
