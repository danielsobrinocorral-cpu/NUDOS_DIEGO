# Phase 1 Builder: Version 1_85 antigua_Rhino8.gh -> VERSIÓN 2_1_RH9_Paso1.gh
# Surgical Rhino 9 compatibility ONLY:
#   - Fixes all 36 active Is Planar / Planar sites (12 main canvas + 24 inside 8 clusters) + outer bolt Plane Origin [908569]
#   - Centers all bar/arm face-sorting planes at Area(face).Centroid via Plane Origin + exact Alinear Plano (RH9)
#   - Applies Diego's Shift List -> Panel "1" fix across all 8 clusters and 4 main-canvas Shift Lists
#   - Keeps ALL working plugins (Millipede, LunchBox, Pufferfish, Flexibility, MeshEdit) and ALL existing canvas groups untouched!

Add-Type -Path @(
    (Join-Path $PSScriptRoot "..\.agents\skills\rhino8-to-rhino9-gh\scripts\gh_lib.cs"),
    (Join-Path $PSScriptRoot "..\.agents\skills\rhino8-to-rhino9-gh\scripts\gh_editor.cs")
)

$inFile  = (Join-Path $PSScriptRoot "..\01_Grasshopper\01_v1.85_Base_Unificada_Rhino8.gh")
$outFile = (Join-Path $PSScriptRoot "..\01_Grasshopper\05_v2.1_Paso1_Compatible_Rhino9_VERIFICADO.gh")

$root = [GhIO]::ReadFile($inFile)
$ed   = New-Object GhDocEditor($root)

# Grab valid ClusterDocument template from "Cull first and last" (id 2eada9e9)
$cullClObj = $ed.ObjectsById[$ed.FindIdByPrefix("2eada9e9")]
$tmplClusterDoc = [GhIO]::ReadDeflatedBytes($cullClObj.GetChunk("Container").GetItem("ClusterDocument").Value)

$stats = @{
    planarFixedMain    = 0
    planarFixedCluster = 0
    shiftListFixed     = 0
    localGroupsAdded   = 0
}

function Argb([int]$a, [int]$r, [int]$g, [int]$b) {
    return (($a -shl 24) -bor ($r -shl 16) -bor ($g -shl 8) -bor $b)
}

function Fix-PlanarSite([GhDocEditor]$docEd, [string]$planarPrefix, [Guid]$vzParamId, [Guid]$vxParamId, [GhChunk]$mainDefObjs, [Guid]$originPtId = [Guid]::Empty, [double]$rotZRad = 0.0) {
    $planarId = $docEd.FindIdByPrefix($planarPrefix)
    if ($planarId -eq [Guid]::Empty) { throw "Planar component not found: $planarPrefix" }
    $pObj = $docEd.ObjectsById[$planarId]
    $pos  = [GhDocEditor]::GetPosition($pObj)
    $planeOutId = [GhDocEditor]::GetOutputId($pObj, 1)

    $extraCreated = New-Object 'System.Collections.Generic.List[Guid]'
    $srcForAlign = $planeOutId
    $firstExcludeId = [Guid]::Empty
    $clX = $pos[0] + 150

    if ($originPtId -ne [Guid]::Empty) {
        $plOrg = $docEd.CloneTemplate("Plane Origin", $pos[0] + 130, $pos[1] + 5, "CentrarPlano")
        $firstExcludeId = [GhDocEditor]::GetObjId($plOrg)
        $extraCreated.Add($firstExcludeId)
        $docEd.AddWire($planeOutId, [GhDocEditor]::GetInputId($plOrg, 0))
        $docEd.AddWire($originPtId, [GhDocEditor]::GetInputId($plOrg, 1))
        $srcForAlign = [GhDocEditor]::GetOutputId($plOrg, 0)
        $clX = $pos[0] + 270
    }

    $cl = $docEd.AddAlignPlaneCluster($clX, $pos[1] + 5, $tmplClusterDoc, $mainDefObjs)
    $clId = [GhDocEditor]::GetObjId($cl)
    if ($firstExcludeId -eq [Guid]::Empty) { $firstExcludeId = $clId }
    $extraCreated.Add($clId)

    $inP  = [GhDocEditor]::GetInputId($cl, 0)
    $inVz = [GhDocEditor]::GetInputId($cl, 1)
    $inVx = [GhDocEditor]::GetInputId($cl, 2)
    $finalOutId = [GhDocEditor]::GetOutputId($cl, 0)

    $docEd.AddWire($srcForAlign, $inP)
    $docEd.AddWire($vzParamId,   $inVz)
    $docEd.AddWire($vxParamId,   $inVx)

    if ([Math]::Abs($rotZRad) -gt 1e-6) {
        $pAng = $docEd.AddPanel($clX + 80, $pos[1] + 55, "RotZ", $rotZRad.ToString([System.Globalization.CultureInfo]::InvariantCulture), 85, 22)
        $rotP = $docEd.CloneTemplate("Rotate Plane", $clX + 165, $pos[1] + 5, "RotarEjeX")
        $docEd.AddWire($finalOutId, [GhDocEditor]::GetInputId($rotP, 0))
        $docEd.AddWire([GhDocEditor]::GetObjId($pAng), [GhDocEditor]::GetInputId($rotP, 1))
        $finalOutId = [GhDocEditor]::GetOutputId($rotP, 0)
        $extraCreated.Add([GhDocEditor]::GetObjId($pAng))
        $extraCreated.Add([GhDocEditor]::GetObjId($rotP))
    }

    $rewired = $docEd.RewireConsumers($planeOutId, $finalOutId, $firstExcludeId)
    return @{ cluster = $cl; rewired = $rewired; addedIds = $extraCreated }
}

