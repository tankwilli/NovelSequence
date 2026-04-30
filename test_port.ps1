$l = New-Object System.Net.HttpListener
$l.Prefixes.Add("http://localhost:9001/")
$l.Start()
Write-Host "Server started on port 9001"
Start-Sleep -Seconds 2
$l.Stop()
$l.Close()
