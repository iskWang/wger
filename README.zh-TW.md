# wger 繁體中文本地化部署

這份文件說明如何在 Apple Silicon Mac + OrbStack 上啟動此 fork，使用 `zh_Hant` Web UI 翻譯，並維護後續翻譯更新。

## 環境需求

- Apple Silicon Mac
- OrbStack
- Docker Compose v2
- OpenCC
- GNU gettext（提供 `msgfmt`、`msgmerge`）

建議資料目錄：

```bash
mkdir -p ~/wger-data/{postgres,static,media,cache}
```

建立本機環境檔，並把 secret/password 欄位換成自己的值：

```bash
cp config/prod.env.example config/prod.env
```

## 一鍵啟動

在 repo 根目錄執行：

```bash
docker compose up -d
```

服務啟動後開啟：

```text
http://localhost:8000
```

本地預設管理員帳號：

```text
username: admin
password: adminadmin
```

本 repo 內的部署檔：

- `docker-compose.yml`：本地可直接啟動的 wger、nginx、PostgreSQL、Redis、Celery 設定
- `docker-compose.override.yml`：Apple Silicon/OrbStack、locale 掛載、持久化資料目錄、本地 entrypoint
- `config/prod.env`：本地部署環境變數
- `extras/docker/production/entrypoint.local.sh`：啟動時編譯 `zh_Hant` 翻譯後接回官方 entrypoint

`docker-compose.override.yml` 預設使用 `platform: linux/arm64`，符合 OrbStack 在 Apple Silicon 上的 native arm64 執行模式。

## 語言切換驗收

預設語言維持英文。進入 Web UI 後，在頁尾語言選單選擇「繁體中文」。

切換後檢查這些頁面：

- Dashboard：`http://localhost:8000/dashboard`
- Routines：`http://localhost:8000/routine/overview`
- Exercises：`http://localhost:8000/exercise/overview/`
- Nutrition：`http://localhost:8000/nutrition/overview/`
- Settings：`http://localhost:8000/user/preferences`

若頁面顯示繁體中文，即代表 `zh-hant` 已被 Django 正確載入。

## 翻譯維護

來源翻譯檔：

```text
wger/locale/zh_Hans/LC_MESSAGES/django.po
```

繁體翻譯檔：

```text
wger/locale/zh_Hant/LC_MESSAGES/django.po
```

從簡體中文重新產生繁體中文：

```bash
opencc -c s2twp \
  -i wger/locale/zh_Hans/LC_MESSAGES/django.po \
  -o wger/locale/zh_Hant/LC_MESSAGES/django.po
```

轉換後確認 header：

```po
"Language: zh_Hant\n"
```

本機檢查 `.po` 是否可編譯：

```bash
msgfmt --check \
  --output-file=/tmp/zh_Hant_django.mo \
  wger/locale/zh_Hant/LC_MESSAGES/django.po
```

容器內手動編譯：

```bash
docker compose exec web python3 manage.py compilemessages --locale zh_Hant
```

平常只要修改 `.po` 後重啟 web 容器，`entrypoint.local.sh` 會自動重新編譯：

```bash
docker compose restart web
```

## 上游同步

手動同步上游，不使用 cron 自動 merge。原因是 `.po` 結構變更或新增字串需要人工 review。

```bash
git fetch upstream
git checkout main
git merge upstream/main

msgmerge --update \
  wger/locale/zh_Hant/LC_MESSAGES/django.po \
  wger/locale/django.pot

msgfmt --check \
  --output-file=/tmp/zh_Hant_django.mo \
  wger/locale/zh_Hant/LC_MESSAGES/django.po

docker compose restart web
```

同步後檢查語言選單與核心頁面，確認沒有回退成簡體或英文。

## 容器重啟驗收

確認翻譯不因重啟遺失：

```bash
docker compose restart web
docker compose logs web --tail=80
```

log 內應可看到：

```text
Compiling Traditional Chinese translations
```

驗證 `.po` 修改後會生效：

```bash
docker compose exec web sh -lc \
  "cp wger/locale/zh_Hant/LC_MESSAGES/django.po /tmp/django.po.backup"

# 修改 wger/locale/zh_Hant/LC_MESSAGES/django.po 的任一 msgstr
docker compose restart web

# 確認 UI 顯示變更後還原
docker compose exec web sh -lc \
  "cp /tmp/django.po.backup wger/locale/zh_Hant/LC_MESSAGES/django.po"
docker compose restart web
```

## 行動端存取

本 fork 只覆蓋 Web UI 翻譯。手機建議使用瀏覽器開啟 Web UI，並加到主畫面作為 PWA。

iOS Safari：

1. 開啟 `http://<Mac 或伺服器 IP>:8000`
2. 點分享按鈕
3. 選擇「加入主畫面」
4. 確認名稱後點「加入」

Android Chrome：

1. 開啟 `http://<Mac 或伺服器 IP>:8000`
2. 點右上角選單
3. 選擇「加到主畫面」或「安裝應用程式」
4. 確認名稱後加入

若手機與 Mac 在同一區網，使用 Mac 的區網 IP，例如：

```text
http://192.168.1.10:8000
```

## 常用操作

查看狀態：

```bash
docker compose ps
```

查看 web log：

```bash
docker compose logs web --tail=120
```

停止服務：

```bash
docker compose down
```

清空本機資料需手動刪除 `~/wger-data/`，不要在仍需保留訓練資料時執行。
