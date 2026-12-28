# Phase 2 Builder: 05_v2.1_Paso1_Compatible_Rhino9_VERIFICADO.gh -> 06_v2.2_Paso2_Diseno_R3_Rhino9.gh
# Adds ONE clean, 100% native, upstream Dispatch-gated R3 redesign module matching R3-6-PLAb-1_FOTO.jpg:
#   - Group 01 (R3 Control Panel): 3 mm sliders (Espesor paredes brazo, Espesor nervio central,
#     Espesor pared casquillo tornillo) + Modo diseño (False=R2, True=R3) + Unir sólido final para exportar STL (default False)
#   - Group 06 (R3 Arm Slots & Central Rib): Replaces solid arm top face [54f55f] (when Modo=True) with
#     perforated arm top face (2 parallel vertical slots + central radial rib) + 8 vertical slot walls
#     + 2 slot bottom floors at the exact 19.8 mm pocket floor level (keeping 2.2 mm bottom plate 468e27/5f1df7 intact!)
#     Uses strictly 1 radial + 1 transverse vector per arm (zero 2x tree duplication).
#   - Group 07 (R3 Coaxial Bolt Sleeves): 2 closed hollow cylindrical bolt sleeves per arm coaxial with
#     the 2 bolt holes (r_ext = r_int + Espesor_casquillo), inset 0.5 mm inside inner/outer solid walls
#     to eliminate coplanar z-fighting, with Extrude Direction properly grafted.
#   - Group 08 (Fast Preview & Bambu Lab Watertight STL Export): Fast Mesh Join -> Weld -> Unify path (default False)
#     + upstream Dispatch-gated Cap Holes -> Solid Union -> Mesh Brep watertight export path (True).
#   - Leaves ALL untouched baselines, ALL existing groups, ALL working plugins, and ALL 10 blue RH9 groups intact!

Add-Type -Path @(
    (Join-Path $PSScriptRoot "..\.agents\skills\rhino8-to-rhino9-gh\scripts\gh_lib.cs"),
    (Join-Path $PSScriptRoot "..\.agents\skills\rhino8-to-rhino9-gh\scripts\gh_editor.cs")
)

$inFile  = (Join-Path $PSScriptRoot "..\01_Grasshopper\05_v2.1_Paso1_Compatible_Rhino9_VERIFICADO.gh")
$outFile = (Join-Path $PSScriptRoot "..\01_Grasshopper\06_v2.2_Paso2_Diseno_R3_Rhino9.gh")

$root = [GhIO]::ReadFile($inFile)
$ed   = New-Object GhDocEditor($root)

# Register verified templates from 05_v2.1
$ed.TemplatesByName["PolyLine_c27ec1"]    = $ed.ObjectsById[$ed.FindIdByPrefix("c27ec1")]
$ed.TemplatesByName["PathMapper_AB_to_A"] = $ed.ObjectsById[$ed.FindIdByPrefix("799956")]

function Argb([int]$a, [int]$r, [int]$g, [int]$b) {
    return (($a -shl 24) -bor ($r -shl 16) -bor ($g -shl 8) -bor $b)
}

function Set-Simplify([GhDocEditor]$docEd, [Guid]$paramId) {
    $docEd.ParamsById[$paramId].SetItem("SimplifyData", 1, $true)
}

function Add-ClosedPolyLine([GhDocEditor]$docEd, [float]$x, [float]$y, [string]$nick, [Guid]$vertsSourceId) {
    $pl = $docEd.CloneTemplate("PolyLine_c27ec1", $x, $y, $nick, $true)
    $docEd.AddWire($vertsSourceId, [GhDocEditor]::GetInputId($pl, 0))
    $closedParam = $pl.GetChunk("Container").GetChunks("param_input")[1]
    $closedParam.GetChunk("PersistentData").GetChunk("Branch").GetChunk("Item").SetItem("boolean", 1, $true)
    return $pl
}

function Add-PathMapperABtoA([GhDocEditor]$docEd, [float]$x, [float]$y, [string]$nick, [Guid]$srcId) {
    $pm = $docEd.CloneTemplate("PathMapper_AB_to_A", $x, $y, $nick, $true)
    $pmId = [GhDocEditor]::GetObjId($pm)
    $docEd.AddWire($srcId, $pmId)
    return $pm
}

$greenR3 = Argb 110 46 185 110

# ==============================================================================
# GROUP 01: R3 CONTROL PANEL (x = 160..1080, y = 9470..9830)
# ==============================================================================
Write-Output "=== Adding R3 Group 01: Control Panel (3 mm sliders + 2 toggles) ==="
$g01Ids = New-Object 'System.Collections.Generic.List[Guid]'

$slPared   = $ed.AddSlider(160, 9500, "Espesor paredes brazo (mm)",             2.0, 0.8, 4.0, 1)
$slNervio  = $ed.AddSlider(160, 9550, "Espesor nervio central (mm)",            2.0, 0.8, 4.0, 1)
$slCasq    = $ed.AddSlider(160, 9600, "Espesor pared casquillo tornillo (mm)",  1.6, 0.6, 4.0, 1)
$tgModoR3  = $ed.AddToggle(160, 9670, "Modo diseño (False=R2, True=R3)",        $true)
$tgSTL     = $ed.AddToggle(160, 9725, "Unir sólido final para exportar STL",    $false)

$idSlPared  = [GhDocEditor]::GetObjId($slPared)
$idSlNervio = [GhDocEditor]::GetObjId($slNervio)
$idSlCasq   = [GhDocEditor]::GetObjId($slCasq)
$idModoR3   = [GhDocEditor]::GetObjId($tgModoR3)
$idSTL      = [GhDocEditor]::GetObjId($tgSTL)

# Scale mm -> model units (reuse existing 0.01 factor panel [06eadf])
$idScale01 = $ed.FindIdByPrefix("06eadf")

$mulPared  = $ed.CloneTemplate("Multiplication", 660, 9500, "EspPared_u")
$ed.AddWire($idSlPared,  [GhDocEditor]::GetInputId($mulPared, 0))
$ed.AddWire($idScale01,  [GhDocEditor]::GetInputId($mulPared, 1))
$outParedU = [GhDocEditor]::GetOutputId($mulPared, 0)

$mulNervio = $ed.CloneTemplate("Multiplication", 660, 9550, "EspNervio_u")
$ed.AddWire($idSlNervio, [GhDocEditor]::GetInputId($mulNervio, 0))
$ed.AddWire($idScale01,  [GhDocEditor]::GetInputId($mulNervio, 1))
$outNervU  = [GhDocEditor]::GetOutputId($mulNervio, 0)

