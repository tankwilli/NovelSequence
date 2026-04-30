$ErrorActionPreference = "Stop"
$port = $args[0]
if (-not $port) { $port = 9001 }

$listener = New-Object System.Net.HttpListener
$listener.Prefixes.Add("http://localhost:$port/")
$listener.Start()
Write-Host "NOVA Sequence server started on http://localhost:$port/"
Write-Host "Serving files from: C:\Projects\NovelSequenceApp\nova_sequence\build\web"
Write-Host "Press Ctrl+C to stop..."

try {
    while ($listener.IsListening) {
        $context = $listener.GetContext()
        $request = $context.Request
        $response = $context.Response
        
        $filePath = "C:\Projects\NovelSequenceApp\nova_sequence\build\web\" + $request.Url.LocalPath.TrimStart("/")
        if ($filePath -eq "C:\Projects\NovelSequenceApp\nova_sequence\build\web\") {
            $filePath = "C:\Projects\NovelSequenceApp\nova_sequence\build\web\index.html"
        }
        if (-not (Test-Path $filePath)) {
            # SPA fallback: return index.html so client-side routing still works.
            $filePath = "C:\Projects\NovelSequenceApp\nova_sequence\build\web\index.html"
        }
        
        if (Test-Path $filePath) {
            $content = Get-Content $filePath -Raw -Encoding Byte
            $response.ContentType = if ($filePath -match "\.js$") {
                "application/javascript"
            } elseif ($filePath -match "\.html$") {
                "text/html"
            } elseif ($filePath -match "\.json$") {
                "application/json"
            } elseif ($filePath -match "\.css$") {
                "text/css"
            } elseif ($filePath -match "\.svg$") {
                "image/svg+xml"
            } elseif ($filePath -match "\.png$") {
                "image/png"
            } elseif ($filePath -match "\.jpg$|\.jpeg$") {
                "image/jpeg"
            } elseif ($filePath -match "\.webp$") {
                "image/webp"
            } elseif ($filePath -match "\.wasm$") {
                "application/wasm"
            } else {
                "application/octet-stream"
            }
            $response.StatusCode = 200
            $response.ContentLength64 = $content.Length
            $response.OutputStream.Write($content, 0, $content.Length)
        } else {
            $response.StatusCode = 404
            $buffer = [System.Text.Encoding]::UTF8.GetBytes("Not Found")
            $response.OutputStream.Write($buffer, 0, $buffer.Length)
        }
        $response.Close()
    }
} finally {
    $listener.Stop()
    $listener.Close()
}
