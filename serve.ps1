param(
  [int]$Port = 8080,
  [string]$Root = $PSScriptRoot
)

$ErrorActionPreference = 'Stop'
if (-not $Root) { $Root = (Get-Location).Path }
$RootFull = [System.IO.Path]::GetFullPath($Root).TrimEnd('\') + '\'

$mimeTypes = @{
  '.html'        = 'text/html; charset=utf-8'
  '.htm'         = 'text/html; charset=utf-8'
  '.css'         = 'text/css; charset=utf-8'
  '.js'          = 'application/javascript; charset=utf-8'
  '.webmanifest' = 'application/manifest+json; charset=utf-8'
  '.xml'         = 'application/xml; charset=utf-8'
  '.txt'         = 'text/plain; charset=utf-8'
  '.svg'         = 'image/svg+xml'
  '.png'         = 'image/png'
  '.jpg'         = 'image/jpeg'
  '.jpeg'        = 'image/jpeg'
  '.webp'        = 'image/webp'
  '.gif'         = 'image/gif'
  '.ico'         = 'image/x-icon'
  '.woff2'       = 'font/woff2'
}

$blockedExts = @('.ps1', '.md', '.env', '.log', '.bak', '.config', '.yml', '.yaml', '.lock')
$blockedNames = @('_headers', 'vercel.json', 'package.json', 'package-lock.json')

$csp = "default-src 'self'; img-src 'self' data: https:; style-src 'self' 'unsafe-inline' https://fonts.googleapis.com; font-src 'self' https://fonts.gstatic.com; script-src 'self' https://cdn.jsdelivr.net; connect-src 'self'; base-uri 'self'; frame-ancestors 'none'; form-action 'self' https://wa.me mailto:"

$prefix = "http://localhost:$Port/"
$listener = New-Object System.Net.HttpListener
$listener.Prefixes.Add($prefix)
$listener.Start()

Write-Host "Prime Vending hardened local server running at $prefix"
Write-Host "Serving folder: $RootFull"
Write-Host "Press Ctrl+C to stop."

try {
  while ($listener.IsListening) {
    $ctx = $listener.GetContext()
    $req = $ctx.Request
    $res = $ctx.Response

    try {
      # Security headers on every response
      $res.AddHeader('X-Content-Type-Options', 'nosniff')
      $res.AddHeader('X-Frame-Options', 'DENY')
      $res.AddHeader('Referrer-Policy', 'strict-origin-when-cross-origin')
      $res.AddHeader('Cross-Origin-Opener-Policy', 'same-origin')
      $res.AddHeader('Cross-Origin-Resource-Policy', 'same-origin')
      $res.AddHeader('X-Permitted-Cross-Domain-Policies', 'none')
      $res.AddHeader('X-DNS-Prefetch-Control', 'off')
      $res.AddHeader('Permissions-Policy', 'camera=(), microphone=(), geolocation=(), payment=()')
      $res.AddHeader('Content-Security-Policy', $csp)

      if ($req.HttpMethod -ne 'GET' -and $req.HttpMethod -ne 'HEAD') {
        $res.StatusCode = 405
        $res.AddHeader('Allow', 'GET, HEAD')
        $bytes = [System.Text.Encoding]::UTF8.GetBytes('405 Method Not Allowed')
        $res.ContentType = 'text/plain; charset=utf-8'
        $res.ContentLength64 = $bytes.Length
        $res.OutputStream.Write($bytes, 0, $bytes.Length)
        continue
      }

      if ($req.Url.OriginalString.Length -gt 2048) {
        $res.StatusCode = 414
        $bytes = [System.Text.Encoding]::UTF8.GetBytes('414 URI Too Long')
        $res.ContentType = 'text/plain; charset=utf-8'
        $res.ContentLength64 = $bytes.Length
        $res.OutputStream.Write($bytes, 0, $bytes.Length)
        continue
      }

      $urlPath = [System.Uri]::UnescapeDataString($req.Url.AbsolutePath)
      if ($urlPath -eq '/' -or $urlPath -eq '') { $urlPath = '/index.html' }

      $relPath = $urlPath.TrimStart('/').Replace('/', '\')
      $fullPath = [System.IO.Path]::GetFullPath((Join-Path $RootFull $relPath))

      # Block path traversal and hidden/server/config files
      $leaf = [System.IO.Path]::GetFileName($fullPath).ToLowerInvariant()
      $ext = [System.IO.Path]::GetExtension($fullPath).ToLowerInvariant()
      $hasDotSegment = ($relPath -split '\\') | Where-Object { $_.StartsWith('.') }
      if (-not $fullPath.StartsWith($RootFull, [System.StringComparison]::OrdinalIgnoreCase) -or $hasDotSegment -or ($blockedExts -contains $ext) -or ($blockedNames -contains $leaf)) {
        $res.StatusCode = 403
        $bytes = [System.Text.Encoding]::UTF8.GetBytes('403 Forbidden')
        $res.ContentType = 'text/plain; charset=utf-8'
        $res.ContentLength64 = $bytes.Length
        $res.OutputStream.Write($bytes, 0, $bytes.Length)
        continue
      }

      if (Test-Path -Path $fullPath -PathType Container) {
        $fullPath = Join-Path $fullPath 'index.html'
        $ext = '.html'
      }

      if (-not (Test-Path -Path $fullPath -PathType Leaf)) {
        $res.StatusCode = 404
        $bytes = [System.Text.Encoding]::UTF8.GetBytes('404 Not Found')
        $res.ContentType = 'text/plain; charset=utf-8'
        $res.ContentLength64 = $bytes.Length
        $res.OutputStream.Write($bytes, 0, $bytes.Length)
        continue
      }

      $res.ContentType = if ($mimeTypes.ContainsKey($ext)) { $mimeTypes[$ext] } else { 'application/octet-stream' }
      $cacheCtrl = if ($ext -eq '.html') { 'no-store' } else { 'no-cache' }
      $res.AddHeader('Cache-Control', $cacheCtrl)

      $bytes = [System.IO.File]::ReadAllBytes($fullPath)
      $res.StatusCode = 200
      $res.ContentLength64 = $bytes.Length
      if ($req.HttpMethod -ne 'HEAD') {
        $res.OutputStream.Write($bytes, 0, $bytes.Length)
      }
    } catch {
      try {
        $res.StatusCode = 500
        $bytes = [System.Text.Encoding]::UTF8.GetBytes('500 Internal Server Error')
        $res.ContentType = 'text/plain; charset=utf-8'
        $res.ContentLength64 = $bytes.Length
        $res.OutputStream.Write($bytes, 0, $bytes.Length)
      } catch {}
    } finally {
      try { $res.OutputStream.Close() } catch {}
      try { $res.Close() } catch {}
    }
  }
} finally {
  if ($listener.IsListening) { $listener.Stop() }
  $listener.Close()
}