$mulCasq   = $ed.CloneTemplate("Multiplication", 660, 9600, "EspCasq_u")
$ed.AddWire($idSlCasq,   [GhDocEditor]::GetInputId($mulCasq, 0))
$ed.AddWire($idScale01,  [GhDocEditor]::GetInputId($mulCasq, 1))
$outCasqU  = [GhDocEditor]::GetOutputId($mulCasq, 0)

# Derived R3 slot offset values (all in model units, 1 unit = 100 mm):
# - Front inset inside b20bcf (which is already 1.0 mm = 0.010 inside outer face): Max(0.005, x - 0.010)
# - Back inset inside 447179 (which is already 2.0 mm = 0.020 outside inner ring): Max(0.005, x * 0.4)
# - Half rib width: x / 2
$exFrente = $ed.AddExpression(880, 9480, "Max(0.005, x - 0.010)", @("x"), "EspFrente_u")
$ed.AddWire($outParedU, [GhDocEditor]::GetInputId($exFrente, 0))
$outFrenteU = [GhDocEditor]::GetOutputId($exFrente, 0)

$exFondo  = $ed.AddExpression(880, 9535, "Max(0.005, x * 0.4)",   @("x"), "EspFondo_u")
$ed.AddWire($outParedU, [GhDocEditor]::GetInputId($exFondo, 0))
$outFondoU = [GhDocEditor]::GetOutputId($exFondo, 0)

$exSemiN  = $ed.AddExpression(880, 9590, "x / 2",                 @("x"), "SemiNervio_u")
$ed.AddWire($outNervU,  [GhDocEditor]::GetInputId($exSemiN, 0))
$outSemiNU = [GhDocEditor]::GetOutputId($exSemiN, 0)

# Negatives for opposite offsets
$negPared  = $ed.CloneTemplate("Negative", 1040, 9480, "-EspPared_u")
$ed.AddWire($outParedU,  [GhDocEditor]::GetInputId($negPared, 0))
$outNegParedU = [GhDocEditor]::GetOutputId($negPared, 0)

$negFondo  = $ed.CloneTemplate("Negative", 1040, 9535, "-EspFondo_u")
$ed.AddWire($outFondoU,  [GhDocEditor]::GetInputId($negFondo, 0))
$outNegFondoU = [GhDocEditor]::GetOutputId($negFondo, 0)

$negSemiN  = $ed.CloneTemplate("Negative", 1040, 9590, "-SemiNervio_u")
$ed.AddWire($outSemiNU,  [GhDocEditor]::GetInputId($negSemiN, 0))
$outNegSemiNU = [GhDocEditor]::GetOutputId($negSemiN, 0)

foreach ($o in @($slPared,$slNervio,$slCasq,$tgModoR3,$tgSTL,$mulPared,$mulNervio,$mulCasq,$exFrente,$exFondo,$exSemiN,$negPared,$negFondo,$negSemiN)) {
    $g01Ids.Add([GhDocEditor]::GetObjId($o))
}
[void]$ed.AddGroup("R3 — 01. Parámetros y Control R2/R3", $greenR3, $g01Ids)

# ==============================================================================
# GROUP 06: R3 ARM SLOTS & CENTRAL RADIAL RIB (x = 27600..31100, y = 7000..8250)
# ==============================================================================
Write-Output "=== Adding R3 Group 06: Arm Slots & Central Rib (1 vector/arm, upstream Dispatch) ==="
$g06Ids = New-Object 'System.Collections.Generic.List[Guid]'

# Exact arm top & pocket-floor edges from 05_v2.1 (all 12br/50, {0}..{11}):
$idTopExt = $ed.FindIdByPrefix("b20bcf")
$idTopInt = $ed.FindIdByPrefix("447179")
$idBotExt = $ed.FindIdByPrefix("07b217")
$idBotInt = $ed.FindIdByPrefix("35b46a")

# Upstream Dispatch gating: runs ONLY when Modo diseño = True!
$gtTopExt = $ed.CloneTemplate("Dispatch", 27650, 7100, "Gate_TopExt_R3")
$ed.AddWire($idTopExt, [GhDocEditor]::GetInputId($gtTopExt, 0))
$ed.AddWire($idModoR3, [GhDocEditor]::GetInputId($gtTopExt, 1))
$srcTopExt = [GhDocEditor]::GetOutputId($gtTopExt, 0)

$gtTopInt = $ed.CloneTemplate("Dispatch", 27650, 7180, "Gate_TopInt_R3")
$ed.AddWire($idTopInt, [GhDocEditor]::GetInputId($gtTopInt, 0))
$ed.AddWire($idModoR3, [GhDocEditor]::GetInputId($gtTopInt, 1))
$srcTopInt = [GhDocEditor]::GetOutputId($gtTopInt, 0)

$gtBotExt = $ed.CloneTemplate("Dispatch", 27650, 7700, "Gate_BotExt_R3")
$ed.AddWire($idBotExt, [GhDocEditor]::GetInputId($gtBotExt, 0))
$ed.AddWire($idModoR3, [GhDocEditor]::GetInputId($gtBotExt, 1))
$srcBotExt = [GhDocEditor]::GetOutputId($gtBotExt, 0)

$gtBotInt = $ed.CloneTemplate("Dispatch", 27650, 7780, "Gate_BotInt_R3")
$ed.AddWire($idBotInt, [GhDocEditor]::GetInputId($gtBotInt, 0))
$ed.AddWire($idModoR3, [GhDocEditor]::GetInputId($gtBotInt, 1))
$srcBotInt = [GhDocEditor]::GetOutputId($gtBotInt, 0)

foreach ($o in @($gtTopExt,$gtTopInt,$gtBotExt,$gtBotInt)) { $g06Ids.Add([GhDocEditor]::GetObjId($o)) }

