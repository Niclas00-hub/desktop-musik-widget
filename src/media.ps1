# Reads what Spotify is playing on this PC from the Windows media controls (the same source as the
# volume flyout) and passes on play, pause, next and so on. No network access, nothing is stored.
$ErrorActionPreference = 'Stop'
$out = [Console]::OpenStandardOutput()
function Send($o) {
  $b = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes((ConvertTo-Json $o -Compress)))
  $l = [Text.Encoding]::ASCII.GetBytes($b + "`n"); $out.Write($l, 0, $l.Length); $out.Flush()
}
#INIT
try {
  Add-Type -AssemblyName System.Runtime.WindowsRuntime
  $asTask = ([System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object { $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 -and $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1' })[0]
  $tMgr = [Windows.Media.Control.GlobalSystemMediaTransportControlsSessionManager, Windows.Media.Control, ContentType = WindowsRuntime]
  $tProps = [Windows.Media.Control.GlobalSystemMediaTransportControlsSessionMediaProperties, Windows.Media.Control, ContentType = WindowsRuntime]
  $tStream = [Windows.Storage.Streams.IRandomAccessStreamWithContentType, Windows.Storage.Streams, ContentType = WindowsRuntime]
  $tRepeat = [Windows.Media.MediaPlaybackAutoRepeatMode, Windows.Media, ContentType = WindowsRuntime]
  function Await($op, $type) { $t = $asTask.MakeGenericMethod($type).Invoke($null, @($op)); if (-not $t.Wait(4000)) { throw 'timeout' }; $t.Result }
  $asStream = ([System.IO.WindowsRuntimeStreamExtensions].GetMethods() | Where-Object { $_.Name -eq 'AsStreamForRead' -and $_.GetParameters().Count -eq 1 })[0]
  function ReadAll($s) { try { return $asStream.Invoke($null, @($s)) } catch { return [System.IO.WindowsRuntimeStreamExtensions]::AsStreamForRead($s) } }
  $mgr = Await ($tMgr::RequestAsync()) $tMgr
} catch { Send @{ fail = [string]$_ }; exit 1 }
#END
Send @{ ready = $true }

$in = New-Object System.IO.StreamReader([Console]::OpenStandardInput())
$line = $in.ReadLineAsync(); $last = ''; $sentAt = [DateTime]::MinValue; $tick = 0
function Find { foreach ($s in $mgr.GetSessions()) { if ($s.SourceAppUserModelId -match 'spotify' -and $s.SourceAppUserModelId -notmatch 'widget') { return $s } }; return $null }
function State {
  $s = Find; if ($null -eq $s) { return @{ session = $false } }
  $p = Await ($s.TryGetMediaPropertiesAsync()) $tProps; $i = $s.GetPlaybackInfo(); $t = $s.GetTimelineProperties()
  $playing = ([string]$i.PlaybackStatus) -eq 'Playing'; $ms = $t.Position.TotalMilliseconds; $len = $t.EndTime.TotalMilliseconds
  if ($playing -and $t.LastUpdatedTime.Year -gt 2000) { $ms += ([DateTimeOffset]::UtcNow - $t.LastUpdatedTime).TotalMilliseconds }
  if ($len -gt 0 -and $ms -gt $len) { $ms = $len }
  return @{ session = $true; title = [string]$p.Title; artist = [string]$p.Artist; playing = $playing; ms = [long]$ms; len = [long]$len; shuffle = $(if ($i.Controls.IsShuffleEnabled) { $i.IsShuffleActive } else { $null }); repeat = $(if ($i.Controls.IsRepeatEnabled) { [string]$i.AutoRepeatMode } else { '' }) }
}
function Run($cmd, $arg) {
  $s = Find; if ($null -eq $s) { return $false }
  switch ($cmd) {
    'play' { return Await ($s.TryPlayAsync()) ([bool]) }
    'pause' { return Await ($s.TryPauseAsync()) ([bool]) }
    'next' { return Await ($s.TrySkipNextAsync()) ([bool]) }
    'prev' { return Await ($s.TrySkipPreviousAsync()) ([bool]) }
    'seek' { return Await ($s.TryChangePlaybackPositionAsync([long]$arg * 10000)) ([bool]) }
    'shuffle' { if (-not $s.GetPlaybackInfo().Controls.IsShuffleEnabled) { return $false }; return Await ($s.TryChangeShuffleActiveAsync($arg -eq 'true')) ([bool]) }
    'repeat' { if (-not $s.GetPlaybackInfo().Controls.IsRepeatEnabled) { return $false }; return Await ($s.TryChangeAutoRepeatModeAsync([Enum]::Parse($tRepeat, $arg))) ([bool]) }
    'thumb' {
      $p = Await ($s.TryGetMediaPropertiesAsync()) $tProps; if ($null -eq $p.Thumbnail) { return $false }
      $st = ReadAll (Await ($p.Thumbnail.OpenReadAsync()) $tStream); $m = New-Object System.IO.MemoryStream; $st.CopyTo($m); $st.Dispose()
      return [Convert]::ToBase64String($m.ToArray())
    }
  }
  return $false
}
while ($true) {
  if ($line.IsCompleted) {
    $c = $line.Result; if ($null -eq $c) { exit 0 }   # the widget was closed
    $line = $in.ReadLineAsync(); $a = $c.Split(' '); $r = $false
    try { $r = Run $a[1] $a[2] } catch { $r = $false }
    Send @{ id = $a[0]; r = $r }; $tick = 0
  }
  if ($tick -le 0) {
    $tick = 8
    try {
      $o = State; $key = '{0}|{1}|{2}|{3}|{4}|{5}|{6}' -f $o.session, $o.title, $o.artist, $o.playing, $o.len, $o.shuffle, $o.repeat
      if ($key -ne $last -or ([DateTime]::UtcNow - $sentAt).TotalSeconds -ge 5) { Send $o; $last = $key; $sentAt = [DateTime]::UtcNow }
    } catch { }
  }
  $tick--; Start-Sleep -Milliseconds 100
}
