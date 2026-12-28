param(
    [Parameter(Mandatory=$true)][string]$TargetFile
)

Add-Type -Path @(
    (Join-Path $PSScriptRoot "gh_lib.cs"),
    (Join-Path $PSScriptRoot "gh_editor.cs")
)

function Audit-Doc([GhChunk]$doc, [string]$label) {
    $def = $doc.GetChunk("Definition")
    $objs = if ($def) { $def.GetChunk("DefinitionObjects") } else { $doc.GetChunk("DefinitionObjects") }
    $objIds = New-Object 'System.Collections.Generic.HashSet[Guid]'
    $paramIds = New-Object 'System.Collections.Generic.HashSet[Guid]'
    $posMap = @{}
    $dupIds = 0; $danglingWires = 0; $staleGroupRefs = 0; $nestedClusters = 0; $clusterErrors = 0
    $badAccessZero = 0; $lockedParamsOnUnlocked = 0; $missingReqInputs = @(); $unalignedPlanar = @(); $newGrpSpans = @()

    foreach ($o in $objs.Chunks) {
        $c = $o.GetChunk("Container"); if ($null -eq $c) { continue }
        $iid = [GhIO]::GetGuid($c.GetItem("InstanceGuid"))
        $objLocked = ($c.GetItem("Locked") -ne $null -and [bool]$c.GetItem("Locked").Value)
        if (-not $objIds.Add($iid)) { $dupIds++ }
        $paramIds.Add($iid) | Out-Null
        $posMap[$iid] = [GhDocEditor]::GetPosition($o)
        foreach ($p in [GhDocEditor]::GetAllParams($c)) {
            $pg = [GhIO]::GetGuid($p.GetItem("InstanceGuid"))
            if (-not $paramIds.Add($pg)) { $dupIds++ }
            $acc = $p.GetItem("Access")
            if ($acc -ne $null -and [int]$acc.Value -eq 0) { $badAccessZero++ }
            if (-not $objLocked -and $p.GetItem("Locked") -ne $null -and [bool]$p.GetItem("Locked").Value) { $lockedParamsOnUnlocked++ }
        }
    }

    $outTargets = @{}
    foreach ($o in $objs.Chunks) {
        $cn = $o.GetItem("Name").Value.ToString()
        $c = $o.GetChunk("Container"); if ($null -eq $c) { continue }
        $nk = if ($c.GetItem("NickName")) { $c.GetItem("NickName").Value.ToString() } else { "" }
        $lk = $c.GetItem("Locked")
        $isLocked = ($lk -ne $null -and [bool]$lk.Value)

        if ($cn -eq "Group") {
            $minX = 1e9; $maxX = -1e9; $minY = 1e9; $maxY = -1e9; $cnt = 0
            foreach ($idIt in $c.GetItems("ID")) {
                $gid = [GhIO]::GetGuid($idIt)
                if (-not $objIds.Contains($gid)) { $staleGroupRefs++ }
                else {
                    $pp = $posMap[$gid]
                    if ($pp[0] -lt $minX) { $minX = $pp[0] }; if ($pp[0] -gt $maxX) { $maxX = $pp[0] }
                    if ($pp[1] -lt $minY) { $minY = $pp[1] }; if ($pp[1] -gt $maxY) { $maxY = $pp[1] }
                    $cnt++
                }
            }
            if ($nk -like "0*" -or $nk -like "RH9*") {
                $newGrpSpans += ("  Group '{0}': members={1}, span=({2:F0}x{3:F0} px)" -f $nk, $cnt, ($maxX - $minX), ($maxY - $minY))
            }
            continue
        }

        foreach ($s in $c.GetItems("Source")) {
            $sg = [GhIO]::GetGuid($s)
            if (-not $paramIds.Contains($sg)) { $danglingWires++ }
            if (-not $outTargets.ContainsKey($sg)) { $outTargets[$sg] = @() }
            $outTargets[$sg] += "$cn($nk)"
        }
        foreach ($inp in [GhDocEditor]::GetInputs($c)) {
            $srcs = $inp.GetItems("Source")
            foreach ($s in $srcs) {
                $sg = [GhIO]::GetGuid($s)
                if (-not $paramIds.Contains($sg)) { $danglingWires++ }
                if (-not $outTargets.ContainsKey($sg)) { $outTargets[$sg] = @() }
                $outTargets[$sg] += "$cn($nk)"
            }
            # Check unconnected REQUIRED inputs (Optional=False) missing PersistentData on our new/cluster nodes!
            if (-not $isLocked -and $srcs.Count -eq 0) {
                $opt = $inp.GetItem("Optional")
                $hasPD = ($inp.GetChunk("PersistentData") -ne $null)
                if ($opt -ne $null -and (-not [bool]$opt.Value) -and (-not $hasPD)) {
                    if ($cn -in @("Unit X","Unit Z","Vector 2Pt","List Item","Weld Mesh","Angle","Plane Normal","Rotate Plane","Deconstruct Plane","Amplitude")) {
                        $missingReqInputs += "$label :: $cn($nk).$($inp.GetItem('Name').Value)"
                    }
                }
            }
        }

        $clDocItem = $c.GetItem("ClusterDocument")
        if ($clDocItem -ne $null -and ($clDocItem.Value -is [byte[]])) {
            $nestedClusters++
            try {
                $subDoc = [GhIO]::ReadDeflatedBytes($clDocItem.Value)
                if ($nk -like "Perfil Nudo*" -or $nk -like "Alinear Plano*") {
                    $subRes = Audit-Doc $subDoc "$label > $nk"
                    $badAccessZero += $subRes.badAccessZero
                    $lockedParamsOnUnlocked += $subRes.lockedParamsOnUnlocked
                    $missingReqInputs += $subRes.missingReqInputs
                    if ($subRes.dupIds -gt 0 -or $subRes.dangling -gt 0 -or $subRes.clusterErrors -gt 0) { $clusterErrors++ }
                }
            } catch { $clusterErrors++ }
        }
    }

    foreach ($o in $objs.Chunks) {
        $cn = $o.GetItem("Name").Value.ToString()
        if ($cn -notin @("Is Planar","Planar")) { continue }
        $c = $o.GetChunk("Container")
        $lk = $c.GetItem("Locked"); if ($lk -ne $null -and [bool]$lk.Value) { continue }
        $outs = [GhDocEditor]::GetOutputs($c)
        if ($outs.Count -ge 2) {
            $pOutId = [GhIO]::GetGuid($outs[1].GetItem("InstanceGuid"))
            if ($outTargets.ContainsKey($pOutId)) {
                foreach ($t in $outTargets[$pOutId]) {
                    if ($t -notlike "*Alinear Plano*" -and $t -notlike "*CentrarPlano*") { $unalignedPlanar += "$([GhIO]::GetGuid($c.GetItem('InstanceGuid')).ToString().Substring(0,6)) -> $t" }
                }
            }
        }
    }

    return @{
        objects=$objs.Chunks.Count; dupIds=$dupIds; dangling=$danglingWires; staleGroupRefs=$staleGroupRefs
        nestedClusters=$nestedClusters; clusterErrors=$clusterErrors; badAccessZero=$badAccessZero
        lockedParamsOnUnlocked=$lockedParamsOnUnlocked; missingReqInputs=$missingReqInputs; unalignedPlanar=$unalignedPlanar; newGrpSpans=$newGrpSpans
    }
}

$newRoot = [GhIO]::ReadFile($TargetFile)
$r = Audit-Doc $newRoot (Split-Path $TargetFile -Leaf)

Write-Output "=== STRICT INTEGRITY AUDIT: $(Split-Path $TargetFile -Leaf) ==="
Write-Output ("objs={0}, dupIds={1}, danglingWires={2}, staleGrpRefs={3}, clusters={4}, clusterErrs={5}" -f $r.objects,$r.dupIds,$r.dangling,$r.staleGroupRefs,$r.nestedClusters,$r.clusterErrors)
Write-Output ("badAccessZero(IO_msgs)={0}, lockedParamsOnUnlocked={1}, missingReqInputs={2}, unalignedActivePlanar={3}" -f $r.badAccessZero,$r.lockedParamsOnUnlocked,$r.missingReqInputs.Count,$r.unalignedPlanar.Count)
if ($r.missingReqInputs.Count -gt 0) {
    Write-Output "MISSING REQ INPUTS:"
    $r.missingReqInputs | Select-Object -First 20 | ForEach-Object { Write-Output "  - $_" }
}
Write-Output "`nNEW SPANISH GROUP BOUNDING BOX SPANS:"
foreach ($s in $r.newGrpSpans) { Write-Output $s }