function Build-SlotLevel([GhDocEditor]$docEd, [Guid]$extSrc, [Guid]$intSrc, [float]$bx, [float]$by, [string]$tag, [bool]$buildOuterContour) {
    $objs = New-Object 'System.Collections.Generic.List[GhChunk]'

    $epExt = $docEd.CloneTemplate("End Points",   $bx,       $by,      "Ext_Ext_$tag"); $objs.Add($epExt)
    $epInt = $docEd.CloneTemplate("End Points",   $bx,       $by + 65, "Ext_Int_$tag"); $objs.Add($epInt)
    $mdExt = $docEd.CloneTemplate("Curve Middle", $bx,       $by + 130,"Med_Ext_$tag"); $objs.Add($mdExt)
    $mdInt = $docEd.CloneTemplate("Curve Middle", $bx,       $by + 195,"Med_Int_$tag"); $objs.Add($mdInt)

    $docEd.AddWire($extSrc, [GhDocEditor]::GetInputId($epExt, 0))
    $docEd.AddWire($intSrc, [GhDocEditor]::GetInputId($epInt, 0))
    $docEd.AddWire($extSrc, [GhDocEditor]::GetInputId($mdExt, 0))
    $docEd.AddWire($intSrc, [GhDocEditor]::GetInputId($mdInt, 0))

    $sExt = [GhDocEditor]::GetOutputId($epExt, 0); $eExt = [GhDocEditor]::GetOutputId($epExt, 1)
    $sInt = [GhDocEditor]::GetOutputId($epInt, 0); $eInt = [GhDocEditor]::GetOutputId($epInt, 1)
    $mExt = [GhDocEditor]::GetOutputId($mdExt, 0); $mInt = [GhDocEditor]::GetOutputId($mdInt, 0)

    # 3 arm reference lines: Left side, Right side, Central radial rib axis (1 line per arm)
    $lnIzq = $docEd.CloneTemplate("Line", $bx + 170, $by,      "Borde_Izq_$tag"); $objs.Add($lnIzq)
    $docEd.AddWire($sExt, [GhDocEditor]::GetInputId($lnIzq, 0))
    $docEd.AddWire($sInt, [GhDocEditor]::GetInputId($lnIzq, 1))

    $lnDer = $docEd.CloneTemplate("Line", $bx + 170, $by + 65, "Borde_Der_$tag"); $objs.Add($lnDer)
    $docEd.AddWire($eExt, [GhDocEditor]::GetInputId($lnDer, 0))
    $docEd.AddWire($eInt, [GhDocEditor]::GetInputId($lnDer, 1))

    $lnEje = $docEd.CloneTemplate("Line", $bx + 170, $by + 130,"Eje_Nervio_$tag"); $objs.Add($lnEje)
    $docEd.AddWire($mExt, [GhDocEditor]::GetInputId($lnEje, 0))
    $docEd.AddWire($mInt, [GhDocEditor]::GetInputId($lnEje, 1))

    # 2 directional vectors per arm (strictly 1 vector/arm -> 12br/50!)
    $vRad = $docEd.CloneTemplate("Vector 2Pt", $bx + 170, $by + 205, "Dir_Radial_$tag"); $objs.Add($vRad)
    $docEd.AddWire($mExt, [GhDocEditor]::GetInputId($vRad, 0))
    $docEd.AddWire($mInt, [GhDocEditor]::GetInputId($vRad, 1))
    $vRadOut = [GhDocEditor]::GetOutputId($vRad, 0)

    $vTrn = $docEd.CloneTemplate("Vector 2Pt", $bx + 170, $by + 275, "Dir_Transv_$tag"); $objs.Add($vTrn)
    $docEd.AddWire($sExt, [GhDocEditor]::GetInputId($vTrn, 0))
    $docEd.AddWire($eExt, [GhDocEditor]::GetInputId($vTrn, 1))
    $vTrnOut = [GhDocEditor]::GetOutputId($vTrn, 0)

    # 6 offset displacement vectors (Amplitude)
    $aFr  = $docEd.CloneTemplate("Amplitude", $bx + 350, $by,      "Desp_Frente_$tag");    $objs.Add($aFr)
    $docEd.AddWire($vRadOut,    [GhDocEditor]::GetInputId($aFr, 0))
    $docEd.AddWire($outFrenteU, [GhDocEditor]::GetInputId($aFr, 1))

    $aFo  = $docEd.CloneTemplate("Amplitude", $bx + 350, $by + 55, "Desp_Fondo_$tag");     $objs.Add($aFo)
    $docEd.AddWire($vRadOut,      [GhDocEditor]::GetInputId($aFo, 0))
    $docEd.AddWire($outNegFondoU, [GhDocEditor]::GetInputId($aFo, 1))

    $aIz  = $docEd.CloneTemplate("Amplitude", $bx + 350, $by + 110,"Desp_LatIzq_$tag");    $objs.Add($aIz)
    $docEd.AddWire($vTrnOut,   [GhDocEditor]::GetInputId($aIz, 0))
    $docEd.AddWire($outParedU, [GhDocEditor]::GetInputId($aIz, 1))

    $aDe  = $docEd.CloneTemplate("Amplitude", $bx + 350, $by + 165,"Desp_LatDer_$tag");    $objs.Add($aDe)
    $docEd.AddWire($vTrnOut,      [GhDocEditor]::GetInputId($aDe, 0))
    $docEd.AddWire($outNegParedU, [GhDocEditor]::GetInputId($aDe, 1))

    $aNI  = $docEd.CloneTemplate("Amplitude", $bx + 350, $by + 220,"Desp_NervIzq_$tag");   $objs.Add($aNI)
    $docEd.AddWire($vTrnOut,      [GhDocEditor]::GetInputId($aNI, 0))
    $docEd.AddWire($outNegSemiNU, [GhDocEditor]::GetInputId($aNI, 1))

    $aND  = $docEd.CloneTemplate("Amplitude", $bx + 350, $by + 275,"Desp_NervDer_$tag");   $objs.Add($aND)
    $docEd.AddWire($vTrnOut,   [GhDocEditor]::GetInputId($aND, 0))
    $docEd.AddWire($outSemiNU, [GhDocEditor]::GetInputId($aND, 1))

    # 6 offset lines (Move)
    $mvFr = $docEd.CloneTemplate("Move", $bx + 530, $by,      "Lin_Frente_$tag");    $objs.Add($mvFr)
    $docEd.AddWire($extSrc,                          [GhDocEditor]::GetInputId($mvFr, 0))
    $docEd.AddWire([GhDocEditor]::GetOutputId($aFr,0),[GhDocEditor]::GetInputId($mvFr, 1))

    $mvFo = $docEd.CloneTemplate("Move", $bx + 530, $by + 55, "Lin_Fondo_$tag");     $objs.Add($mvFo)
    $docEd.AddWire($intSrc,                          [GhDocEditor]::GetInputId($mvFo, 0))
    $docEd.AddWire([GhDocEditor]::GetOutputId($aFo,0),[GhDocEditor]::GetInputId($mvFo, 1))

    $mvIz = $docEd.CloneTemplate("Move", $bx + 530, $by + 110,"Lin_LatIzq_$tag");    $objs.Add($mvIz)
    $docEd.AddWire([GhDocEditor]::GetOutputId($lnIzq,0),[GhDocEditor]::GetInputId($mvIz, 0))
    $docEd.AddWire([GhDocEditor]::GetOutputId($aIz,0),  [GhDocEditor]::GetInputId($mvIz, 1))

    $mvDe = $docEd.CloneTemplate("Move", $bx + 530, $by + 165,"Lin_LatDer_$tag");    $objs.Add($mvDe)
    $docEd.AddWire([GhDocEditor]::GetOutputId($lnDer,0),[GhDocEditor]::GetInputId($mvDe, 0))
    $docEd.AddWire([GhDocEditor]::GetOutputId($aDe,0),  [GhDocEditor]::GetInputId($mvDe, 1))

    $mvNI = $docEd.CloneTemplate("Move", $bx + 530, $by + 220,"Lin_NervIzq_$tag");   $objs.Add($mvNI)
    $docEd.AddWire([GhDocEditor]::GetOutputId($lnEje,0),[GhDocEditor]::GetInputId($mvNI, 0))
    $docEd.AddWire([GhDocEditor]::GetOutputId($aNI,0),  [GhDocEditor]::GetInputId($mvNI, 1))

    $mvND = $docEd.CloneTemplate("Move", $bx + 530, $by + 275,"Lin_NervDer_$tag");   $objs.Add($mvND)
    $docEd.AddWire([GhDocEditor]::GetOutputId($lnEje,0),[GhDocEditor]::GetInputId($mvND, 0))
    $docEd.AddWire([GhDocEditor]::GetOutputId($aND,0),  [GhDocEditor]::GetInputId($mvND, 1))

    $lFr = [GhDocEditor]::GetOutputId($mvFr, 0); $lFo = [GhDocEditor]::GetOutputId($mvFo, 0)
    $lIz = [GhDocEditor]::GetOutputId($mvIz, 0); $lDe = [GhDocEditor]::GetOutputId($mvDe, 0)
    $lNI = [GhDocEditor]::GetOutputId($mvNI, 0); $lND = [GhDocEditor]::GetOutputId($mvND, 0)

    # 8 exact corner intersections via Line | Line (Output index 2 = pA!)
    $llSpecs = @(
        @("Pt_Izq0_$tag", $lFr, $lIz, 0),
        @("Pt_Izq1_$tag", $lFr, $lNI, 45),
        @("Pt_Izq2_$tag", $lFo, $lNI, 90),
        @("Pt_Izq3_$tag", $lFo, $lIz, 135),
        @("Pt_Der0_$tag", $lFr, $lND, 195),
        @("Pt_Der1_$tag", $lFr, $lDe, 240),
        @("Pt_Der2_$tag", $lFo, $lDe, 285),
        @("Pt_Der3_$tag", $lFo, $lND, 330)
    )
    $pts = @()
    foreach ($sp in $llSpecs) {
        $ll = $docEd.CloneTemplate("Line | Line", $bx + 720, $by + $sp[3], $sp[0]); $objs.Add($ll)
        $docEd.AddWire($sp[1], [GhDocEditor]::GetInputId($ll, 0))
        $docEd.AddWire($sp[2], [GhDocEditor]::GetInputId($ll, 1))
        $pts += [GhDocEditor]::GetOutputId($ll, 2) # Output 2 = pA (3D point)
    }

    # Grafted Merge (4 corners -> 50br/4) + Deterministic Closed PolyLine (50br/50)
    $mIzq = $docEd.AddMerge($bx + 920, $by + 45, 4, "Pts_RanuraIzq_$tag"); $objs.Add($mIzq)
    for ($k = 0; $k -lt 4; $k++) {
        $inK = [GhDocEditor]::GetInputId($mIzq, $k)
        $docEd.AddWire($pts[$k], $inK)
        $docEd.SetParamMapping($inK, 2) # Graft -> isolates {node; arm}
    }
    $plIzq = Add-ClosedPolyLine $docEd ($bx + 1090) ($by + 45) "Ranura_Izq_$tag" ([GhDocEditor]::GetOutputId($mIzq, 0))
    $objs.Add($plIzq)

    $mDer = $docEd.AddMerge($bx + 920, $by + 235, 4, "Pts_RanuraDer_$tag"); $objs.Add($mDer)
    for ($k = 0; $k -lt 4; $k++) {
        $inK = [GhDocEditor]::GetInputId($mDer, $k)
        $docEd.AddWire($pts[$k + 4], $inK)
        $docEd.SetParamMapping($inK, 2) # Graft -> isolates {node; arm}
    }
    $plDer = Add-ClosedPolyLine $docEd ($bx + 1090) ($by + 235) "Ranura_Der_$tag" ([GhDocEditor]::GetOutputId($mDer, 0))
    $objs.Add($plDer)

    $plOuter = $null
    if ($buildOuterContour) {
        $mOut = $docEd.AddMerge($bx + 920, $by - 75, 4, "Pts_Contorno_$tag"); $objs.Add($mOut)
        $outerPts = @($sExt, $eExt, $eInt, $sInt)
        for ($k = 0; $k -lt 4; $k++) {
            $inK = [GhDocEditor]::GetInputId($mOut, $k)
            $docEd.AddWire($outerPts[$k], $inK)
            $docEd.SetParamMapping($inK, 2) # Graft -> {node; arm}
        }
        $plOuter = Add-ClosedPolyLine $docEd ($bx + 1090) ($by - 75) "Contorno_Brazo_$tag" ([GhDocEditor]::GetOutputId($mOut, 0))
        $objs.Add($plOuter)
    }

    return @{
        izqOut   = [GhDocEditor]::GetOutputId($plIzq, 0)
        derOut   = [GhDocEditor]::GetOutputId($plDer, 0)
        outerOut = if ($plOuter) { [GhDocEditor]::GetOutputId($plOuter, 0) } else { [Guid]::Empty }
        objs     = $objs
    }
}

