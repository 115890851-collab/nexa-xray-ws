# NexaCloud 免费部署 Xray 节点（保姆级教程）

在 [NexaCloud](https://nexaclouds.online/) 免费档上部署一个 VLESS + XHTTP 节点，
不用绑卡，不用买服务器，跟着步骤走大概十分钟搞定。

实测记录（2026-12-12）：节点部署成功并正常使用，出口 IP 为 AWS us-east-2
（美国俄亥俄州哥伦布），Scamalytics 欺诈分 2/100（Low Risk），
ip-api 标记 `proxy: false`。IP 纯净度以你部署时实际分配的为准。

## 为什么是这个方案

NexaCloud 免费档给的是容器，不是 VPS：

- 5 个项目，2 核 / 512MB 内存，100GB 月流量
- 100 万次请求/月，每天 20 次部署
- 不用绑卡，容器不休眠
- 支持任意 Dockerfile，构建走你自己的 GitHub Actions
- 部署后给一个 `项目名.nexaclouds.online` 的 HTTPS 域名

它没有公网端口分配，只有一个 HTTP 入口，所以 REALITY、Hysteria2、TUIC
这类需要裸 TCP/UDP 的协议用不了，只能走套在 HTTPS 里的传输。

本方案用 **VLESS + XHTTP（packet-up 模式）**。不要用 WebSocket：
实测 WebSocket 升级握手在平台边缘层（Cloudflare + Caddy）会挂住，
始终不回 101；XHTTP packet-up 走普通 HTTP 请求，一次就通，
也是新版 Xray 推荐的传输方式。

架构：容器里跑 nginx + Xray。nginx 监听平台注入的 `$PORT`，
普通访问返回一个静态页（看着就是个普通小站），
只有访问你设定的秘密路径时才把流量转给 Xray。
TLS 由平台在 HTTPS 域名处终止，容器内只说普通 HTTP。

密钥不写进仓库，全部走环境变量，仓库公开也安全。

## 第一步：注册 NexaCloud

1. 打开 [nexaclouds.online](https://nexaclouds.online/) 注册账号，邮箱即可，不用绑卡。
2. 进入控制台，确认能看到 Projects 页面。

## 第二步：Fork 本仓库

把本仓库 Fork 到你自己的 GitHub 账号下。
仓库里只有几个文件：`Dockerfile`、`entrypoint.sh`、`index.html`，
不需要改任何代码。

## 第三步：在 NexaCloud 创建项目

1. 控制台 Projects 页面点 **New Project**。
2. 选择从 GitHub 导入，授权时只勾你 Fork 的这个仓库，不要全选。
3. 项目类型选 **Server app**（关键：选错了没有常驻容器）。
4. 构建方式保持自动识别的 Dockerfile，不要改。
5. 项目名随便起，它会变成你的域名 `项目名.nexaclouds.online`，
   起个低调的名字。

## 第四步：设置环境变量

在项目的 Environment Variables 里添加两个变量：

| 变量 | 说明 |
|---|---|
| `UUID` | 节点 UUID，自己生成一个，格式 `xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx` |
| `WS_PATH` | 秘密路径，随机字符串，如 `/a1b2c3d4e5f6`，越随机越好 |

UUID 可以用在线生成器，或者本地跑 `uuidgen`。
这两个值不要写进仓库、不要公开分享。

可选变量 `TUNNEL_TOKEN`：如果你想用自己的域名走 Cloudflare Tunnel，
填命名隧道的 token，并把隧道公网主机名指向 `http://127.0.0.1:18080`。
不填完全没影响，平台域名已经够用。

## 第五步：部署

点 **Deploy**。构建在你自己的 GitHub Actions 里跑，大概两三分钟。
部署成功后打开 `https://项目名.nexaclouds.online/`，
能看到静态页就说明容器活了。

之后改代码 push 到 main 分支会自动重新部署。

## 第六步：客户端连接

参数：

- 协议：VLESS
- 地址：`项目名.nexaclouds.online`
- 端口：`443`
- UUID：你设置的那个
- 加密：`none`
- 传输：`xhttp`，模式 `packet-up`
- 路径：你设置的 `WS_PATH`
- TLS：开，SNI 和 Host 都填 `项目名.nexaclouds.online`

链接模板，改三处导入即可：

```
vless://你的UUID@项目名.nexaclouds.online:443?encryption=none&security=tls&type=xhttp&mode=packet-up&host=项目名.nexaclouds.online&path=%2F你的路径#nexa
```

注意路径里的 `/` 在链接中要写成 `%2F`。

客户端需要支持 XHTTP：v2rayNG、v2rayN 新版、Hiddify、Streisand 等都可以；
老客户端没有这个传输选项的话先更新。

## 踩坑记录（都替你踩过了）

1. **别用 WebSocket**：升级握手在平台边缘层挂住，不回 101。
   用 XHTTP packet-up，本仓库已经是这个配置。
2. **nginx 权限**：平台容器是 root 身份但砍了权限（无 CAP_CHOWN/CAP_SETUID，
   `/run` 不可写），nginx 默认 worker 用户 uid 100 启动时 chown 临时目录被拒，
   容器反复重启。解法是配置里 `user root;`，pid 和临时目录全放 `/tmp`。
   `entrypoint.sh` 里已经处理好，不要改回去。
3. **部署报 503**：平台接收端偶尔抽风，不是你的代码问题，
   等几分钟重新部署即可，别乱改配置。
4. **健康检查**：平台要求容器在 2 分钟内在 `$PORT` 上回答 HTTP，
   本方案的静态页就是干这个的，不要删 `index.html`。

## 限制和提醒

- 服务器在美东，国内延迟 180ms 起，刷网页看视频可以，打游戏别指望。
- 免费档 100GB 月流量、100 万次请求上限；packet-up 请求数偏多，
  重度使用留意用量，超了可能被限速或暂停。
- 只有 HTTPS 传输，没有裸 TCP/UDP。
- 节点不要公开分享，UUID 和路径泄露就等于节点公开。
- 新平台能活多久没人知道，当备用节点或轻量自用，
  不要把唯一节点押在它身上。
- 请遵守平台条款和当地法律法规，自行承担使用风险。

## 文件说明

- `Dockerfile`：Alpine + nginx + Xray-core（构建时下载最新版）
- `entrypoint.sh`：按环境变量生成 Xray/nginx 配置并启动，任一进程退出则容器退出重启
- `index.html`：静态伪装页，同时满足平台健康检查
- `README.md`：英文版说明