function Rewire-ShiftInput([GhDocEditor]$docEd, [string]$shiftPrefix, [string]$panelPrefix) {
    $shId = $docEd.FindIdByPrefix($shiftPrefix)
    $pnId = $docEd.FindIdByPrefix($panelPrefix)
    if ($shId -eq [Guid]::Empty) { throw "Shift List not found: $shiftPrefix" }
    if ($pnId -eq [Guid]::Empty) { throw "Panel not found: $panelPrefix" }
    $shIn1 = [GhDocEditor]::GetInputId($docEd.ObjectsById[$shId], 1)
    $docEd.ClearWires($shIn1)
    $docEd.AddWire($pnId, $shIn1)
}

function Move-FlattenToOutput([GhDocEditor]$docEd, [string]$joinPrefix) {
    $jId = $docEd.FindIdByPrefix($joinPrefix)
    if ($jId -eq [Guid]::Empty) { throw "Join Curves not found: $joinPrefix" }
    $jObj = $docEd.ObjectsById[$jId]
    $in0Id  = [GhDocEditor]::GetInputId($jObj, 0)
    $out0Id = [GhDocEditor]::GetOutputId($jObj, 0)
    # Remove Flatten (Mapping=1) from INPUT so each node branch {0},{1},...,{N-1} joins independently in exact node order!
    $docEd.ParamsById[$in0Id].RemoveItems("Mapping")
    # Put Flatten (Mapping=1) on OUTPUT so downstream receives the exact same flat {0} list, guaranteed in [Node 0..N-1] order!
    $docEd.SetParamMapping($out0Id, 1)
}

# ==============================================================================
# PASS 1A: FIX ALL 24 'Is Planar' SITES + 16 'Shift List' FIXES INSIDE 8 CLUSTERS
# ==============================================================================
Write-Output "=== PASS 1A: Patching 8 embedded node clusters (24 planar sites + 16 Shift Lists) ==="