$lvlSup = Build-SlotLevel $ed $srcTopExt $srcTopInt 27860 7100 "Sup" $true
$lvlInf = Build-SlotLevel $ed $srcBotExt $srcBotInt 27860 7650 "Inf" $false
foreach ($o in $lvlSup.objs) { $g06Ids.Add([GhDocEditor]::GetObjId($o)) }
foreach ($o in $lvlInf.objs) { $g06Ids.Add([GhDocEditor]::GetObjId($o)) }

# Perforated top arm face (outer quad minus 2 slots)
$mTopLoops = $ed.AddMerge(29200, 7120, 3, "Bucles_Cara_Sup")
$ed.AddWire($lvlSup.outerOut, [GhDocEditor]::GetInputId($mTopLoops, 0))
$ed.AddWire($lvlSup.izqOut,   [GhDocEditor]::GetInputId($mTopLoops, 1))
$ed.AddWire($lvlSup.derOut,   [GhDocEditor]::GetInputId($mTopLoops, 2))

$srfTopR3 = $ed.CloneTemplate("Boundary Surfaces", 29420, 7120, "Cara_Brazo_R3_Sup")
$ed.AddWire([GhDocEditor]::GetOutputId($mTopLoops, 0), [GhDocEditor]::GetInputId($srfTopR3, 0))

# 8 vertical slot walls (deterministic closed PolyLine -> Ruled Surface, zero twist!)
$wallIzq = $ed.CloneTemplate("Ruled Surface", 29420, 7280, "Paredes_Ranura_Izq")
$ed.AddWire($lvlSup.izqOut, [GhDocEditor]::GetInputId($wallIzq, 0))
$ed.AddWire($lvlInf.izqOut, [GhDocEditor]::GetInputId($wallIzq, 1))

