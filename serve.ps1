param([int]$Port = 8080)

# Minimal dependency-free static server. Windows PowerShell 5.1 compatible.
# TcpListener is used instead of HttpListener so no URL ACL / admin rights are
# needed on the user's machine.

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $MyInvocation.MyCommand.Path

$mime = @{
  '.html' = 'text/html; charset=utf-8'
  '.htm'  = 'text/html; charset=utf-8'
  '.js'   = 'text/javascript; charset=utf-8'
  '.mjs'  = 'text/javascript; charset=utf-8'
  '.css'  = 'text/css; charset=utf-8'
  '.json' = 'application/json; charset=utf-8'
  '.png'  = 'image/png'
  '.jpg'  = 'image/jpeg'
  '.jpeg' = 'image/jpeg'
  '.svg'  = 'image/svg+xml'
  '.webp' = 'image/webp'
  '.avif' = 'image/avif'
  '.woff' = 'font/woff'
  '.woff2' = 'font/woff2'
  '.mp3'  = 'audio/mpeg'
  '.wav'  = 'audio/wav'
  '.ico'  = 'image/x-icon'
}

$rootSep = $root.TrimEnd([IO.Path]::DirectorySeparatorChar) + [IO.Path]::DirectorySeparatorChar
$requestedPort = $Port

$listener = $null
$startedPort = $null
foreach ($tryPort in $Port..($Port + 5)) {
  try {
    $candidate = [System.Net.Sockets.TcpListener]::new([System.Net.IPAddress]::Loopback, $tryPort)
    $candidate.Start()
    $listener = $candidate
    $startedPort = $tryPort
    break
  } catch {
    $listener = $null
  }
}
if (-not $listener) {
  Write-Host "AeroGlobe: 端口 $Port 至 $($Port + 5) 均被占用，请关闭占用端口的程序，或用 -Port 参数换一个端口再试，例如：powershell -File serve.ps1 -Port 8090"
  exit 1
}
$Port = $startedPort
if ($startedPort -ne $requestedPort) { Write-Host "AeroGlobe: 注意：端口 $requestedPort 已被占用，已自动改用 $startedPort。" }
$url = "http://127.0.0.1:$Port/"
Write-Host "AeroGlobe local preview: $url"
Write-Host "Close this window to stop the server."
if (-not $env:AEROGLOBE_NO_BROWSER) { Start-Process $url }

try {
  while ($true) {
    $client = $listener.AcceptTcpClient()
    $client.ReceiveTimeout = 5000
    $client.SendTimeout = 5000
    try {
      $stream = $client.GetStream()
      $reader = New-Object System.IO.StreamReader($stream, [System.Text.Encoding]::ASCII)
      $requestLine = $reader.ReadLine()
      if (-not $requestLine) { continue }
      while ($true) {
        $line = $reader.ReadLine()
        if ([string]::IsNullOrEmpty($line)) { break }
      }
      $path = '/'
      if ($requestLine -match '^GET\s+([^\s]+)') { $path = $Matches[1] }
      elseif ($requestLine -match '^([A-Z]+)\s') { $m405 = $Matches[1]; $b405 = if ($m405 -eq 'HEAD') { @() } else { [Text.Encoding]::ASCII.GetBytes('method not allowed') }; $head405 = "HTTP/1.1 405 Method Not Allowed`r`nContent-Type: text/plain; charset=utf-8`r`nContent-Length: $($b405.Length)`r`nCache-Control: no-store`r`nConnection: close`r`n`r`n"; $hb405 = [Text.Encoding]::ASCII.GetBytes($head405); $stream.Write($hb405, 0, $hb405.Length); if ($b405.Length -gt 0) { $stream.Write($b405, 0, $b405.Length) }; $stream.Flush(); continue }
      $path = $path.Split('?')[0]
      if ($path -eq '/') { $path = '/index.html' }
      $rel = [Uri]::UnescapeDataString($path).TrimStart('/').Replace('/', [IO.Path]::DirectorySeparatorChar)
      $full = [IO.Path]::GetFullPath((Join-Path $root $rel))
      $status = '404 Not Found'
      $ctype = 'text/plain; charset=utf-8'
      $body = [Text.Encoding]::UTF8.GetBytes('not found')
      if (-not ($full -eq $root -or $full.StartsWith($rootSep, [StringComparison]::OrdinalIgnoreCase))) {
        $status = '403 Forbidden'
        $body = [Text.Encoding]::UTF8.GetBytes('forbidden')
      } elseif (Test-Path -LiteralPath $full -PathType Leaf) {
        $status = '200 OK'
        $ext = [IO.Path]::GetExtension($full).ToLowerInvariant()
        if ($mime.ContainsKey($ext)) { $ctype = $mime[$ext] }
        else { $ctype = 'application/octet-stream' }
        $body = [IO.File]::ReadAllBytes($full)
      }
      $head = "HTTP/1.1 $status`r`nContent-Type: $ctype`r`nContent-Length: $($body.Length)`r`nCache-Control: no-store`r`nConnection: close`r`n`r`n"
      $hb = [Text.Encoding]::ASCII.GetBytes($head)
      $stream.Write($hb, 0, $hb.Length)
      $stream.Write($body, 0, $body.Length)
      $stream.Flush()
    } catch {
      # One failed request must not take the server down.
    } finally {
      $client.Close()
    }
  }
} finally {
  $listener.Stop()
}