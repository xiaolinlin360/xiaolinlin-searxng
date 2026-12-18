# Xiaolinlin SearXNG

[在线搜索](https://xsearxng.xiaolinlin.xyz/) · [接口文档](docs/search-api.md) · [Apifox / OpenAPI](docs/searxng.openapi.json) · [部署记录](https://github.com/xiaolinlin360/xiaolinlin-searxng/actions)

## AI 搜索接口

向 `https://xsearxng.xiaolinlin.xyz/search` 发送 GET 请求，或用 POST 提交 URL 编码表单。中文查询建议指定 `360 search`，减少等待其他上游引擎超时的时间。

```sh
curl -G 'https://xsearxng.xiaolinlin.xyz/search' \
  --data-urlencode 'q=Spring Boot 教程' \
  --data-urlencode 'engines=360 search' \
  --data-urlencode 'format=json'
```

从 `results` 取标题、摘要和链接，检查 `unresponsive_engines` 了解上游错误。查询会发送给外部引擎，请勿传入密码、令牌或私人资料。线上服务公开访问，Nginx 对首页和搜索路径合计限制为每秒 3 次，允许短时突发 10 次。遇到 HTTP 429 请退避重试。

## 本地运行

安装 Docker Compose，在仓库根目录首次运行以下命令。已有 `.env` 时请保留原文件。

```sh
python -c "import secrets; open('.env', 'x').write('SEARXNG_SECRET=' + secrets.token_hex(32) + '\\n')"
docker compose up -d
```

访问 [本地首页](http://localhost:4000/)，或请求 [健康检查](http://localhost:4000/healthz)。修改 `config/settings.yml` 后执行 `docker compose restart searxng`。修改环境变量后执行 `docker compose up -d`。

## 自动部署

推送到 `main` 会触发 [部署工作流](.github/workflows/deploy.yml)。也可在 Actions 中选择最新的 main 手动运行。服务器只接受当前 main 的提交，工作目录为 `~/xiaolinlin-searxng`。如需回退，在 main 上用 `git revert` 撤销有问题的提交并推送。

- GitHub Actions 的仓库 Secrets 为 `SSH_HOST`、`SSH_USERNAME`、`SSH_KEY` 和 `SSH_KNOWN_HOSTS`。SSH 使用专用密钥并验证服务器主机公钥。
- 服务器的 `authorized_keys` 用 `restrict,command="..."` 限制该密钥只运行 `~/.ssh/xsearxng-update`。此文件是 [update.sh](deploy/update.sh) 的独立副本。更新入口脚本需由管理员单独审核安装。服务器从公开仓库拉取 main，无需 GitHub 私钥。
- 服务器的 `.env` 单独生成，权限为 600，含随机 `SEARXNG_SECRET` 和 `SEARXNG_BASE_URL=https://xsearxng.xiaolinlin.xyz/`。密钥不纳入 Git。
- [部署脚本](deploy/deploy.sh) 使用 Docker Compose 管理 Valkey 和 SearXNG。服务只在宿主机的 `127.0.0.1:4000` 监听。通过容器标签跟踪 `config/` 的 Git 内容哈希，仅更新文档不会重启服务。修改服务配置、镜像或环境变量可能导致几秒中断。
- [Nginx 站点](deploy/nginx.conf) 复用服务器已有的 Cloudflare 源站证书。配置变化时先执行 `nginx -t`，通过后重载。源站与公网均检查 `/healthz`。健康检查不保证上游搜索引擎可用。
