# AeroGlobe 普通虚拟主机部署说明

## 适用环境

本版本是纯静态网站，只需要普通虚拟主机能够提供 HTML、CSS、JSON 和 PNG 文件即可。无需 Node.js、PHP、数据库、反向代理或 WebSocket。

## 部署步骤

1. 将压缩包内的**全部内容**上传到网站目录。
2. 确认 `index.html` 位于要访问目录的根部，例如：
   - 网站根目录：`public_html/index.html`
   - 子目录：`public_html/sim/index.html`
3. 确认 `assets/` 和 `css/` 目录没有被漏传。
4. 访问域名或子目录地址，例如 `https://example.com/sim/`。
5. 如果主机支持 HTTPS，请优先使用 HTTPS。

## 本地测试

Windows 可双击 `start-local.bat`。Linux/macOS 或主机测试可执行：

```bash
cd src   # 必须先进入 index.html 所在目录，否则首页会 404
python3 -m http.server 8080
```

然后打开 `http://127.0.0.1:8080/`。

## 服务器要求

服务器只需正常返回以下文件：

- `index.html`：`text/html`
- `css/app.css`：`text/css`
- `assets/data/*.json`：任意可被浏览器读取的静态响应类型即可
- `assets/terrain/*.png`：`image/png`

项目使用相对路径，因此放在域名根目录或任意子目录都可以运行。部署包特意不包含 `.htaccess`，这样在 Nginx、Apache 受限虚拟主机和其他普通静态主机上都不会因为 Apache 配置指令导致 500 错误。若主机支持 Brotli/Gzip，可自行开启静态压缩以减少首次加载时间。

## 常见问题

- 不要直接双击 `index.html`，应通过 HTTP/HTTPS 访问。
- 页面卡在加载时，先检查 `assets/terrain/height.png` 是否完整上传。
- 若控制面板有“静态文件访问限制”或防盗链设置，请允许 `.json` 和 `.png` 文件被同站点页面读取。
- 若网站放在子目录，不能只上传 `index.html`，必须连同 `assets/` 和 `css/` 一起上传。
