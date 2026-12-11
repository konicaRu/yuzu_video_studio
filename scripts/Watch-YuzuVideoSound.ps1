param(
    [string]$StudioUrl = 'http://127.0.0.1:8700',
    [string]$SoundPath
)

$ErrorActionPreference = 'Stop'
$speaker = $null
$mutex = [Threading.Mutex]::new($false, 'Local\YuzuVideoCompletionSound')
$ownsMutex = $false
try {
    try {
        $ownsMutex = $mutex.WaitOne(0)
    } catch [Threading.AbandonedMutexException] {
        $ownsMutex = $true
    }
    if (-not $ownsMutex) { return }

    if ($SoundPath) {
        $player = (Get-Command ffplay.exe).Source
        if (-not (Test-Path -LiteralPath $SoundPath -PathType Leaf)) {
            throw 'YUZU notification audio file not found'
        }
    } else {
        Add-Type -AssemblyName System.Speech
        $speaker = [System.Speech.Synthesis.SpeechSynthesizer]::new()
        $voice = $speaker.GetInstalledVoices() |
            Where-Object { $_.Enabled -and $_.VoiceInfo.Culture.Name -eq 'ru-RU' } |
            Select-Object -First 1
        if (-not $voice) { throw 'Russian Windows speech voice is not installed' }
        $speaker.SelectVoice($voice.VoiceInfo.Name)
        $speaker.SetOutputToDefaultAudioDevice()
    }

    $started = [DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds() / 1000.0
    $played = [Collections.Generic.HashSet[string]]::new()
    $videoKinds = @('h3.t2va', 'h3.fl2va', 'h3.ref2va', 'ltx25.t2va')
    while ($true) {
        try {
            $jobs = Invoke-RestMethod -Uri "$StudioUrl/api/jobs?tab=video&limit=50" -TimeoutSec 5
            foreach ($job in $jobs) {
                if ($job.status -eq 'completed' -and $job.kind -in $videoKinds -and
                    $job.finished -ge $started -and $played.Add($job.id)) {
                    try {
                        if ($SoundPath) {
                            & $player -nodisp -autoexit -loglevel error $SoundPath
                            if ($LASTEXITCODE -ne 0) { throw "ffplay exited with code $LASTEXITCODE" }
                        } else {
                            $speaker.Speak('Видео сгенерировано.')
                        }
                    } catch {
                        Write-Warning "YUZU sound failed: $($_.Exception.Message)"
                    }
                }
            }
        } catch {
            # The supervisor can be restarted while this watcher is running.
        }
        Start-Sleep -Seconds 2
    }
} finally {
    if ($ownsMutex) { $mutex.ReleaseMutex() }
    $mutex.Dispose()
    if ($speaker) { $speaker.Dispose() }
}