$wallDer = $ed.CloneTemplate("Ruled Surface", 29420, 7380, "Paredes_Ranura_Der")
$ed.AddWire($lvlSup.derOut, [GhDocEditor]::GetInputId($wallDer, 0))
$ed.AddWire($lvlInf.derOut, [GhDocEditor]::GetInputId($wallDer, 1))

# 2 flat slot bottom floors at the exact 19.8 mm pocket floor level (sealing above 2.2 mm bottom plate!)
$flrIzq = $ed.CloneTemplate("Boundary Surfaces", 29420, 7500, "Fondo_Ranura_Izq")
$ed.AddWire($lvlInf.izqOut, [GhDocEditor]::GetInputId($flrIzq, 0))

$flrDer = $ed.CloneTemplate("Boundary Surfaces", 29420, 7600, "Fondo_Ranura_Der")
$ed.AddWire($lvlInf.derOut, [GhDocEditor]::GetInputId($flrDer, 0))

# Join per arm (50br/50 -> 11 faces per arm) then collapse {A;B} -> {A} (12br/50 matching 54f55f!)
$mArmBreps = $ed.AddMerge(29680, 7320, 5, "Piezas_Brazo_R3")
$ed.AddWire([GhDocEditor]::GetOutputId($srfTopR3, 0), [GhDocEditor]::GetInputId($mArmBreps, 0))
$ed.AddWire([GhDocEditor]::GetOutputId($wallIzq,  0), [GhDocEditor]::GetInputId($mArmBreps, 1))
$ed.AddWire([GhDocEditor]::GetOutputId($wallDer,  0), [GhDocEditor]::GetInputId($mArmBreps, 2))
$ed.AddWire([GhDocEditor]::GetOutputId($flrIzq,   0), [GhDocEditor]::GetInputId($mArmBreps, 3))
$ed.AddWire([GhDocEditor]::GetOutputId($flrDer,   0), [GhDocEditor]::GetInputId($mArmBreps, 4))

$joinArmR3 = $ed.CloneTemplate("Brep Join", 29900, 7320, "Brep_Brazo_R3")
$ed.AddWire([GhDocEditor]::GetOutputId($mArmBreps, 0), [GhDocEditor]::GetInputId($joinArmR3, 0))

$pmArmR3 = Add-PathMapperABtoA $ed 30150 7320 "Brazo_R3_PorNodo" ([GhDocEditor]::GetOutputId($joinArmR3, 0))
$pmArmR3Id = [GhDocEditor]::GetObjId($pmArmR3)

# Stream Filter swapping solid R2 top face [54f55f] <-> R3 pocketed arm cavity into [ab9a3f]!
$id54f55f    = $ed.FindIdByPrefix("54f55f")
$out54f55f   = [GhDocEditor]::GetOutputId($ed.ObjectsById[$id54f55f], 0)
$selTapaR2R3 = $ed.AddStreamFilter2(30450, 7250, "Selector_TapaBrazo_R2_R3")
$selTapaId   = [GhDocEditor]::GetObjId($selTapaR2R3)
$selTapaOut  = [GhDocEditor]::GetOutputId($selTapaR2R3, 0)

$rewired54 = $ed.RewireConsumers($out54f55f, $selTapaOut, $selTapaId)
$ed.AddWire($idModoR3,  [GhDocEditor]::GetInputId($selTapaR2R3, 0)) # Gate
$ed.AddWire($out54f55f, [GhDocEditor]::GetInputId($selTapaR2R3, 1)) # Stream 0 (False = R2)
$ed.AddWire($pmArmR3Id, [GhDocEditor]::GetInputId($selTapaR2R3, 2)) # Stream 1 (True  = R3)
Write-Output "  Rewired [54f55f] -> Selector_TapaBrazo_R2_R3 -> [ab9a3f] ($rewired54 consumer)"

foreach ($o in @($mTopLoops,$srfTopR3,$wallIzq,$wallDer,$flrIzq,$flrDer,$mArmBreps,$joinArmR3,$pmArmR3,$selTapaR2R3)) {
    $g06Ids.Add([GhDocEditor]::GetObjId($o))
}
[void]$ed.AddGroup("R3 — 06. Aligeramiento Brazos (2 Ranuras + Nervio Central)", $greenR3, $g06Ids)

# ==============================================================================
# GROUP 07: R3 COAXIAL CYLINDRICAL BOLT SLEEVES (x = 31100..33500, y = 7000..7700)
# ==============================================================================
Write-Output "=== Adding R3 Group 07: Coaxial Bolt Sleeves (grafted Extrude Direction) ==="
$g07Ids = New-Object 'System.Collections.Generic.List[Guid]'

# Exact bolt sources from 05_v2.1:
$outPlBolt   = [GhDocEditor]::GetOutputId($ed.ObjectsById[$ed.FindIdByPrefix("1011f9")], 0) # 12br/50 ({0;0;0}..{0;0;11})
$outCirBolt  = [GhDocEditor]::GetOutputId($ed.ObjectsById[$ed.FindIdByPrefix("a7ac0c")], 0) # 12br/50 ({0;0;0}..{0;0;11})
$outVecBolt  = [GhDocEditor]::GetOutputId($ed.ObjectsById[$ed.FindIdByPrefix("6eac0c")], 0) # 12br/50 outward vector (len=14.5mm)
$outRInt     = [GhDocEditor]::GetOutputId($ed.ObjectsById[$ed.FindIdByPrefix("fd5d8e")], 0) # r_int = D_taladro/2 (1.6mm = 0.016)
$idDCu       = $ed.FindIdByPrefix("309ed5")                                                 # DC in model units (0.145)
$outShiftTop = [GhDocEditor]::GetOutputId($ed.ObjectsById[$ed.FindIdByPrefix("abdddf")], 0) # 50br/50 ({0;0}..{11;2}) vertical bolt shift!

# Upstream Dispatch gating + Simplify so {0;0;n} -> {n} (12br/50) cleanly!
$gtPlBolt = $ed.CloneTemplate("Dispatch", 31150, 7060, "Gate_PlTornillo_R3")
$ed.AddWire($outPlBolt, [GhDocEditor]::GetInputId($gtPlBolt, 0))
$ed.AddWire($idModoR3,  [GhDocEditor]::GetInputId($gtPlBolt, 1))
$srcPlBolt = [GhDocEditor]::GetOutputId($gtPlBolt, 0)
Set-Simplify $ed $srcPlBolt

$gtCirBolt = $ed.CloneTemplate("Dispatch", 31150, 7150, "Gate_CirInt_R3")
$ed.AddWire($outCirBolt, [GhDocEditor]::GetInputId($gtCirBolt, 0))
$ed.AddWire($idModoR3,   [GhDocEditor]::GetInputId($gtCirBolt, 1))
$srcCirBolt = [GhDocEditor]::GetOutputId($gtCirBolt, 0)
Set-Simplify $ed $srcCirBolt