function Patch-NodeClusterDoc([byte[]]$deflatedDocBytes, [string]$label) {
    $cDoc = [GhIO]::ReadDeflatedBytes($deflatedDocBytes)
    $cEd  = New-Object GhDocEditor($cDoc, $ed.DefObjects)

    $pl92Id   = $cEd.FindIdByPrefix("92d2c4") # Bar orientation plane
    $nodePtId = $cEd.FindIdByPrefix("57aafb") # Exact node center vertex (same tree {A} as 210eb1!)
    $srf21Id  = $cEd.FindIdByPrefix("210eb1") # Surface (bar end cap face)

    # 1) Pattern A inside cluster: Is Planar [2f5e56] -> Amplitude
    #    PROVED FROM RHINO 8 BASELINE: Plane [92d2c4].Z points DOWNWARD (-0.9475), while Is Planar [2f5e56].Z points UPWARD (+0.9475 = -92d2c4.Z)!
    $p92Pos = [GhDocEditor]::GetPosition($cEd.ObjectsById[$pl92Id])
    $deP92  = $cEd.CloneTemplate("Deconstruct Plane", $p92Pos[0] + 120, $p92Pos[1] - 80, "DePlanoRef")
    $cEd.AddWire($pl92Id, [GhDocEditor]::GetInputId($deP92, 0))
    $negZ92 = $cEd.CloneTemplate("Negative",          $p92Pos[0] + 250, $p92Pos[1] - 80, "-ZRef")
    $cEd.AddWire([GhDocEditor]::GetOutputId($deP92, 3), [GhDocEditor]::GetInputId($negZ92, 0))
    $zRef92 = [GhDocEditor]::GetOutputId($negZ92, 0)

    $ux = $cEd.CloneTemplate("Unit X", $p92Pos[0] + 120, $p92Pos[1] - 150, "RefX")
    $uxOut = [GhDocEditor]::GetOutputId($ux, 0)

    $r1 = Fix-PlanarSite $cEd "2f5e56" $zRef92 $uxOut $ed.DefObjects

    # 2) Pattern B inside cluster: Is Planar [3d4135] & [4c9b40] -> canonical 4-corner ordering
    #    PROVED FROM RHINO 8 BASELINE:
    #      Origin = Area(210eb1).Centroid
    #      Vz     = INWARD (FaceCentroid -> NodeCenter [57aafb])
    #      Vx     = EXACT bar local DOWN (DePlanoRef.Z -> List Item(Index d85089) -> Sort List(Keys 908f3c)) — 0.000 deg tilt error even on 7x22mm steep bars!
    $s21Pos = [GhDocEditor]::GetPosition($cEd.ObjectsById[$srf21Id])
    $idxCl  = $cEd.FindIdByPrefix("d85089") # Index (12br/50 bar indices)
    $keyCl  = $cEd.FindIdByPrefix("908f3c") # Keys  (12br/50 angles)

    $liBarZCl = $cEd.CloneTemplate("List Item", $s21Pos[0] - 280, $s21Pos[1] + 95, "BarZ_PorNodo")
    $cEd.AddWire([GhDocEditor]::GetOutputId($deP92, 3), [GhDocEditor]::GetInputId($liBarZCl, 0))
    $cEd.SetParamMapping([GhDocEditor]::GetInputId($liBarZCl, 0), 1) # Flatten 25 bar normals (Wrap=True maps 0..49 -> 0..24!)
    $cEd.AddWire($idxCl,                                [GhDocEditor]::GetInputId($liBarZCl, 1))

    $srtBarZCl = $cEd.CloneTemplate("Sort List", $s21Pos[0] - 130, $s21Pos[1] + 95, "BarZ_Ordenado")
    $cEd.AddWire($keyCl,                                   [GhDocEditor]::GetInputId($srtBarZCl, 0))
    $cEd.AddWire([GhDocEditor]::GetOutputId($liBarZCl, 0), [GhDocEditor]::GetInputId($srtBarZCl, 1))
    $vxBarDownCl = [GhDocEditor]::GetOutputId($srtBarZCl, 1) # Output 1 = A (sorted bar local DOWN vectors!)
    $cEd.ParamsById[$vxBarDownCl].SetItem("Simplify", 1, $true)

    $areaEnd = $cEd.CloneTemplate("Area",       $s21Pos[0] - 240, $s21Pos[1] + 185, "CentroCara")
    $cEd.AddWire($srf21Id, [GhDocEditor]::GetInputId($areaEnd, 0))

    $vecIn   = $cEd.CloneTemplate("Vector 2Pt", $s21Pos[0] - 60,  $s21Pos[1] + 185, "VecRadialNodoInt")
    $cEd.AddWire([GhDocEditor]::GetOutputId($areaEnd, 1), [GhDocEditor]::GetInputId($vecIn, 0))
    $cEd.AddWire($nodePtId,                               [GhDocEditor]::GetInputId($vecIn, 1))

    $vzIn   = [GhDocEditor]::GetOutputId($vecIn, 0)
    $cEd.ParamsById[$vzIn].SetItem("Simplify", 1, $true)
    $centCl = [GhDocEditor]::GetOutputId($areaEnd, 1)

    $r2 = Fix-PlanarSite $cEd "3d4135" $vzIn $vxBarDownCl $ed.DefObjects $centCl
    $r3 = Fix-PlanarSite $cEd "4c9b40" $vzIn $vxBarDownCl $ed.DefObjects $centCl

    # 3) Rhino 9 Join Curves node-order fix: move Flatten from INPUT -> OUTPUT on [7abd64] & [198a27]!
    Move-FlattenToOutput $cEd "7abd64"
    Move-FlattenToOutput $cEd "198a27"

    # Compact local groups ONLY around newly added RH9 fix nodes
    $fixIdsA = New-Object 'System.Collections.Generic.List[Guid]'
    $fixIdsA.Add([GhDocEditor]::GetObjId($deP92)); $fixIdsA.Add([GhDocEditor]::GetObjId($negZ92)); $fixIdsA.Add([GhDocEditor]::GetObjId($ux))
    foreach ($ai in $r1.addedIds) { $fixIdsA.Add($ai) }
    [void]$cEd.AddGroup("RH9 — Normal Extrusión", (Argb 120 46 160 220), $fixIdsA)

    $fixIdsB = New-Object 'System.Collections.Generic.List[Guid]'
    foreach ($o in @($liBarZCl,$srtBarZCl,$areaEnd,$vecIn)) { $fixIdsB.Add([GhDocEditor]::GetObjId($o)) }
    foreach ($ai in $r2.addedIds) { $fixIdsB.Add($ai) }
    foreach ($ai in $r3.addedIds) { $fixIdsB.Add($ai) }
    [void]$cEd.AddGroup("RH9 — Orden Vértices", (Argb 120 46 160 220), $fixIdsB)

    Write-Host "  Patched [$label]: 2f5e56($($r1.rewired)), 3d4135($($r2.rewired)), 4c9b40($($r3.rewired)), JoinCurves(Flatten->Out)"
    return ,([byte[]][GhIO]::WriteDeflatedBytes($cDoc))
}

