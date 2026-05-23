# rsync over SSH Docker

宿主机不需要安装或开放 SSH。所有 SSH 和 rsync 都在容器里完成，传输走 SSH 加密。

默认约定：

- 宿主机目录：`./data`
- 容器目录：`/data`
- rsync module 名称：`backup`
- 容器内 SSH 端口：`22`
- 宿主机暴露端口：由 `SSH_PORT` 控制，默认 `2222`

项目里已经单独创建了 `data` 目录。它有两个用途：

- 本地容器从远程服务器拉取数据时，数据会下载到 `./data`。
- 远程服务器连接本地容器下载数据时，下载的也是宿主机 `./data` 目录里的内容。

## 1. 远程服务器连接本地容器

只需要改这 3 个环境变量：

```env
SSH_PORT=2222
SSH_USER=backup
SSH_PASSWORD=change-me
```

服务端启动命令（在“本地/宿主机”执行）：

```bash
cp .env.example .env
docker compose up -d --build rsync-server
```

查看服务端状态/日志：

```bash
docker compose ps
docker compose logs -f rsync-server
```

停止服务端：

```bash
docker compose down
```

远程服务器推送到本地容器：

```bash
rsync -az --info=progress2 -e "ssh -p 2222" /src/ backup@你的宿主机IP:/data/
```

远程服务器从本地容器拉取：

```bash
rsync -az --info=progress2 -e "ssh -p 2222" backup@你的宿主机IP:/data/ /restore/
```

rsync module over SSH 推送：

```bash
rsync -az --info=progress2 -e "ssh -p 2222 -l backup" /src/ 你的宿主机IP::backup/
```

rsync module over SSH 拉取：

```bash
rsync -az --info=progress2 -e "ssh -p 2222 -l backup" 你的宿主机IP::backup/ /restore/
```

上面的 `:路径` 和 `::backup` 都是通过 SSH 连接容器，不开放裸 `873` 端口。

## 2. 本地容器连接远程服务器

只需要改这些环境变量：

```env
RSYNC_MODE=push
REMOTE_HOST=example.com
REMOTE_PORT=22
REMOTE_USER=backup
REMOTE_PASSWORD=remote-password
REMOTE_KEY_PATH=
```

客户端运行命令（在“本地/宿主机”执行，一次性任务）：

```bash
docker compose run --rm rsync-client
```

只构建镜像（可选）：

```bash
docker compose build
```

`RSYNC_MODE` 可选：

| 模式 | 作用 |
| --- | --- |
| `push` | `./data/` 推送到远程 `/data/` |
| `pull` | 远程 `/data/` 拉取到 `./data/` |
| `push-module` | `./data/` 推送到远程 `backup` module |
| `pull-module` | 远程 `backup` module 拉取到 `./data/` |

使用私钥时，把 `REMOTE_KEY_PATH` 设置成宿主机上的私钥路径：

```env
REMOTE_PASSWORD=
REMOTE_KEY_PATH=/home/me/.ssh/id_ed25519
```

密码和私钥二选一即可；都填时 SSH 会先尝试私钥，再尝试密码。

## 3. 构建检查

`Dockerfile` 会安装：

- `openssh-server`
- `openssh-client`
- `rsync`
- `sshpass`

构建时会检查 `rsync` 主版本大于等于 `3`。
