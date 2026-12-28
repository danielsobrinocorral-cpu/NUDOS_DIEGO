param(
    [Parameter(Mandatory=$true)][string]$Rh8Json,
    [Parameter(Mandatory=$true)][string]$Rh9Json,
    [double]$Tol = 0.005,
    [int]$MaxShow = 40
)

$j8 = Get-Content -LiteralPath $Rh8Json -Raw | ConvertFrom-Json
$j9 = Get-Content -LiteralPath $Rh9Json -Raw | ConvertFrom-Json

Write-Output "================================================================="
Write-Output ("RH8 v{0}: solve={1}s, objs={2}, errors={3}, warnings={4}" -f $j8.rhino_version, $j8.solve_seconds, $j8.object_count, $j8.errors.Count, $j8.warnings.Count)
Write-Output ("RH9 v{0}: solve={1}s, objs={2}, errors={3}, warnings={4}" -f $j9.rhino_version, $j9.solve_seconds, $j9.object_count, $j9.errors.Count, $j9.warnings.Count)
Write-Output "================================================================="

$e8ids = @{}; foreach ($e in $j8.errors) { $e8ids[$e.guid] = $true }
$newErrs = @($j9.errors | Where-Object { -not $e8ids.ContainsKey($_.guid) })
Write-Output "`nNEW RED ERRORS IN RH9 ($($newErrs.Count)):"
foreach ($e in $newErrs | Select-Object -First 25) {
    Write-Output "  [$($e.id)] $($e.name) ($($e.nick)): $($e.msgs -join '; ')"
}

$w8ids = @{}; foreach ($w in $j8.warnings) { $w8ids[$w.guid] = $true }
$newWarns = @($j9.warnings | Where-Object { -not $w8ids.ContainsKey($_.guid) })
Write-Output "`nNEW ORANGE WARNINGS IN RH9 ($($newWarns.Count)):"
foreach ($w in $newWarns | Select-Object -First 25) {
    Write-Output "  [$($w.id)] $($w.name) ($($w.nick)): $($w.msgs -join '; ')"
}

$o8 = $j8.objects; $o9 = $j9.objects
$mismatches = @()
$matched = 0
$totalShared = 0

foreach ($prop in $o8.PSObject.Properties) {
    $gid = $prop.Name
    if (-not $o9.PSObject.Properties[$gid]) { continue }
    $totalShared++
    $a = $prop.Value; $b = $o9.$gid
    $diffs = @()
    $nOut = [Math]::Min($a.outs.Count, $b.outs.Count)
    for ($i = 0; $i -lt $nOut; $i++) {
        $oa = $a.outs[$i]; $ob = $b.outs[$i]
        if ($oa.branches -ne $ob.branches -or $oa.count -ne $ob.count) {
            $diffs += "out$i($($oa.nick)): cnt RH8=$($oa.branches)br/$($oa.count) vs RH9=$($ob.branches)br/$($ob.count)"
            continue
        }
        if ($oa.bbox -ne $null -and $ob.bbox -ne $null) {
            $maxD = 0.0
            for ($k = 0; $k -lt 6; $k++) {
                $d = [Math]::Abs([double]$oa.bbox[$k] - [double]$ob.bbox[$k])
                if ($d -gt $maxD) { $maxD = $d }
            }
            if ($maxD -gt $Tol) {
                $diffs += ("out{0}({1}): bbox diff={2:F4} RH8=[{3}] vs RH9=[{4}]" -f $i, $oa.nick, $maxD, ($oa.bbox -join ','), ($ob.bbox -join ','))
            }
        } elseif (($oa.bbox -eq $null) -ne ($ob.bbox -eq $null)) {
            $diffs += "out$i($($oa.nick)): bbox null mismatch (RH8=$($oa.bbox -ne $null) RH9=$($ob.bbox -ne $null))"
        }
    }
    if ($diffs.Count -eq 0) { $matched++ }
    else { $mismatches += [pscustomobject]@{ id=$a.id; guid=$gid; name=$a.name; nick=$a.nick; detail=($diffs -join ' | ') } }
}

Write-Output "`n================================================================="
Write-Output ("SHARED COMPONENT COMPARISON: {0} / {1} EXACT MATCH, {2} MISMATCHES (tol={3})" -f $matched, $totalShared, $mismatches.Count, $Tol)
Write-Output "================================================================="
Write-Output "`nFIRST $MaxShow MISMATCHES:"
foreach ($m in $mismatches | Select-Object -First $MaxShow) {
    Write-Output "  [$($m.id)] $($m.name) ($($m.nick)): $($m.detail)"
}