$gtVecBolt = $ed.CloneTemplate("Dispatch", 31150, 7250, "Gate_VecTornillo_R3")
$ed.AddWire($outVecBolt, [GhDocEditor]::GetInputId($gtVecBolt, 0))
$ed.AddWire($idModoR3,   [GhDocEditor]::GetInputId($gtVecBolt, 1))
$srcVecBolt = [GhDocEditor]::GetOutputId($gtVecBolt, 0)
Set-Simplify $ed $srcVecBolt

# Sleeve outer radius = r_int + Espesor_casquillo
$addRExt = $ed.CloneTemplate("Addition", 31150, 7380, "RadioExt_Casquillo")
$ed.AddWire($outRInt,  [GhDocEditor]::GetInputId($addRExt, 0))
$ed.AddWire($outCasqU, [GhDocEditor]::GetInputId($addRExt, 1))
$outRExt = [GhDocEditor]::GetOutputId($addRExt, 0)

# Inset sleeve 0.5 mm (0.005) inside BOTH inner ring wall & outer arm wall (length = DC - 1.0 mm)
# -> Zero coplanar z-fighting on inner/outer faces, ends buried cleanly inside 2 mm solid walls!
$pnlInset = $ed.AddPanel(31150, 7470, "Retranqueo_0.5mm", "0.005", 110, 24)
$exLenCasq = $ed.AddExpression(31150, 7540, "Max(0.02, dc - 0.010)", @("dc"), "Largo_Casq_u")
$ed.AddWire($idDCu, [GhDocEditor]::GetInputId($exLenCasq, 0))

$ampStart = $ed.CloneTemplate("Amplitude", 31420, 7310, "Desp_Inicio_Casq")
$ed.AddWire($srcVecBolt,                    [GhDocEditor]::GetInputId($ampStart, 0))
$ed.AddWire([GhDocEditor]::GetObjId($pnlInset), [GhDocEditor]::GetInputId($ampStart, 1))

$ampLen = $ed.CloneTemplate("Amplitude", 31420, 7400, "Vec_Extrusion_Casq")
$ed.AddWire($srcVecBolt,                         [GhDocEditor]::GetInputId($ampLen, 0))
$ed.AddWire([GhDocEditor]::GetOutputId($exLenCasq,0), [GhDocEditor]::GetInputId($ampLen, 1))

# Outer circle + grafted annular face (Corona_Casquillo)
$cirExt = $ed.CloneTemplate("Circle", 31420, 7090, "CirculoExt_Casq")
$ed.AddWire($srcPlBolt, [GhDocEditor]::GetInputId($cirExt, 0))
$ed.AddWire($outRExt,   [GhDocEditor]::GetInputId($cirExt, 1))

$mRing = $ed.AddMerge(31640, 7120, 2, "Anillo_Int_Ext")
$inR0 = [GhDocEditor]::GetInputId($mRing, 0); $inR1 = [GhDocEditor]::GetInputId($mRing, 1)
$ed.AddWire($srcCirBolt, [GhDocEditor]::GetInputId($mRing, 0))
$ed.AddWire([GhDocEditor]::GetOutputId($cirExt, 0), [GhDocEditor]::GetInputId($mRing, 1))
$ed.SetParamMapping($inR0, 2) # Graft -> {node; arm} (50br/100)
$ed.SetParamMapping($inR1, 2) # Graft -> {node; arm}

$corona = $ed.CloneTemplate("Boundary Surfaces", 31860, 7120, "Corona_Casquillo")
$ed.AddWire([GhDocEditor]::GetOutputId($mRing, 0), [GhDocEditor]::GetInputId($corona, 0))

# Shift corona +0.5 mm outward into solid inner wall (Motion GRAFTED to match {node; arm}!)
$mvCorona = $ed.CloneTemplate("Move", 32080, 7120, "Corona_Desplazada")
$ed.AddWire([GhDocEditor]::GetOutputId($corona, 0),   [GhDocEditor]::GetInputId($mvCorona, 0))
$inMvDir = [GhDocEditor]::GetInputId($mvCorona, 1)
$ed.AddWire([GhDocEditor]::GetOutputId($ampStart, 0), $inMvDir)
$ed.SetParamMapping($inMvDir, 2) # Graft -> {node; arm}

# Extrude + Cap Holes (Extrude Direction GRAFTED to match {node; arm}!)
$extCasq = $ed.CloneTemplate("Extrude", 32300, 7120, "Casquillo_Inf_Extr")
$ed.AddWire([GhDocEditor]::GetOutputId($mvCorona, 0), [GhDocEditor]::GetInputId($extCasq, 0))
$inExtDir = [GhDocEditor]::GetInputId($extCasq, 1)
$ed.AddWire([GhDocEditor]::GetOutputId($ampLen, 0), $inExtDir)
$ed.SetParamMapping($inExtDir, 2) # Graft -> {node; arm} (CRITICAL!)

$capCasqInf = $ed.CloneTemplate("Cap Holes", 32520, 7120, "Casquillo_Inf_Solido")
$ed.AddWire([GhDocEditor]::GetOutputId($extCasq, 0), [GhDocEditor]::GetInputId($capCasqInf, 0))
$outCasqInf = [GhDocEditor]::GetOutputId($capCasqInf, 0)
Set-Simplify $ed $outCasqInf # Guarantees {n;a} (50br/50) matching abdddf!

# Upper coaxial bolt sleeve = Move(Casquillo_Inf_Solido, abdddf) (both 50br/50 {n;a}!)
$mvCasqSup = $ed.CloneTemplate("Move", 32740, 7210, "Casquillo_Sup_Solido")
$ed.AddWire($outCasqInf,  [GhDocEditor]::GetInputId($mvCasqSup, 0))
$ed.AddWire($outShiftTop, [GhDocEditor]::GetInputId($mvCasqSup, 1))
$outCasqSup = [GhDocEditor]::GetOutputId($mvCasqSup, 0)

# Merge both sleeves per arm (50br/100) -> SimplifyData ({0;0;n;a} -> {n;a}) -> collapse {A;B} -> {A} (12br/100 per node!)
$mCasqs = $ed.AddMerge(32960, 7160, 2, "Casquillos_Par")
$ed.AddWire($outCasqInf, [GhDocEditor]::GetInputId($mCasqs, 0))
$ed.AddWire($outCasqSup, [GhDocEditor]::GetInputId($mCasqs, 1))
$outMCasqs = [GhDocEditor]::GetOutputId($mCasqs, 0)
Set-Simplify $ed $outMCasqs

