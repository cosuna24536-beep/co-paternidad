try {
    $r = Invoke-WebRequest -Uri 'http://localhost:3000/health' -UseBasicParsing -TimeoutSec 2
    Write-Host "PORT 3000: $($r.StatusCode)"
} catch {
    Write-Host "PORT 3000 ERR: $($_.Exception.Message)"
}
try {
    $r2 = Invoke-WebRequest -Uri 'http://localhost:3001/health' -UseBasicParsing -TimeoutSec 2
    Write-Host "PORT 3001: $($r2.StatusCode)"
} catch {
    Write-Host "PORT 3001 ERR: $($_.Exception.Message)"
}
