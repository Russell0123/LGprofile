# 作品牆 local editor server: serves this folder at http://localhost:8765/ and opens the browser.
# Uses only Windows' built-in PowerShell (.NET HttpListener). Close this window to stop.
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$port = 8765
$listener = New-Object System.Net.HttpListener
$listener.Prefixes.Add("http://localhost:$port/")
try { $listener.Start() }
catch {
  Write-Host ""
  Write-Host "無法啟動：連接埠 $port 已被占用（可能已經開著另一個作品牆視窗）。" -ForegroundColor Yellow
  Write-Host "若已經開著，直接在瀏覽器打開 http://localhost:$port/ 即可。"
  Read-Host "按 Enter 關閉"
  exit 1
}
$types = @{
  '.html'='text/html; charset=utf-8'; '.js'='text/javascript; charset=utf-8'; '.css'='text/css; charset=utf-8'
  '.json'='application/json; charset=utf-8'; '.txt'='text/plain; charset=utf-8'; '.md'='text/plain; charset=utf-8'
  '.png'='image/png'; '.jpg'='image/jpeg'; '.jpeg'='image/jpeg'; '.gif'='image/gif'; '.webp'='image/webp'
  '.avif'='image/avif'; '.svg'='image/svg+xml'; '.bmp'='image/bmp'; '.ico'='image/x-icon'; '.woff2'='font/woff2'
}
$full = [System.IO.Path]::GetFullPath($root)
Write-Host ""
Write-Host "作品牆編輯器已啟動：http://localhost:$port/" -ForegroundColor Green
Write-Host "編輯時請保持這個視窗開著；編輯完關掉這個視窗即可。"
Write-Host ""
Start-Process "http://localhost:$port/"
while ($listener.IsListening) {
  try { $ctx = $listener.GetContext() } catch { break }
  $res = $ctx.Response
  try {
    $rel = [System.Uri]::UnescapeDataString($ctx.Request.Url.AbsolutePath).TrimStart('/')
    if ($rel -eq '') { $rel = 'index.html' }
    $path = [System.IO.Path]::GetFullPath((Join-Path $root $rel))
    if (-not $path.StartsWith($full, [System.StringComparison]::OrdinalIgnoreCase) -or -not (Test-Path -LiteralPath $path -PathType Leaf)) {
      $res.StatusCode = 404; $b = [System.Text.Encoding]::UTF8.GetBytes('Not found')
    } else {
      $ext = [System.IO.Path]::GetExtension($path).ToLower()
      $res.ContentType = if ($types.ContainsKey($ext)) { $types[$ext] } else { 'application/octet-stream' }
      $res.Headers['Cache-Control'] = 'no-cache'
      $b = [System.IO.File]::ReadAllBytes($path)
    }
    $res.ContentLength64 = $b.Length
    $res.OutputStream.Write($b, 0, $b.Length)
  } catch { try { $res.StatusCode = 500 } catch {} }
  finally { try { $res.OutputStream.Close() } catch {} }
}