$pmCasqs = Add-PathMapperABtoA $ed 33200 7160 "Casquillos_R3_PorNodo" $outMCasqs
$pmCasqsId = [GhDocEditor]::GetObjId($pmCasqs)

foreach ($o in @($gtPlBolt,$gtCirBolt,$gtVecBolt,$addRExt,$pnlInset,$exLenCasq,$ampStart,$ampLen,$cirExt,$mRing,$corona,$mvCorona,$extCasq,$capCasqInf,$mvCasqSup,$mCasqs,$pmCasqs)) {
    $g07Ids.Add([GhDocEditor]::GetObjId($o))
}
[void]$ed.AddGroup("R3 — 07. Casquillos Cilíndricos Tornillos", $greenR3, $g07Ids)

# ==============================================================================
# GROUP 08: FAST PREVIEW & WATERTIGHT BAMBU LAB STL EXPORT (x = 33750..36400, y = 7000..7750)
# ==============================================================================
Write-Output "=== Adding R3 Group 08: Fast Preview + Upstream Dispatch-Gated STL Export ==="
$g08Ids = New-Object 'System.Collections.Generic.List[Guid]'

$outMeshBase = [GhDocEditor]::GetOutputId($ed.ObjectsById[$ed.FindIdByPrefix("b2657d")], 0) # 12br/12 joined node mesh (Millipede + Brep)
$outBrepBase = [GhDocEditor]::GetOutputId($ed.ObjectsById[$ed.FindIdByPrefix("cb2f86")], 0) # 12br/12 joined node Brep
$outMeshSet  = [GhDocEditor]::GetOutputId($ed.ObjectsById[$ed.FindIdByPrefix("78f52e")], 0) # Settings (Custom)
$outCap1     = [GhDocEditor]::GetOutputId($ed.ObjectsById[$ed.FindIdByPrefix("468e27")], 0) # Millipede Cap 1
$outCap2     = [GhDocEditor]::GetOutputId($ed.ObjectsById[$ed.FindIdByPrefix("5f1df7")], 0) # Millipede Cap 2

# --- Path A (Default, Toggle STL = False): Fast Mesh Join -> Weld -> Unify (0 booleans!) ---
$meshCasq = $ed.CloneTemplate("Mesh Brep", 33800, 7120, "Malla_Casquillos_R3")
$ed.AddWire($pmCasqsId,  [GhDocEditor]::GetInputId($meshCasq, 0))
$ed.AddWire($outMeshSet, [GhDocEditor]::GetInputId($meshCasq, 1))

$mFast = $ed.AddMerge(34050, 7120, 2, "Mallas_Nudo_R3")
$ed.AddWire($outMeshBase,                       [GhDocEditor]::GetInputId($mFast, 0))
$ed.AddWire([GhDocEditor]::GetOutputId($meshCasq,0), [GhDocEditor]::GetInputId($mFast, 1))

$mjFast = $ed.CloneTemplate("Mesh Join", 34280, 7120, "Malla_Rapida_Join")
$ed.AddWire([GhDocEditor]::GetOutputId($mFast, 0), [GhDocEditor]::GetInputId($mjFast, 0))

$wldFast = $ed.CloneTemplate("Weld Mesh", 34500, 7120, "Soldar_Malla_R3")
$ed.AddWire([GhDocEditor]::GetOutputId($mjFast, 0), [GhDocEditor]::GetInputId($wldFast, 0))

$uniFast = $ed.CloneTemplate("Unify Mesh", 34720, 7120, "Unificar_Normales_R3")
$ed.AddWire([GhDocEditor]::GetOutputId($wldFast, 0), [GhDocEditor]::GetInputId($uniFast, 0))
$outFastMesh = [GhDocEditor]::GetOutputId($uniFast, 0)

# --- Path B (Toggle STL = True ONLY): Upstream Dispatch -> Planar Bottom Caps (no red Cap Holes error!) -> Closed Check -> Solid Union -> Combine fallback ---
$idCrvBot1 = $ed.FindIdByPrefix("400203") # 1br/12 outer bottom loop (planar on flat nodes, non-planar on curved domes)
$idCrvBot2 = $ed.FindIdByPrefix("29aeda") # 1br/12 inner floor loop

$gtStlShell = $ed.CloneTemplate("Dispatch", 33800, 7380, "Gate_STL_Nudo")
$ed.AddWire($outBrepBase, [GhDocEditor]::GetInputId($gtStlShell, 0))
$ed.AddWire($idSTL,       [GhDocEditor]::GetInputId($gtStlShell, 1))

$gtStlCasq = $ed.CloneTemplate("Dispatch", 33800, 7500, "Gate_STL_Casquillos")
$ed.AddWire($pmCasqsId, [GhDocEditor]::GetInputId($gtStlCasq, 0))
$ed.AddWire($idSTL,     [GhDocEditor]::GetInputId($gtStlCasq, 1))

$gtCrv1 = $ed.CloneTemplate("Dispatch", 33800, 7610, "Gate_STL_Tapa1")
$ed.AddWire($idCrvBot1, [GhDocEditor]::GetInputId($gtCrv1, 0))
$ed.AddWire($idSTL,     [GhDocEditor]::GetInputId($gtCrv1, 1))

$gtCrv2 = $ed.CloneTemplate("Dispatch", 33800, 7700, "Gate_STL_Tapa2")
$ed.AddWire($idCrvBot2, [GhDocEditor]::GetInputId($gtCrv2, 0))
$ed.AddWire($idSTL,     [GhDocEditor]::GetInputId($gtCrv2, 1))

# Boundary Surfaces on bottom loops (succeeds cleanly on flat nodes; empty without red error on curved domes!)
$bndCap1 = $ed.CloneTemplate("Boundary Surfaces", 34020, 7610, "Tapa_Plana_Ext")
$inBC1 = [GhDocEditor]::GetInputId($bndCap1, 0)
$ed.AddWire([GhDocEditor]::GetOutputId($gtCrv1, 0), $inBC1)
$ed.SetParamMapping($inBC1, 2) # Graft 1br/12 -> {0;0}..{0;11}
$outBC1 = [GhDocEditor]::GetOutputId($bndCap1, 0)
Set-Simplify $ed $outBC1       # SimplifyData -> {0}..{11} matching cb2f86!

$bndCap2 = $ed.CloneTemplate("Boundary Surfaces", 34020, 7700, "Tapa_Plana_Int")
$inBC2 = [GhDocEditor]::GetInputId($bndCap2, 0)
$ed.AddWire([GhDocEditor]::GetOutputId($gtCrv2, 0), $inBC2)
$ed.SetParamMapping($inBC2, 2) # Graft 1br/12 -> {0;0}..{0;11}
$outBC2 = [GhDocEditor]::GetOutputId($bndCap2, 0)
Set-Simplify $ed $outBC2       # SimplifyData -> {0}..{11} matching cb2f86!