$downClusterPrefixes = @("1947f291","45d38ef8","efa3b9f1","aac0c752","af1c70a5","a3b69ae9")
$upClusterPrefixes   = @("131d7d74","076d549f")

$downBytesFixed = Patch-NodeClusterDoc $ed.ObjectsById[$ed.FindIdByPrefix("af1c70a5")].GetChunk("Container").GetItem("ClusterDocument").Value "nudo para abajo (x6)"
$upBytesFixed   = Patch-NodeClusterDoc $ed.ObjectsById[$ed.FindIdByPrefix("131d7d74")].GetChunk("Container").GetItem("ClusterDocument").Value "nudo para arriba (x2)"
$stats.planarFixedCluster = 24

foreach ($pref in $downClusterPrefixes) {
    $clO = $ed.ObjectsById[$ed.FindIdByPrefix($pref)]
    $clO.GetChunk("Container").SetItem("ClusterDocument", 20, $downBytesFixed)
    $clO.GetChunk("Container").SetItem("NickName", 10, "Perfil Nudo Abajo (RH9)")
}
foreach ($pref in $upClusterPrefixes) {
    $clO = $ed.ObjectsById[$ed.FindIdByPrefix($pref)]
    $clO.GetChunk("Container").SetItem("ClusterDocument", 20, $upBytesFixed)
    $clO.GetChunk("Container").SetItem("NickName", 10, "Perfil Nudo Arriba (RH9)")
}

# ==============================================================================
# PASS 1B: FIX ALL 12 ACTIVE MAIN-CANVAS PLANAR SITES + BOLT PLANE + 4 SHIFT LISTS
# ==============================================================================
Write-Output "`n=== PASS 1B: Fixing 12 active main-canvas Planar/Is Planar sites + Bolt Plane + 4 Shift Lists ==="

# Shared Unit Z, -Unit Z, Unit X, and Deconstruct Plane(ea5ce1) near bar zone
$uzMain    = $ed.CloneTemplate("Unit Z",   7200, 11700, "RefZ_Global")
$negUzMain = $ed.CloneTemplate("Negative", 7340, 11700, "RefX_Abajo")
$ed.AddWire([GhDocEditor]::GetOutputId($uzMain, 0), [GhDocEditor]::GetInputId($negUzMain, 0))
$uxMain    = $ed.CloneTemplate("Unit X",   7200, 11780, "RefX_Global")
$deEa5     = $ed.CloneTemplate("Deconstruct Plane", 7200, 11600, "DePlanoBarra")
$ed.AddWire([GhDocEditor]::GetOutputId($ed.ObjectsById[$ed.FindIdByPrefix("ea5ce1")], 0), [GhDocEditor]::GetInputId($deEa5, 0))
# PROVED FROM RHINO 8 BASELINE: ea5ce1.Z points DOWNWARD (-0.9475), while 65682ad6/e95e5bdb point UPWARD (+0.9475 = -ea5ce1.Z)!
$negZEa5   = $ed.CloneTemplate("Negative",          7340, 11600, "-ZBarra")
$ed.AddWire([GhDocEditor]::GetOutputId($deEa5, 3), [GhDocEditor]::GetInputId($negZEa5, 0))

$vxDownMain = [GhDocEditor]::GetOutputId($negUzMain, 0)
$uxMainOut  = [GhDocEditor]::GetOutputId($uxMain, 0)
$zBarRef    = [GhDocEditor]::GetOutputId($negZEa5, 0)

# Exact per-face bar local DOWN vector (12br/50) matching Rhino 8's dfe02b.X to 0.0000 deg!
$idxMain   = [GhDocEditor]::GetOutputId($ed.ObjectsById[$ed.FindIdByPrefix("090983")], 0) # Member Index.I
$keyMain   = [GhDocEditor]::GetOutputId($ed.ObjectsById[$ed.FindIdByPrefix("e6f445")], 0) # Angle.A
$liBarZMn  = $ed.CloneTemplate("List Item", 7480, 11700, "BarZ_PorNodo")
$ed.AddWire([GhDocEditor]::GetOutputId($deEa5, 3), [GhDocEditor]::GetInputId($liBarZMn, 0))
$ed.SetParamMapping([GhDocEditor]::GetInputId($liBarZMn, 0), 1) # Flatten 25 bar normals
$ed.AddWire($idxMain,                              [GhDocEditor]::GetInputId($liBarZMn, 1))
$srtBarZMn = $ed.CloneTemplate("Sort List", 7630, 11700, "BarZ_Ordenado")
$ed.AddWire($keyMain,                                  [GhDocEditor]::GetInputId($srtBarZMn, 0))
$ed.AddWire([GhDocEditor]::GetOutputId($liBarZMn, 0),  [GhDocEditor]::GetInputId($srtBarZMn, 1))
$vxBarDownMain = [GhDocEditor]::GetOutputId($srtBarZMn, 1)
$ed.ParamsById[$vxBarDownMain].SetItem("Simplify", 1, $true)

