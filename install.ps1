param([string]$Archive, [switch]$Test, [switch]$Restore)
$ErrorActionPreference = 'Stop'
if (-not $Archive) {
  $paths = @("$env:LOCALAPPDATA\Programs\OpenCode\resources\app.asar", 'F:\OpenCode\resources\app.asar')
  $Archive = $paths | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
}
if (-not $Archive) {
  Add-Type -AssemblyName System.Windows.Forms
  $picker = New-Object Windows.Forms.OpenFileDialog
  $picker.Title = '选择 OpenCode 安装目录下 resources 里的 app.asar'
  $picker.Filter = 'OpenCode archive|app.asar'
  if ($picker.ShowDialog() -ne 'OK') { exit 1 }
  $Archive = $picker.FileName
}
$Archive = (Resolve-Path -LiteralPath $Archive).Path
$exe = Join-Path (Split-Path (Split-Path $Archive)) 'OpenCode.exe'
if (-not $Test -and (Get-Process OpenCode -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq $exe })) {
  throw '请退出目标 OpenCode 客户端后再试。'
}
$backup = "$Archive.before-warm-skin"
$installedHash = "$Archive.warm-skin.sha256"
$expected='56C6C36AC002D1EC0876B9B345E9F4B74236E9D0F4CDCBA6895C778F068146DC'
if ($Restore) {
  if (!(Test-Path -LiteralPath $backup) -or (Get-FileHash -LiteralPath $backup).Hash -ne $expected) {
    throw '找不到可用的原版备份。'
  }
  if (!(Test-Path -LiteralPath $installedHash) -or (Get-FileHash -LiteralPath $Archive).Hash -ne (Get-Content -LiteralPath $installedHash -Raw).Trim()) {
    throw '客户端已更新或被其他工具修改，已停止恢复。'
  }
  [IO.File]::Replace($backup, $Archive, "$Archive.removed-warm-skin")
  Remove-Item -LiteralPath $installedHash
  Write-Host '原版已恢复。'
  exit 0
}
if (!$Test -and (Test-Path -LiteralPath $backup)) { throw '安装备份已存在。请先恢复原版。' }
Add-Type -AssemblyName System.Web.Extensions
$serializer = New-Object System.Web.Script.Serialization.JavaScriptSerializer
$serializer.MaxJsonLength = 33554432
$serializer.RecursionLimit = 100
if ((Get-FileHash -LiteralPath $Archive -Algorithm SHA256).Hash -ne $expected) { throw '仅支持未修改的 OpenCode Desktop 1.19.6，文件校验未通过。' }
$source=[IO.File]::OpenRead($Archive)
$reader=[IO.BinaryReader]::new($source)
try {
  $tag=$reader.ReadUInt32(); $headerSize=$reader.ReadUInt32(); $payloadSize=$reader.ReadUInt32(); $jsonSize=$reader.ReadUInt32()
  if($tag -ne 4 -or $headerSize -ne ($payloadSize+4)){throw 'ASAR 格式不受支持。'}
  $header=$serializer.DeserializeObject([Text.Encoding]::UTF8.GetString($reader.ReadBytes($jsonSize)))
  $base=8+$headerSize
  $offset=$source.Length-$base
  $patches = $serializer.DeserializeObject([IO.File]::ReadAllText((Join-Path $PSScriptRoot 'patch.json')))
  $updates = @()
  foreach ($patch in $patches) {
    $relative = $patch.path
    $parts = $relative.Split('/')
    $entries = $header.files
    for ($i=0; $i -lt $parts.Length-1; $i++) {
      if (!$entries.ContainsKey($parts[$i])) { throw "目录不匹配 $relative" }
      $entries = $entries[$parts[$i]].files
    }
    $original = [byte[]]@()
    if ($entries.ContainsKey($parts[-1])) {
      $entry = $entries[$parts[-1]]
      $source.Position = $base + [long]$entry.offset
      $original = $reader.ReadBytes([int]$entry.size)
    }
    $buffer = [IO.MemoryStream]::new()
    try {
      $cursor = 0
      foreach ($operation in $patch.operations) {
        $start = [int]$operation[0]
        $end = [int]$operation[1]
        if ($start -lt $cursor -or $end -lt $start -or $end -gt $original.Length) { throw "补丁范围无效 $relative" }
        $buffer.Write($original, $cursor, $start - $cursor)
        $insert = [Text.Encoding]::UTF8.GetBytes($operation[2])
        $buffer.Write($insert, 0, $insert.Length)
        $cursor = $end
      }
      $buffer.Write($original, $cursor, $original.Length - $cursor)
      $bytes = $buffer.ToArray()
    } finally { $buffer.Dispose() }
    $sha=[Security.Cryptography.SHA256]::Create()
    try {
      $hash=[BitConverter]::ToString($sha.ComputeHash($bytes)).Replace("-", "").ToLowerInvariant()
      $blocks=@()
      for($i=0;$i -lt $bytes.Length;$i+=4194304){$count=[Math]::Min(4194304,$bytes.Length-$i);$blocks+=([BitConverter]::ToString($sha.ComputeHash($bytes,$i,$count)).Replace("-", "").ToLowerInvariant())}
    } finally {$sha.Dispose()}
    $entries[$parts[-1]]=@{size=$bytes.Length;offset="$offset";integrity=@{algorithm='SHA256';hash=$hash;blockSize=4194304;blocks=$blocks}}
    $offset += $bytes.Length
    $updates+=,$bytes
  }
  $json=[Text.Encoding]::UTF8.GetBytes($serializer.Serialize($header))
  $pad=(4-($json.Length%4))%4
  $payloadLength=4+$json.Length+$pad
  $pending="$Archive.warm-$([Guid]::NewGuid().ToString('N')).pending"
  $output=[IO.File]::Open($pending,[IO.FileMode]::CreateNew)
  $writer=[IO.BinaryWriter]::new($output)
  try {
    $writer.Write([uint32]4);$writer.Write([uint32]($payloadLength+4));$writer.Write([uint32]$payloadLength);$writer.Write([uint32]$json.Length);$writer.Write($json);if($pad){$writer.Write([byte[]]::new($pad))}
    $source.Position=$base;$source.CopyTo($output)
    foreach($bytes in $updates){$writer.Write([byte[]]$bytes)}
  } finally {$writer.Dispose()}
} finally {$reader.Dispose()}
if ($Test) { Write-Host "测试包已生成: $pending"; exit 0 }
try {
  $hash = (Get-FileHash -LiteralPath $pending).Hash
  if ((Get-FileHash -LiteralPath $Archive).Hash -ne $expected) { throw '原版文件在安装期间已变更。' }
  [IO.File]::WriteAllText($installedHash, $hash)
  [IO.File]::Replace($pending, $Archive, $backup)
} finally {
  if (Test-Path -LiteralPath $pending) { Remove-Item -LiteralPath $pending }
}
Write-Host '安装完成。请重新启动 OpenCode。'
