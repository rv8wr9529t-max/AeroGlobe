# AeroGlobe 部署说明 / Deployment Guide

本文档说明如何部署 AeroGlobe v0.9.5 离线单文件版。

This guide explains how to deploy AeroGlobe v0.9.5 Offline Single-File Edition.

## v0.9.5 单文件部署 / v0.9.5 single-file deployment

`index.html` 已内嵌应用代码和运行所需数据。部署到普通静态主机时，只需上传这一个文件，并确保它位于网站根目录。

`index.html` embeds the application code and runtime data. For ordinary static hosting, upload this single file and place it at the site root.

示例目录：

Example locations:

```text
public_html/index.html
public_html/sim/index.html
```

如果放在子目录，访问对应的子目录地址，例如 `https://example.com/sim/`。

When deployed in a subdirectory, open the matching path, such as `https://example.com/sim/`.

## 本地测试 / Local testing

不要使用 `file://` 直接打开文件。请通过 HTTP 服务器访问。

Do not open the file directly with `file://`. Serve it over HTTP.

Windows：双击 `start-local.bat`，然后打开 `http://127.0.0.1:8080/`。

Windows: double-click `start-local.bat`, then open `http://127.0.0.1:8080/`.

Linux/macOS：

Linux/macOS:

```bash
python3 -m http.server 8080
```

然后打开 `http://127.0.0.1:8080/`。

Then open `http://127.0.0.1:8080/`.

## 服务器要求 / Server requirements

服务器只需要正常返回一个 HTML 文件，并支持 HTTPS。无需 Node.js、PHP、数据库、反向代理或 WebSocket。

The server only needs to return one HTML file and support HTTPS. Node.js, PHP, a database, a reverse proxy, and WebSocket are not required.

建议启用 Brotli 或 Gzip 压缩。单文件较大，压缩可以减少首次加载时间。

Brotli or Gzip compression is recommended. The single file is large, and compression can reduce initial load time.

## 完整源码包 / Full source package

仓库还保留了 `css/`、`assets/` 和历史修复报告。这些文件用于源码阅读、历史版本对照和开发维护。v0.9.5 的线上入口是自包含的 `index.html`。

The repository also retains `css/`, `assets/`, and historical fix reports for source inspection, version comparison, and maintenance. The v0.9.5 production entry point is the self-contained `index.html`.

## 常见问题 / Troubleshooting

### 页面无法启动 / The page does not start

确认你是通过 `http://` 或 `https://` 访问，而不是直接双击文件。

Make sure you are using `http://` or `https://`, not opening the file directly.

### 页面加载很慢 / The page loads slowly

首次加载需要读取和解析较大的单文件。请等待加载完成，并确认服务器没有限制 HTML 响应大小。

The first load parses a large single file. Wait for loading to finish and confirm that the server does not limit HTML response size.

### 移动端性能较低 / Low mobile performance

在设置中选择低画质，并关闭不需要的效果。性能取决于设备 GPU 和浏览器的 WebGL 支持。

Select low quality in settings and disable effects you do not need. Performance depends on the device GPU and browser WebGL support.

## 公开站点 / Public site

<https://aeroglobe-bskvvhnx.manus.space>