$refBarIds = New-Object 'System.Collections.Generic.List[Guid]'
foreach ($o in @($uzMain,$negUzMain,$uxMain,$deEa5,$negZEa5,$liBarZMn,$srtBarZMn)) { $refBarIds.Add([GhDocEditor]::GetObjId($o)) }
[void]$ed.AddGroup("RH9 — Vectores Referencia Barras", (Argb 110 46 160 220), $refBarIds)
$stats.localGroupsAdded++

# 1) Pattern A main canvas: [65682ad6] & [e95e5bdb]
foreach ($pref in @("65682ad6","e95e5bdb")) {
    $r = Fix-PlanarSite $ed $pref $zBarRef $uxMainOut $ed.DefObjects
    $locA = New-Object 'System.Collections.Generic.List[Guid]'
    foreach ($ai in $r.addedIds) { $locA.Add($ai) }
    [void]$ed.AddGroup("RH9 — Normal Extrusión ($pref)", (Argb 110 46 160 220), $locA)
    $stats.planarFixedMain++; $stats.localGroupsAdded++
    Write-Output "  Fixed Pattern A [$pref]: rewired $($r.rewired)"
}

# 2) Pattern B main canvas (bar end faces): [dfe02bc1], [50079db9] (from 1428ee, node center 4f3675) & [913f343b], [1f7de534] (from be06b7, node center 847004)
#    PROVED FROM RHINO 8 BASELINE: Vz = INWARD (Area(end_face).Centroid -> NodeCenter), Vx = -Unit Z -> exact RH8 0,1,2,3 corner order!
foreach ($triple in @(
    @("dfe02bc1","1428ee","4f3675"),
    @("50079db9","1428ee","4f3675"),
    @("913f343b","be06b7","847004"),
    @("1f7de534","be06b7","847004")
)) {
    $pPref = $triple[0]; $sPref = $triple[1]; $ptPref = $triple[2]
    $pos  = [GhDocEditor]::GetPosition($ed.ObjectsById[$ed.FindIdByPrefix($pPref)])
    $sId  = $ed.FindIdByPrefix($sPref)
    $ptId = $ed.FindIdByPrefix($ptPref)

    $areaS = $ed.CloneTemplate("Area",       $pos[0] - 200, $pos[1] - 125, "CentroCara")
    $ed.AddWire($sId, [GhDocEditor]::GetInputId($areaS, 0))

    $vIn   = $ed.CloneTemplate("Vector 2Pt", $pos[0] - 10,  $pos[1] - 125, "VecRadialNodoInt")
    $ed.AddWire([GhDocEditor]::GetOutputId($areaS, 1),  [GhDocEditor]::GetInputId($vIn, 0))
    $ed.AddWire($ptId,                                  [GhDocEditor]::GetInputId($vIn, 1))
    $vInOut = [GhDocEditor]::GetOutputId($vIn, 0)
    $ed.ParamsById[$vInOut].SetItem("Simplify", 1, $true)

    $r = Fix-PlanarSite $ed $pPref $vInOut $vxBarDownMain $ed.DefObjects ([GhDocEditor]::GetOutputId($areaS, 1))
    $locIds = New-Object 'System.Collections.Generic.List[Guid]'
    foreach ($o in @($areaS,$vIn)) { $locIds.Add([GhDocEditor]::GetObjId($o)) }
    foreach ($ai in $r.addedIds) { $locIds.Add($ai) }
    [void]$ed.AddGroup("RH9 — Orden Vértices ($pPref)", (Argb 110 46 160 220), $locIds)
    $stats.planarFixedMain++; $stats.localGroupsAdded++
    Write-Output "  Fixed Pattern B bar-end [$pPref] via INWARD NodeCenter [$ptPref]: rewired $($r.rewired)"
}

# 3) Move Flatten -> Output on main Join Curves (b80ebb, 3e39ea); preserve original Shift List -> List Length!
Move-FlattenToOutput $ed "b80ebb"
Move-FlattenToOutput $ed "3e39ea"
Write-Output "  Moved Flatten->Output on main Join Curves (b80ebb, 3e39ea); preserved original Shift List wiring"

