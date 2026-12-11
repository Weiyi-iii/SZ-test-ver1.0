param([switch]$Serve)

$ErrorActionPreference = 'Stop'
$appRoot = [IO.Path]::GetFullPath($PSScriptRoot).TrimEnd([IO.Path]::DirectorySeparatorChar)
$port = 18765
$appUrl = "http://127.0.0.1:$port/"

function Start-LocalAppServer {
    $python = Get-Command python.exe -ErrorAction SilentlyContinue
    if (-not $python) { $python = Get-Command pythonw.exe -ErrorAction SilentlyContinue }
    if (-not $python) { throw 'Windows 桌面启动需要安装 Python。' }
    $serverArguments = "-m http.server $port --bind 127.0.0.1 --directory `"$appRoot`""
    Start-Process -FilePath $python.Source -ArgumentList $serverArguments -WindowStyle Hidden
}

function Test-LocalAppServer {
    try {
        return [bool](Get-NetTCPConnection -State Listen -LocalPort $port -ErrorAction Stop)
    } catch {
        return $false
    }
}

if ($Serve) {
    if (-not (Test-LocalAppServer)) { Start-LocalAppServer }
    exit
}

if (-not (Test-LocalAppServer)) {
    Start-LocalAppServer
    $serverReady = $false
    for ($attempt = 0; $attempt -lt 40; $attempt++) {
        Start-Sleep -Milliseconds 150
        if (Test-LocalAppServer) { $serverReady = $true; break }
    }
    if (-not $serverReady) { throw '深游图本地服务未能启动。' }
}

$edgeCandidates = @(
    "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe",
    "$env:ProgramFiles\Microsoft\Edge\Application\msedge.exe"
)
$edgePath = $edgeCandidates | Where-Object { $_ -and [IO.File]::Exists($_) } | Select-Object -First 1
if ($edgePath) {
    Start-Process -FilePath $edgePath -ArgumentList "--app=$appUrl"
} else {
    Start-Process -FilePath $appUrl
}