$mCapShell = $ed.AddMerge(34220, 7420, 3, "Nudo_Con_Tapas_Planas")
$ed.AddWire([GhDocEditor]::GetOutputId($gtStlShell, 0), [GhDocEditor]::GetInputId($mCapShell, 0))
$ed.AddWire($outBC1,                                    [GhDocEditor]::GetInputId($mCapShell, 1))
$ed.AddWire($outBC2,                                    [GhDocEditor]::GetInputId($mCapShell, 2))

# Check Closed (True on flat planar-bottom nodes -> full Solid Union; False on curved Millipede dome -> safe fallback!)
$chkClosed = $ed.CloneTemplate("Brep Join", 34420, 7420, "Comprobar_Cerrado_STL")
$ed.AddWire([GhDocEditor]::GetOutputId($mCapShell, 0), [GhDocEditor]::GetInputId($chkClosed, 0))

$dispSolid = $ed.CloneTemplate("Dispatch", 34620, 7380, "Solo_Solidos_STL")
$ed.AddWire([GhDocEditor]::GetOutputId($chkClosed, 0), [GhDocEditor]::GetInputId($dispSolid, 0))
$ed.AddWire([GhDocEditor]::GetOutputId($chkClosed, 1), [GhDocEditor]::GetInputId($dispSolid, 1))

$dispCasqS = $ed.CloneTemplate("Dispatch", 34620, 7500, "Casq_De_Solidos_STL")
$ed.AddWire([GhDocEditor]::GetOutputId($gtStlCasq, 0), [GhDocEditor]::GetInputId($dispCasqS, 0))
$ed.AddWire([GhDocEditor]::GetOutputId($chkClosed, 1), [GhDocEditor]::GetInputId($dispCasqS, 1))

$mStlBreps = $ed.AddMerge(34840, 7420, 2, "Breps_Para_Union_STL")
$ed.AddWire([GhDocEditor]::GetOutputId($dispSolid, 0), [GhDocEditor]::GetInputId($mStlBreps, 0))
$ed.AddWire([GhDocEditor]::GetOutputId($dispCasqS, 0), [GhDocEditor]::GetInputId($mStlBreps, 1))

$sUnion = $ed.CloneTemplate("Solid Union", 35060, 7420, "Union_Solida_BambuLab")
$ed.AddWire([GhDocEditor]::GetOutputId($mStlBreps, 0), [GhDocEditor]::GetInputId($sUnion, 0))

$mbStl = $ed.CloneTemplate("Mesh Brep", 35280, 7420, "Malla_Solido_STL")
$ed.AddWire([GhDocEditor]::GetOutputId($sUnion, 0), [GhDocEditor]::GetInputId($mbStl, 0))
$ed.AddWire($outMeshSet,                            [GhDocEditor]::GetInputId($mbStl, 1))

$wldStl = $ed.CloneTemplate("Weld Mesh", 35480, 7420, "Soldar_STL")
$ed.AddWire([GhDocEditor]::GetOutputId($mbStl, 0), [GhDocEditor]::GetInputId($wldStl, 0))

$uniStl = $ed.CloneTemplate("Unify Mesh", 35680, 7420, "Unificar_STL")
$ed.AddWire([GhDocEditor]::GetOutputId($wldStl, 0), [GhDocEditor]::GetInputId($uniStl, 0))

# Combine Data: uses watertight Solid-Union mesh where closed, falls back per-node to welded Millipede+Sleeves mesh on curved domes!
$combStl = $ed.CloneTemplate("Combine Data", 35900, 7380, "Combinar_STL_Seguro")
$ed.AddWire([GhDocEditor]::GetOutputId($uniStl, 0), [GhDocEditor]::GetInputId($combStl, 0))
$ed.AddWire($outFastMesh,                           [GhDocEditor]::GetInputId($combStl, 1))
$outStlMesh = [GhDocEditor]::GetOutputId($combStl, 0)

# Final Selector: Fast Mesh (False) vs Solid-Unioned STL (True)
$selFinal = $ed.AddStreamFilter2(36160, 7250, "SALIDA_FINAL_STL")
$ed.AddWire($idSTL,       [GhDocEditor]::GetInputId($selFinal, 0)) # Gate
$ed.AddWire($outFastMesh, [GhDocEditor]::GetInputId($selFinal, 1)) # Stream 0 (False = Fast Preview)
$ed.AddWire($outStlMesh,  [GhDocEditor]::GetInputId($selFinal, 2)) # Stream 1 (True  = Solid Union STL)

# Visible final output mesh parameter: NUDO_R3_FINAL
$outFinal = $ed.CloneTemplate("Mesh", 36460, 7250, "NUDO_R3_FINAL", $false) # VISIBLE!
$ed.AddWire([GhDocEditor]::GetOutputId($selFinal, 0), [GhDocEditor]::GetObjId($outFinal))

# Hide legacy visible R2 preview [1a1561] so only NUDO_R3_FINAL renders cleanly (no overlapping meshes!)
$oldVis = $ed.ObjectsById[$ed.FindIdByPrefix("1a1561")]
$oldVis.GetChunk("Container").SetItem("Hidden", 1, $true)

foreach ($o in @($meshCasq,$mFast,$mjFast,$wldFast,$uniFast,$gtStlShell,$gtStlCasq,$gtCrv1,$gtCrv2,$bndCap1,$bndCap2,$mCapShell,$chkClosed,$dispSolid,$dispCasqS,$mStlBreps,$sUnion,$mbStl,$wldStl,$uniStl,$combStl,$selFinal,$outFinal)) {
    $g08Ids.Add([GhDocEditor]::GetObjId($o))
}
[void]$ed.AddGroup("R3 — 08. Ensamblaje Rápido y Exportación STL (Bambu Lab)", $greenR3, $g08Ids)

# Prune stale group IDs & finalize ObjectCount
$prunedStale = $ed.PruneStaleGroupIds()
Write-Output "`nPruned $prunedStale stale Group ID references."

for ($i = 0; $i -lt $ed.DefObjects.Chunks.Count; $i++) {
    $ed.DefObjects.Chunks[$i].Index = $i
}
$ed.DefObjects.SetItem("ObjectCount", 3, $ed.DefObjects.Chunks.Count)

[GhIO]::WriteFile($outFile, $root)
$outInfo = Get-Item $outFile
Write-Output "`n============================================================"
Write-Output "PHASE 2 BUILD SUCCESS! Wrote $outFile ($($outInfo.Length) bytes)"
Write-Output "  Total objects: $($ed.DefObjects.Chunks.Count) (Phase 1 baseline: 2321)"
Write-Output "  Added 4 compact green 'R3 —' groups (Control, Slots, Sleeves, STL Output)"
Write-Output "============================================================"