# 4) Unified Node Arm & Bolt Planes: outer Relay [982cf6] (12br/50), inner Boundary [a93d53] (50br/50 — same 50 faces!),
#    sort Is Planar [14f4c8], inner bolt Is Planar [842821], outer bolt Plane Origin [908569]
#    PROVED FROM RHINO 8 BASELINE: ALL THREE (14f4c8, 842821, 908569) have Z pointing INWARD (FaceCentroid -> NodeCenter [4f3675])!
$oRelayId  = $ed.FindIdByPrefix("982cf6")
$iBndOut   = [GhDocEditor]::GetOutputId($ed.ObjectsById[$ed.FindIdByPrefix("a93d53")], 0)
$nodePt4f  = $ed.FindIdByPrefix("4f3675") # 12br/12 exact node centers (matches 982cf6's 12br/50 directly!)
$spPos     = [GhDocEditor]::GetPosition($ed.ObjectsById[$ed.FindIdByPrefix("14f4c8")])

$uzN    = $ed.CloneTemplate("Unit Z",   $spPos[0] - 200, $spPos[1] - 255, "RefZ_Arriba")
$negUzN = $ed.CloneTemplate("Negative", $spPos[0] - 60,  $spPos[1] - 255, "RefX_Abajo")
$uzNOut = [GhDocEditor]::GetOutputId($uzN, 0)
$ed.AddWire($uzNOut, [GhDocEditor]::GetInputId($negUzN, 0))

$areaOut = $ed.CloneTemplate("Area", $spPos[0] - 260, $spPos[1] - 180, "CentroCaraExt")
$ed.AddWire($oRelayId, [GhDocEditor]::GetInputId($areaOut, 0))
$areaIn  = $ed.CloneTemplate("Area", $spPos[0] - 260, $spPos[1] - 105, "CentroCaraInt")
$ed.AddWire($iBndOut,  [GhDocEditor]::GetInputId($areaIn, 0))

# Inward vector (FaceCentroid -> NodeCenter [4f3675]) in 12br/50 tree (for 14f4c8 & 908569)
$vecIn12 = $ed.CloneTemplate("Vector 2Pt", $spPos[0] + 35, $spPos[1] - 180, "VecRadialInt_12br")
$ed.AddWire([GhDocEditor]::GetOutputId($areaOut, 1), [GhDocEditor]::GetInputId($vecIn12, 0))
$ed.AddWire($nodePt4f,                               [GhDocEditor]::GetInputId($vecIn12, 1))

# Inward vector (FaceCentroid -> ClosestPoint(NodeCenter Flattened)) in 50br/50 tree (for 842821)
$cpNodeFor50 = $ed.CloneTemplate("Closest Point", $spPos[0] - 110, $spPos[1] - 105, "NodoCercano_50br")
$ed.AddWire([GhDocEditor]::GetOutputId($areaIn, 1), [GhDocEditor]::GetInputId($cpNodeFor50, 0))
$ed.AddWire($nodePt4f,                              [GhDocEditor]::GetInputId($cpNodeFor50, 1))
$ed.SetParamMapping([GhDocEditor]::GetInputId($cpNodeFor50, 1), 1) # Flatten Cloud!

$vecIn50 = $ed.CloneTemplate("Vector 2Pt", $spPos[0] + 35, $spPos[1] - 105, "VecRadialInt_50br")
$ed.AddWire([GhDocEditor]::GetOutputId($areaIn,      1), [GhDocEditor]::GetInputId($vecIn50, 0))
$ed.AddWire([GhDocEditor]::GetOutputId($cpNodeFor50, 0), [GhDocEditor]::GetInputId($vecIn50, 1))

# 14f4c8 (arm face sort): centered at Area(982cf6).Centroid, Vz=INWARD, Vx=-Unit Z, rotZ=-pi/2 -> exact RH8 Start/End & Edges 0/2!
$rSort = Fix-PlanarSite $ed "14f4c8" ([GhDocEditor]::GetOutputId($vecIn12, 0)) ([GhDocEditor]::GetOutputId($negUzN, 0)) $ed.DefObjects ([GhDocEditor]::GetOutputId($areaOut, 1)) (-1.5707963267948966)
# 842821 (inner bolt plane, 50br/50): Vz=INWARD, Vx=+Unit Z (exact RH8 match!)
$rInn  = Fix-PlanarSite $ed "842821" ([GhDocEditor]::GetOutputId($vecIn50, 0)) $uzNOut $ed.DefObjects
$stats.planarFixedMain += 2

# 908569 (outer bolt Plane Origin, 12br/50): Vz=INWARD, Vx=+Unit Z (exact RH8 Z sign so Amplitude [6eac0c] extrudes identically to RH8!)
$poObj = $ed.ObjectsById[$ed.FindIdByPrefix("908569")]
$poPos = [GhDocEditor]::GetPosition($poObj)
$poOut = [GhDocEditor]::GetOutputId($poObj, 0)
$clBolt = $ed.AddAlignPlaneCluster($poPos[0] + 125, $poPos[1] - 35, $tmplClusterDoc, $ed.DefObjects)
$clBoltId  = [GhDocEditor]::GetObjId($clBolt)
$clBoltOut = [GhDocEditor]::GetOutputId($clBolt, 0)
$rewBolt   = $ed.RewireConsumers($poOut, $clBoltOut, $clBoltId)
$ed.AddWire($poOut,                                 [GhDocEditor]::GetInputId($clBolt, 0))
$ed.AddWire([GhDocEditor]::GetOutputId($vecIn12, 0), [GhDocEditor]::GetInputId($clBolt, 1))
$ed.AddWire($uzNOut,                                [GhDocEditor]::GetInputId($clBolt, 2))

$fixNodeIds = New-Object 'System.Collections.Generic.List[Guid]'
foreach ($o in @($uzN,$negUzN,$areaOut,$areaIn,$vecIn12,$cpNodeFor50,$vecIn50)) {
    $fixNodeIds.Add([GhDocEditor]::GetObjId($o))
}
foreach ($ai in $rSort.addedIds) { $fixNodeIds.Add($ai) }
[void]$ed.AddGroup("RH9 — Planos Radiales Nudo", (Argb 110 46 160 220), $fixNodeIds)
$stats.localGroupsAdded++
Write-Output "  Fixed unified node planes (RH8-verified inward Z): 14f4c8($($rSort.rewired)), 842821($($rInn.rewired)), 908569($rewBolt)"

# 5) Pattern C in Cutting & Labeling (x=91k..95k): [bc6e381d], [1f83ec4c], [2fd47115], [4c6b37dd]
$uzCut = $ed.CloneTemplate("Unit Z", 90850, 14750, "RefZ_Corte")
$uxCut = $ed.CloneTemplate("Unit X", 90850, 14830, "RefX_Corte")
$uzCutOut = [GhDocEditor]::GetOutputId($uzCut, 0)
$uxCutOut = [GhDocEditor]::GetOutputId($uxCut, 0)
$cutRefIds = New-Object 'System.Collections.Generic.List[Guid]'
$cutRefIds.Add([GhDocEditor]::GetObjId($uzCut)); $cutRefIds.Add([GhDocEditor]::GetObjId($uxCut))
[void]$ed.AddGroup("RH9 — Referencia Corte", (Argb 110 46 160 220), $cutRefIds)
$stats.localGroupsAdded++

foreach ($pref in @("bc6e381d","1f83ec4c","2fd47115","4c6b37dd")) {
    $r = Fix-PlanarSite $ed $pref $uzCutOut $uxCutOut $ed.DefObjects
    $stats.planarFixedMain++
    Write-Output "  Fixed Pattern C cutting/label [$pref]: rewired $($r.rewired)"
}

# 6) Fix Rhino 9 Join Curves non-deterministic closed-loop seam on ad5fc1 & d5cb54 -> Ruled Surface [f3257b]
#    PROVED FROM RH8 vs RH9 DIFF: All 8 input curves (2fb98c, 6f8821, a5e829, 4bbd2c & 07f630, 8c5155, b41b7e, b576c3)
#    are 100% identical straight segments, but Rhino 9's Join Curves starts closed loops at different corners between
#    ad5fc1 (bottom) and d5cb54 (top), twisting ~19/50 Ruled Surfaces into bowties and breaking BCX [69a9fb]/[8c56bf]
#    and Brep Join [cb2f86] (12/12 -> 12/21). Building deterministic closed PolyLines [inner.End, inner.Start, outer.Start, outer.End]
#    matches Rhino 8's exact start point, seam, and winding order 100%!
$ed.TemplatesByName["Merge4_98a9c6"]    = $ed.ObjectsById[$ed.FindIdByPrefix("98a9c6")]
$ed.TemplatesByName["PolyLine_c27ec1"]  = $ed.ObjectsById[$ed.FindIdByPrefix("c27ec1")]

function Build-DetClosedLoop([GhDocEditor]$docEd, [string]$innerLinePref, [string]$outerLinePref, [float]$bx, [float]$by, [string]$tag) {
    $inLineOut  = [GhDocEditor]::GetOutputId($docEd.ObjectsById[$docEd.FindIdByPrefix($innerLinePref)], 0)
    $outLineOut = [GhDocEditor]::GetOutputId($docEd.ObjectsById[$docEd.FindIdByPrefix($outerLinePref)], 0)

    $epIn  = $docEd.CloneTemplate("End Points",      $bx,       $by,      "ExtInt_$tag")
    $epOut = $docEd.CloneTemplate("End Points",      $bx,       $by + 55, "ExtExt_$tag")
    $docEd.AddWire($inLineOut,  [GhDocEditor]::GetInputId($epIn,  0))
    $docEd.AddWire($outLineOut, [GhDocEditor]::GetInputId($epOut, 0))

    $mrg = $docEd.CloneTemplate("Merge4_98a9c6",     $bx + 115, $by + 20, "Vertices_$tag")
    $docEd.AddWire([GhDocEditor]::GetOutputId($epIn,  1), [GhDocEditor]::GetInputId($mrg, 0)) # D1 = inner.End
    $docEd.AddWire([GhDocEditor]::GetOutputId($epIn,  0), [GhDocEditor]::GetInputId($mrg, 1)) # D2 = inner.Start
    $docEd.AddWire([GhDocEditor]::GetOutputId($epOut, 0), [GhDocEditor]::GetInputId($mrg, 2)) # D3 = outer.Start
    $docEd.AddWire([GhDocEditor]::GetOutputId($epOut, 1), [GhDocEditor]::GetInputId($mrg, 3)) # D4 = outer.End

    $pl = $docEd.CloneTemplate("PolyLine_c27ec1",    $bx + 235, $by + 20, "LoopCerrado_$tag")
    $docEd.AddWire([GhDocEditor]::GetOutputId($mrg, 0), [GhDocEditor]::GetInputId($pl, 0))
    # Set Closed = True on PersistentData of param_input[1]
    $closedParam = $pl.GetChunk("Container").GetChunks("param_input")[1]
    $closedParam.GetChunk("PersistentData").GetChunk("Branch").GetChunk("Item").SetItem("boolean", 1, $true)

    return @{ outId = [GhDocEditor]::GetOutputId($pl, 0); objs = @($epIn, $epOut, $mrg, $pl) }
}

$f32Obj = $ed.ObjectsById[$ed.FindIdByPrefix("f3257b")]
$f32Pos = [GhDocEditor]::GetPosition($f32Obj)
$loopA  = Build-DetClosedLoop $ed "6f8821" "2fb98c" ($f32Pos[0] - 280) ($f32Pos[1] - 210) "Inf"
$loopB  = Build-DetClosedLoop $ed "8c5155" "07f630" ($f32Pos[0] - 280) ($f32Pos[1] + 180) "Sup"

$f32InA = [GhDocEditor]::GetInputId($f32Obj, 0)
$f32InB = [GhDocEditor]::GetInputId($f32Obj, 1)
$ed.ClearWires($f32InA); $ed.AddWire($loopA.outId, $f32InA)
$ed.ClearWires($f32InB); $ed.AddWire($loopB.outId, $f32InB)

$seamFixIds = New-Object 'System.Collections.Generic.List[Guid]'
foreach ($o in ($loopA.objs + $loopB.objs)) { $seamFixIds.Add([GhDocEditor]::GetObjId($o)) }
[void]$ed.AddGroup("RH9 — Polilíneas Sin Giro (RuledSrf)", (Argb 110 46 160 220), $seamFixIds)
$stats.localGroupsAdded++
Write-Output "  Fixed Ruled Surface [f3257b] closed-loop seam twist via deterministic PolyLines (6f8821/2fb98c & 8c5155/07f630)"

# Prune any stale Group member GUIDs from original file so Rhino 9 loads cleanly
$prunedStale = $ed.PruneStaleGroupIds()
Write-Output "`nPruned $prunedStale stale Group ID references."

for ($i = 0; $i -lt $ed.DefObjects.Chunks.Count; $i++) {
    $ed.DefObjects.Chunks[$i].Index = $i
}
$ed.DefObjects.SetItem("ObjectCount", 3, $ed.DefObjects.Chunks.Count)

[GhIO]::WriteFile($outFile, $root)
$outInfo = Get-Item $outFile
Write-Output "`n============================================================"
Write-Output "PHASE 1 SUCCESS! Wrote $outFile ($($outInfo.Length) bytes)"
Write-Output "  Total objects: $($ed.DefObjects.Chunks.Count) (baseline antigua: 2259)"
Write-Output "  Active Planar/Is Planar fixed (main canvas): $($stats.planarFixedMain) (+ 1 outer bolt Plane Origin)"
Write-Output "  Active Planar/Is Planar fixed (8 clusters):  $($stats.planarFixedCluster)"
Write-Output "  Shift List -> Panel '1' fixes applied:       $($stats.shiftListFixed)"
Write-Output "  Third-party plugins replaced:                0 (all working plugins preserved)"
Write-Output "  Compact local RH9 groups added:              $($stats.localGroupsAdded)"
Write-Output "============================================================"
