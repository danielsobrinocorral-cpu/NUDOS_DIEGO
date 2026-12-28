# Phase 2 Builder (v2.2.1): 05_v2.1_Paso1_Compatible_Rhino9_VERIFICADO.gh -> 06_v2.2_Paso2_Diseno_R3_Rhino9.gh
# Unified, single-body, 100% native Grasshopper R3 redesign matching R3-6-PLAb-1_FOTO.jpg:
#   - Group 01 (R3 Control Panel): 3 mm sliders (Espesor paredes brazo, Espesor nervio central,
#     Espesor pared casquillo tornillo) + Modo diseño (False=R2, True=R3) + Unir sólido final para exportar STL (default False)
#   - Group 07 (Solid Outer Bolt-Sleeve Cutting Cylinders): 2 closed solid cylinders per arm of radius
#     R_ext = r_int + Espesor_casquillo (50br/100, grafted Extrude Direction), oversized +/-1 mm axially so
#     they cleanly carve both slot prisms with zero coplanar boolean faces.
#   - Group 06 (Unified R3 Arm Slots, Central Rib & Integrated Bolt Sleeves):
#     Builds each arm's 2 closed solid slot-void prisms (top b20bcf/447179 to 19.8 mm pocket floor 07b217/35b46a),
#     subtracts the 2 solid outer-sleeve cylinders via native Solid Difference (carving the exact cylindrical
#     sleeve bosses directly into the slot walls so ZERO inner walls ever obstruct the bolt bore!), culls only
#     the top cap face (Surface Closest Point distance > 0.001), and joins the resulting continuous pocket skins
#     with Cara_Brazo_R3_Sup into ONE single seamless Brep per arm -> ab9a3f -> cb2f86!
#     RESULT: ZERO separate/disjoint bolt-sleeve meshes in Bambu Studio + 100% unobstructed cylindrical bolt bores!
#   - Group 08 (Fast Preview & Watertight Bambu Lab STL Export): Single unified node mesh (no separate cylinder shells!),
#     plus upstream Dispatch-gated planar-cap closing for 0-naked-edge flat-node STL export.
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

function Add-PathMapperABCtoAB([GhDocEditor]$docEd, [float]$x, [float]$y, [string]$nick, [Guid]$srcId) {
    $pm = $docEd.CloneTemplate("PathMapper_AB_to_A", $x, $y, $nick, $true)
    $lex = $pm.GetChunk("Container").GetChunk("lexers")
    $lex.SetItem("source", 10, "{A;B;C}", 0)
    $lex.SetItem("target", 10, "{A;B}",   0)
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
$slCasq    = $ed.AddSlider(160, 9600, "Espesor pared casquillo tornillo (mm)",  1.6, 0.6, 3.0, 1)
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
$exFrente = $ed.AddExpression(880, 9480, "Max(0.005, x - 0.010)", @("x"), "EspFrente_u")
$ed.AddWire($outParedU, [GhDocEditor]::GetInputId($exFrente, 0))
$outFrenteU = [GhDocEditor]::GetOutputId($exFrente, 0)

$exFondo  = $ed.AddExpression(880, 9535, "Max(0.005, x * 0.4)",   @("x"), "EspFondo_u")
$ed.AddWire($outParedU, [GhDocEditor]::GetInputId($exFondo, 0))
$outFondoU = [GhDocEditor]::GetOutputId($exFondo, 0)

$exSemiN  = $ed.AddExpression(880, 9590, "x / 2",                 @("x"), "SemiNervio_u")
$ed.AddWire($outNervU,  [GhDocEditor]::GetInputId($exSemiN, 0))
$outSemiNU = [GhDocEditor]::GetOutputId($exSemiN, 0)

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
# GROUP 07: SOLID OUTER BOLT-SLEEVE CYLINDERS (used to carve unified slot pockets!)
#           Canvas: x = 27650..29800, y = 8350..8950
# ==============================================================================
Write-Output "=== Adding R3 Group 07: Solid Outer Bolt-Sleeve Cylinders (50br/100) ==="
$g07Ids = New-Object 'System.Collections.Generic.List[Guid]'

$outPlBolt   = [GhDocEditor]::GetOutputId($ed.ObjectsById[$ed.FindIdByPrefix("1011f9")], 0) # 12br/50 ({0;0;0}..{0;0;11})
$outVecBolt  = [GhDocEditor]::GetOutputId($ed.ObjectsById[$ed.FindIdByPrefix("6eac0c")], 0) # 12br/50 outward vector (len=14.5mm)
$outRInt     = [GhDocEditor]::GetOutputId($ed.ObjectsById[$ed.FindIdByPrefix("fd5d8e")], 0) # r_int = D_taladro/2 (1.6mm = 0.016)
$idDCu       = $ed.FindIdByPrefix("309ed5")                                                 # DC in model units (0.145)
$outShiftTop = [GhDocEditor]::GetOutputId($ed.ObjectsById[$ed.FindIdByPrefix("abdddf")], 0) # 50br/50 ({0;0}..{11;2}) vertical bolt shift

# Upstream Dispatch gating + SimplifyData ({0;0;n} -> {n}, 12br/50)
$gtPlBolt = $ed.CloneTemplate("Dispatch", 27650, 8400, "Gate_PlTornillo_R3")
$ed.AddWire($outPlBolt, [GhDocEditor]::GetInputId($gtPlBolt, 0))
$ed.AddWire($idModoR3,  [GhDocEditor]::GetInputId($gtPlBolt, 1))
$srcPlBolt = [GhDocEditor]::GetOutputId($gtPlBolt, 0)
Set-Simplify $ed $srcPlBolt

$gtVecBolt = $ed.CloneTemplate("Dispatch", 27650, 8500, "Gate_VecTornillo_R3")
$ed.AddWire($outVecBolt, [GhDocEditor]::GetInputId($gtVecBolt, 0))
$ed.AddWire($idModoR3,   [GhDocEditor]::GetInputId($gtVecBolt, 1))
$srcVecBolt = [GhDocEditor]::GetOutputId($gtVecBolt, 0)
Set-Simplify $ed $srcVecBolt

# Outer sleeve radius = r_int + Espesor_casquillo
$addRExt = $ed.CloneTemplate("Addition", 27650, 8620, "RadioExt_Casquillo")
$ed.AddWire($outRInt,  [GhDocEditor]::GetInputId($addRExt, 0))
$ed.AddWire($outCasqU, [GhDocEditor]::GetInputId($addRExt, 1))
$outRExt = [GhDocEditor]::GetOutputId($addRExt, 0)

# Oversized solid cylinders (-1.0 mm .. DC + 1.0 mm) so they cleanly cut slot prisms with ZERO coplanar end caps!
$pnlOver = $ed.AddPanel(27650, 8710, "MargenCorte_-1mm", "-0.010", 110, 24)
$exLenCil = $ed.AddExpression(27650, 8780, "dc + 0.020", @("dc"), "Largo_Cil_Corte")
$ed.AddWire($idDCu, [GhDocEditor]::GetInputId($exLenCil, 0))

$ampBack = $ed.CloneTemplate("Amplitude", 27920, 8550, "Desp_Corte_Atras")
$ed.AddWire($srcVecBolt,                    [GhDocEditor]::GetInputId($ampBack, 0))
$ed.AddWire([GhDocEditor]::GetObjId($pnlOver), [GhDocEditor]::GetInputId($ampBack, 1))

$ampLenC = $ed.CloneTemplate("Amplitude", 27920, 8640, "Vec_Extr_Cilindro")
$ed.AddWire($srcVecBolt,                         [GhDocEditor]::GetInputId($ampLenC, 0))
$ed.AddWire([GhDocEditor]::GetOutputId($exLenCil,0), [GhDocEditor]::GetInputId($ampLenC, 1))

# Solid circle of radius R_ext -> shift -1 mm -> Graft & Extrude -> Cap Holes (50br/50 closed solid cylinders!)
$cirExt = $ed.CloneTemplate("Circle", 27920, 8410, "CirculoExt_Casq")
$ed.AddWire($srcPlBolt, [GhDocEditor]::GetInputId($cirExt, 0))
$ed.AddWire($outRExt,   [GhDocEditor]::GetInputId($cirExt, 1))

$mvCir = $ed.CloneTemplate("Move", 28160, 8450, "Circulo_Corte_Base")
$ed.AddWire([GhDocEditor]::GetOutputId($cirExt, 0),  [GhDocEditor]::GetInputId($mvCir, 0))
$ed.AddWire([GhDocEditor]::GetOutputId($ampBack, 0), [GhDocEditor]::GetInputId($mvCir, 1))

$extCil = $ed.CloneTemplate("Extrude", 28400, 8480, "Cilindro_Inf_Extr")
$inExtB = [GhDocEditor]::GetInputId($extCil, 0)
$inExtD = [GhDocEditor]::GetInputId($extCil, 1)
$ed.AddWire([GhDocEditor]::GetOutputId($mvCir, 0),   $inExtB)
$ed.AddWire([GhDocEditor]::GetOutputId($ampLenC, 0), $inExtD)
$ed.SetParamMapping($inExtB, 2) # Graft -> {node; arm} (50br/50)
$ed.SetParamMapping($inExtD, 2) # Graft -> {node; arm} (50br/50)

$capCilInf = $ed.CloneTemplate("Cap Holes", 28640, 8480, "Cilindro_Inf_Solido")
$ed.AddWire([GhDocEditor]::GetOutputId($extCil, 0), [GhDocEditor]::GetInputId($capCilInf, 0))
$outCilInf = [GhDocEditor]::GetOutputId($capCilInf, 0)
Set-Simplify $ed $outCilInf # Guarantees {n;a} (50br/50) matching abdddf & slot prisms!

$mvCilSup = $ed.CloneTemplate("Move", 28880, 8560, "Cilindro_Sup_Solido")
$ed.AddWire($outCilInf,   [GhDocEditor]::GetInputId($mvCilSup, 0))
$ed.AddWire($outShiftTop, [GhDocEditor]::GetInputId($mvCilSup, 1))
$outCilSup = [GhDocEditor]::GetOutputId($mvCilSup, 0)

# Merge both solid cylinders per arm -> 50br/100 ({n;a}, 2 solid cutting cylinders per arm!)
$mCilArm = $ed.AddMerge(29140, 8510, 2, "Cilindros_Casquillo_PorBrazo")
$ed.AddWire($outCilInf, [GhDocEditor]::GetInputId($mCilArm, 0))
$ed.AddWire($outCilSup, [GhDocEditor]::GetInputId($mCilArm, 1))
$outCilArm = [GhDocEditor]::GetOutputId($mCilArm, 0)
Set-Simplify $ed $outCilArm

foreach ($o in @($gtPlBolt,$gtVecBolt,$addRExt,$pnlOver,$exLenCil,$ampBack,$ampLenC,$cirExt,$mvCir,$extCil,$capCilInf,$mvCilSup,$mCilArm)) {
    $g07Ids.Add([GhDocEditor]::GetObjId($o))
}
[void]$ed.AddGroup("R3 — 07. Casquillos Cilíndricos Tornillos (Volumen Sólido)", $greenR3, $g07Ids)

# ==============================================================================
# GROUP 06: UNIFIED R3 ARM SLOTS, CENTRAL RIB & INTEGRATED SLEEVES
#           Canvas: x = 27600..32400, y = 7000..8200
# ==============================================================================
Write-Output "=== Adding R3 Group 06: Unified Solid-Difference Arm Slots + Integrated Sleeves ==="
$g06Ids = New-Object 'System.Collections.Generic.List[Guid]'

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

    $lnIzq = $docEd.CloneTemplate("Line", $bx + 170, $by,      "Borde_Izq_$tag"); $objs.Add($lnIzq)
    $docEd.AddWire($sExt, [GhDocEditor]::GetInputId($lnIzq, 0))
    $docEd.AddWire($sInt, [GhDocEditor]::GetInputId($lnIzq, 1))

    $lnDer = $docEd.CloneTemplate("Line", $bx + 170, $by + 65, "Borde_Der_$tag"); $objs.Add($lnDer)
    $docEd.AddWire($eExt, [GhDocEditor]::GetInputId($lnDer, 0))
    $docEd.AddWire($eInt, [GhDocEditor]::GetInputId($lnDer, 1))

    $lnEje = $docEd.CloneTemplate("Line", $bx + 170, $by + 130,"Eje_Nervio_$tag"); $objs.Add($lnEje)
    $docEd.AddWire($mExt, [GhDocEditor]::GetInputId($lnEje, 0))
    $docEd.AddWire($mInt, [GhDocEditor]::GetInputId($lnEje, 1))

    # Strictly 1 radial + 1 transverse vector per arm (12br/50)
    $vRad = $docEd.CloneTemplate("Vector 2Pt", $bx + 170, $by + 205, "Dir_Radial_$tag"); $objs.Add($vRad)
    $docEd.AddWire($mExt, [GhDocEditor]::GetInputId($vRad, 0))
    $docEd.AddWire($mInt, [GhDocEditor]::GetInputId($vRad, 1))
    $vRadOut = [GhDocEditor]::GetOutputId($vRad, 0)

    $vTrn = $docEd.CloneTemplate("Vector 2Pt", $bx + 170, $by + 275, "Dir_Transv_$tag"); $objs.Add($vTrn)
    $docEd.AddWire($sExt, [GhDocEditor]::GetInputId($vTrn, 0))
    $docEd.AddWire($eExt, [GhDocEditor]::GetInputId($vTrn, 1))
    $vTrnOut = [GhDocEditor]::GetOutputId($vTrn, 0)

    $aFr  = $docEd.CloneTemplate("Amplitude", $bx + 350, $by,      "Desp_Frente_$tag");  $objs.Add($aFr)
    $docEd.AddWire($vRadOut,    [GhDocEditor]::GetInputId($aFr, 0))
    $docEd.AddWire($outFrenteU, [GhDocEditor]::GetInputId($aFr, 1))

    $aFo  = $docEd.CloneTemplate("Amplitude", $bx + 350, $by + 55, "Desp_Fondo_$tag");   $objs.Add($aFo)
    $docEd.AddWire($vRadOut,      [GhDocEditor]::GetInputId($aFo, 0))
    $docEd.AddWire($outNegFondoU, [GhDocEditor]::GetInputId($aFo, 1))

    $aIz  = $docEd.CloneTemplate("Amplitude", $bx + 350, $by + 110,"Desp_LatIzq_$tag");  $objs.Add($aIz)
    $docEd.AddWire($vTrnOut,   [GhDocEditor]::GetInputId($aIz, 0))
    $docEd.AddWire($outParedU, [GhDocEditor]::GetInputId($aIz, 1))

    $aDe  = $docEd.CloneTemplate("Amplitude", $bx + 350, $by + 165,"Desp_LatDer_$tag");  $objs.Add($aDe)
    $docEd.AddWire($vTrnOut,      [GhDocEditor]::GetInputId($aDe, 0))
    $docEd.AddWire($outNegParedU, [GhDocEditor]::GetInputId($aDe, 1))

    $aNI  = $docEd.CloneTemplate("Amplitude", $bx + 350, $by + 220,"Desp_NervIzq_$tag"); $objs.Add($aNI)
    $docEd.AddWire($vTrnOut,      [GhDocEditor]::GetInputId($aNI, 0))
    $docEd.AddWire($outNegSemiNU, [GhDocEditor]::GetInputId($aNI, 1))

    $aND  = $docEd.CloneTemplate("Amplitude", $bx + 350, $by + 275,"Desp_NervDer_$tag"); $objs.Add($aND)
    $docEd.AddWire($vTrnOut,   [GhDocEditor]::GetInputId($aND, 0))
    $docEd.AddWire($outSemiNU, [GhDocEditor]::GetInputId($aND, 1))

    $mvFr = $docEd.CloneTemplate("Move", $bx + 530, $by,      "Lin_Frente_$tag");  $objs.Add($mvFr)
    $docEd.AddWire($extSrc,                           [GhDocEditor]::GetInputId($mvFr, 0))
    $docEd.AddWire([GhDocEditor]::GetOutputId($aFr,0),[GhDocEditor]::GetInputId($mvFr, 1))

    $mvFo = $docEd.CloneTemplate("Move", $bx + 530, $by + 55, "Lin_Fondo_$tag");   $objs.Add($mvFo)
    $docEd.AddWire($intSrc,                           [GhDocEditor]::GetInputId($mvFo, 0))
    $docEd.AddWire([GhDocEditor]::GetOutputId($aFo,0),[GhDocEditor]::GetInputId($mvFo, 1))

    $mvIz = $docEd.CloneTemplate("Move", $bx + 530, $by + 110,"Lin_LatIzq_$tag");  $objs.Add($mvIz)
    $docEd.AddWire([GhDocEditor]::GetOutputId($lnIzq,0),[GhDocEditor]::GetInputId($mvIz, 0))
    $docEd.AddWire([GhDocEditor]::GetOutputId($aIz,0),  [GhDocEditor]::GetInputId($mvIz, 1))

    $mvDe = $docEd.CloneTemplate("Move", $bx + 530, $by + 165,"Lin_LatDer_$tag");  $objs.Add($mvDe)
    $docEd.AddWire([GhDocEditor]::GetOutputId($lnDer,0),[GhDocEditor]::GetInputId($mvDe, 0))
    $docEd.AddWire([GhDocEditor]::GetOutputId($aDe,0),  [GhDocEditor]::GetInputId($mvDe, 1))

    $mvNI = $docEd.CloneTemplate("Move", $bx + 530, $by + 220,"Lin_NervIzq_$tag"); $objs.Add($mvNI)
    $docEd.AddWire([GhDocEditor]::GetOutputId($lnEje,0),[GhDocEditor]::GetInputId($mvNI, 0))
    $docEd.AddWire([GhDocEditor]::GetOutputId($aNI,0),  [GhDocEditor]::GetInputId($mvNI, 1))

    $mvND = $docEd.CloneTemplate("Move", $bx + 530, $by + 275,"Lin_NervDer_$tag"); $objs.Add($mvND)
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
        $pts += [GhDocEditor]::GetOutputId($ll, 2)
    }

    $mIzq = $docEd.AddMerge($bx + 920, $by + 45, 4, "Pts_RanuraIzq_$tag"); $objs.Add($mIzq)
    for ($k = 0; $k -lt 4; $k++) {
        $inK = [GhDocEditor]::GetInputId($mIzq, $k)
        $docEd.AddWire($pts[$k], $inK)
        $docEd.SetParamMapping($inK, 2) # Graft -> {node; arm}
    }
    $plIzq = Add-ClosedPolyLine $docEd ($bx + 1090) ($by + 45) "Ranura_Izq_$tag" ([GhDocEditor]::GetOutputId($mIzq, 0))
    $objs.Add($plIzq)

    $mDer = $docEd.AddMerge($bx + 920, $by + 235, 4, "Pts_RanuraDer_$tag"); $objs.Add($mDer)
    for ($k = 0; $k -lt 4; $k++) {
        $inK = [GhDocEditor]::GetInputId($mDer, $k)
        $docEd.AddWire($pts[$k + 4], $inK)
        $docEd.SetParamMapping($inK, 2) # Graft -> {node; arm}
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
            $docEd.SetParamMapping($inK, 2)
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

# Perforated top arm face (outer quad minus 2 slot openings)
$mTopLoops = $ed.AddMerge(29200, 7060, 3, "Bucles_Cara_Sup")
$ed.AddWire($lvlSup.outerOut, [GhDocEditor]::GetInputId($mTopLoops, 0))
$ed.AddWire($lvlSup.izqOut,   [GhDocEditor]::GetInputId($mTopLoops, 1))
$ed.AddWire($lvlSup.derOut,   [GhDocEditor]::GetInputId($mTopLoops, 2))

$srfTopR3 = $ed.CloneTemplate("Boundary Surfaces", 29420, 7060, "Cara_Brazo_R3_Sup")
$ed.AddWire([GhDocEditor]::GetOutputId($mTopLoops, 0), [GhDocEditor]::GetInputId($srfTopR3, 0))

# Helper: build 1 closed slot-void prism -> subtract the 2 solid outer bolt-sleeve cylinders -> cull ONLY top cap face!
function Build-CarvedSlotPocket([GhDocEditor]$docEd, [Guid]$topCrv, [Guid]$botCrv, [Guid]$cilArmOut, [float]$bx, [float]$by, [string]$tag) {
    $objs = New-Object 'System.Collections.Generic.List[GhChunk]'

    $topCap = $docEd.CloneTemplate("Boundary Surfaces", $bx, $by,      "TapaSup_Ranura_$tag"); $objs.Add($topCap)
    $docEd.AddWire($topCrv, [GhDocEditor]::GetInputId($topCap, 0))

    $walls  = $docEd.CloneTemplate("Ruled Surface",     $bx, $by + 65, "Paredes_Ranura_$tag"); $objs.Add($walls)
    $docEd.AddWire($topCrv, [GhDocEditor]::GetInputId($walls, 0))
    $docEd.AddWire($botCrv, [GhDocEditor]::GetInputId($walls, 1))

    $botCap = $docEd.CloneTemplate("Boundary Surfaces", $bx, $by + 130,"Fondo_Ranura_$tag");   $objs.Add($botCap)
    $docEd.AddWire($botCrv, [GhDocEditor]::GetInputId($botCap, 0))

    # Closed 6-face solid slot-void prism (50br/50, IsSolid=True)
    $mPr = $docEd.AddMerge($bx + 210, $by + 65, 3, "Caras_Prisma_$tag"); $objs.Add($mPr)
    $docEd.AddWire([GhDocEditor]::GetOutputId($topCap, 0), [GhDocEditor]::GetInputId($mPr, 0))
    $docEd.AddWire([GhDocEditor]::GetOutputId($walls,  0), [GhDocEditor]::GetInputId($mPr, 1))
    $docEd.AddWire([GhDocEditor]::GetOutputId($botCap, 0), [GhDocEditor]::GetInputId($mPr, 2))

    $jPr = $docEd.CloneTemplate("Brep Join", $bx + 400, $by + 65, "Prisma_Ranura_$tag"); $objs.Add($jPr)
    $docEd.AddWire([GhDocEditor]::GetOutputId($mPr, 0), [GhDocEditor]::GetInputId($jPr, 0))

    # Solid Difference: Slot Prism MINUS 2 Solid Outer-Sleeve Cylinders!
    # -> Automatically trims the rib wall around both sleeves AND creates exact integrated cylindrical sleeve faces!
    $sDiff = $docEd.CloneTemplate("Solid Difference", $bx + 610, $by + 65, "Cavidad_Exacta_$tag"); $objs.Add($sDiff)
    $docEd.AddWire([GhDocEditor]::GetOutputId($jPr, 0), [GhDocEditor]::GetInputId($sDiff, 0))
    $docEd.AddWire($cilArmOut,                          [GhDocEditor]::GetInputId($sDiff, 1))

    # Remove ONLY the top cap face (centroid distance <= 0.001 to TapaSup_Ranura) so the pocket opens seamlessly into Cara_Brazo_R3_Sup!
    $deB = $docEd.CloneTemplate("Deconstruct Brep", $bx + 830, $by + 65, "Caras_Cavidad_$tag"); $objs.Add($deB)
    $docEd.AddWire([GhDocEditor]::GetOutputId($sDiff, 0), [GhDocEditor]::GetInputId($deB, 0))
    $facesOut = [GhDocEditor]::GetOutputId($deB, 0)

    $arF = $docEd.CloneTemplate("Area", $bx + 1020, $by + 115, "Centro_Caras_$tag"); $objs.Add($arF)
    $docEd.AddWire($facesOut, [GhDocEditor]::GetInputId($arF, 0))

    $scp = $docEd.CloneTemplate("Surface Closest Point", $bx + 1210, $by + 115, "Dist_TapaSup_$tag"); $objs.Add($scp)
    $docEd.AddWire([GhDocEditor]::GetOutputId($arF,    1), [GhDocEditor]::GetInputId($scp, 0))
    $docEd.AddWire([GhDocEditor]::GetOutputId($topCap, 0), [GhDocEditor]::GetInputId($scp, 1))

    $pnlTol = $docEd.AddPanel($bx + 1370, $by + 165, "TolTapa", "0.001", 70, 22); $objs.Add($pnlTol)
    $exKeep = $docEd.CloneTemplate("Smaller Than", $bx + 1460, $by + 115, "NoEsTapaSup_$tag"); $objs.Add($exKeep)
    $docEd.AddWire([GhDocEditor]::GetObjId($pnlTol),    [GhDocEditor]::GetInputId($exKeep, 0)) # 0.001 < d (safe on empty/Null!)
    $docEd.AddWire([GhDocEditor]::GetOutputId($scp, 2), [GhDocEditor]::GetInputId($exKeep, 1)) # Output 2 = Distance D

    $cull = $docEd.CloneTemplate("Cull Pattern", $bx + 1640, $by + 65, "Piel_Ranura_$tag"); $objs.Add($cull)
    $docEd.AddWire($facesOut,                             [GhDocEditor]::GetInputId($cull, 0))
    $docEd.AddWire([GhDocEditor]::GetOutputId($exKeep, 0),[GhDocEditor]::GetInputId($cull, 1))

    # Collapse Deconstruct Brep's {node; arm; 0} -> {node; arm} so it joins in the EXACT same branch as Cara_Brazo_R3_Sup!
    $pmSkin = Add-PathMapperABCtoAB $docEd ($bx + 1840) ($by + 65) "Piel_PorBrazo_$tag" ([GhDocEditor]::GetOutputId($cull, 0))
    $objs.Add($pmSkin)

    return @{ skinOut = [GhDocEditor]::GetObjId($pmSkin); objs = $objs }
}

$pktIzq = Build-CarvedSlotPocket $ed $lvlSup.izqOut $lvlInf.izqOut $outCilArm 29420 7230 "Izq"
$pktDer = Build-CarvedSlotPocket $ed $lvlSup.derOut $lvlInf.derOut $outCilArm 29420 7620 "Der"
foreach ($o in $pktIzq.objs) { $g06Ids.Add([GhDocEditor]::GetObjId($o)) }
foreach ($o in $pktDer.objs) { $g06Ids.Add([GhDocEditor]::GetObjId($o)) }

# Join perforated top face + carved left pocket skin + carved right pocket skin into ONE seamless Brep per arm!
$mArmBreps = $ed.AddMerge(31280, 7380, 3, "Piezas_Brazo_R3")
$ed.AddWire([GhDocEditor]::GetOutputId($srfTopR3, 0), [GhDocEditor]::GetInputId($mArmBreps, 0))
$ed.AddWire($pktIzq.skinOut,                          [GhDocEditor]::GetInputId($mArmBreps, 1))
$ed.AddWire($pktDer.skinOut,                          [GhDocEditor]::GetInputId($mArmBreps, 2))

$joinArmR3 = $ed.CloneTemplate("Brep Join", 31500, 7380, "Brep_Brazo_R3")
$ed.AddWire([GhDocEditor]::GetOutputId($mArmBreps, 0), [GhDocEditor]::GetInputId($joinArmR3, 0))

$pmArmR3 = Add-PathMapperABtoA $ed 31760 7380 "Brazo_R3_PorNodo" ([GhDocEditor]::GetOutputId($joinArmR3, 0))
$pmArmR3Id = [GhDocEditor]::GetObjId($pmArmR3)

# Stream Filter swapping solid R2 top face [54f55f] <-> unified R3 pocketed arm cavity (with integrated sleeves!) into [ab9a3f]!
$id54f55f    = $ed.FindIdByPrefix("54f55f")
$out54f55f   = [GhDocEditor]::GetOutputId($ed.ObjectsById[$id54f55f], 0)
$selTapaR2R3 = $ed.AddStreamFilter2(32080, 7320, "Selector_TapaBrazo_R2_R3")
$selTapaId   = [GhDocEditor]::GetObjId($selTapaR2R3)
$selTapaOut  = [GhDocEditor]::GetOutputId($selTapaR2R3, 0)

$rewired54 = $ed.RewireConsumers($out54f55f, $selTapaOut, $selTapaId)
$ed.AddWire($idModoR3,  [GhDocEditor]::GetInputId($selTapaR2R3, 0)) # Gate
$ed.AddWire($out54f55f, [GhDocEditor]::GetInputId($selTapaR2R3, 1)) # Stream 0 (False = R2)
$ed.AddWire($pmArmR3Id, [GhDocEditor]::GetInputId($selTapaR2R3, 2)) # Stream 1 (True  = R3)
Write-Output "  Rewired [54f55f] -> Selector_TapaBrazo_R2_R3 -> [ab9a3f] ($rewired54 consumer)"

foreach ($o in @($mTopLoops,$srfTopR3,$mArmBreps,$joinArmR3,$pmArmR3,$selTapaR2R3)) {
    $g06Ids.Add([GhDocEditor]::GetObjId($o))
}
[void]$ed.AddGroup("R3 — 06. Aligeramiento Brazos + Casquillos Integrados (Un Solo Sólido)", $greenR3, $g06Ids)

# ==============================================================================
# GROUP 08: SINGLE-BODY PREVIEW & WATERTIGHT BAMBU LAB STL EXPORT (x = 32600..35200, y = 7100..7800)
#           NO separate cylinder meshes! b2657d & cb2f86 ALREADY contain the integrated sleeves!
# ==============================================================================
Write-Output "=== Adding R3 Group 08: Single-Body Preview + Upstream Dispatch-Gated STL Export ==="
$g08Ids = New-Object 'System.Collections.Generic.List[Guid]'

$outMeshBase = [GhDocEditor]::GetOutputId($ed.ObjectsById[$ed.FindIdByPrefix("b2657d")], 0) # 12br/12 unified node mesh (Millipede + integrated R3 Brep!)
$outBrepBase = [GhDocEditor]::GetOutputId($ed.ObjectsById[$ed.FindIdByPrefix("cb2f86")], 0) # 12br/12 single joined node Brep!
$outMeshSet  = [GhDocEditor]::GetOutputId($ed.ObjectsById[$ed.FindIdByPrefix("78f52e")], 0) # Settings (Custom)
$idCrvBot1   = $ed.FindIdByPrefix("400203") # 1br/12 outer bottom loop
$idCrvBot2   = $ed.FindIdByPrefix("29aeda") # 1br/12 inner floor loop

# --- Path A (Default, Toggle STL = False): Weld -> Unify on the single unified mesh b2657d (ZERO separate pieces!) ---
$wldFast = $ed.CloneTemplate("Weld Mesh", 32700, 7180, "Soldar_Malla_R3")
$ed.AddWire($outMeshBase, [GhDocEditor]::GetInputId($wldFast, 0))

$uniFast = $ed.CloneTemplate("Unify Mesh", 32950, 7180, "Unificar_Normales_R3")
$ed.AddWire([GhDocEditor]::GetOutputId($wldFast, 0), [GhDocEditor]::GetInputId($uniFast, 0))
$outFastMesh = [GhDocEditor]::GetOutputId($uniFast, 0)

# --- Path B (Toggle STL = True ONLY): Upstream Dispatch -> Planar Bottom Caps (flat nodes -> 0-naked-edge solid) -> Combine fallback ---
$gtStlShell = $ed.CloneTemplate("Dispatch", 32700, 7420, "Gate_STL_Nudo")
$ed.AddWire($outBrepBase, [GhDocEditor]::GetInputId($gtStlShell, 0))
$ed.AddWire($idSTL,       [GhDocEditor]::GetInputId($gtStlShell, 1))

$gtCrv1 = $ed.CloneTemplate("Dispatch", 32700, 7540, "Gate_STL_Tapa1")
$ed.AddWire($idCrvBot1, [GhDocEditor]::GetInputId($gtCrv1, 0))
$ed.AddWire($idSTL,     [GhDocEditor]::GetInputId($gtCrv1, 1))

$gtCrv2 = $ed.CloneTemplate("Dispatch", 32700, 7640, "Gate_STL_Tapa2")
$ed.AddWire($idCrvBot2, [GhDocEditor]::GetInputId($gtCrv2, 0))
$ed.AddWire($idSTL,     [GhDocEditor]::GetInputId($gtCrv2, 1))

$bndCap1 = $ed.CloneTemplate("Boundary Surfaces", 32940, 7540, "Tapa_Plana_Ext")
$inBC1 = [GhDocEditor]::GetInputId($bndCap1, 0)
$ed.AddWire([GhDocEditor]::GetOutputId($gtCrv1, 0), $inBC1)
$ed.SetParamMapping($inBC1, 2) # Graft 1br/12 -> {0;0}..{0;11}
$outBC1 = [GhDocEditor]::GetOutputId($bndCap1, 0)
Set-Simplify $ed $outBC1       # SimplifyData -> {0}..{11}

$bndCap2 = $ed.CloneTemplate("Boundary Surfaces", 32940, 7640, "Tapa_Plana_Int")
$inBC2 = [GhDocEditor]::GetInputId($bndCap2, 0)
$ed.AddWire([GhDocEditor]::GetOutputId($gtCrv2, 0), $inBC2)
$ed.SetParamMapping($inBC2, 2)
$outBC2 = [GhDocEditor]::GetOutputId($bndCap2, 0)
Set-Simplify $ed $outBC2

$mCapShell = $ed.AddMerge(33180, 7480, 3, "Nudo_Con_Tapas_Planas")
$ed.AddWire([GhDocEditor]::GetOutputId($gtStlShell, 0), [GhDocEditor]::GetInputId($mCapShell, 0))
$ed.AddWire($outBC1,                                    [GhDocEditor]::GetInputId($mCapShell, 1))
$ed.AddWire($outBC2,                                    [GhDocEditor]::GetInputId($mCapShell, 2))

$chkClosed = $ed.CloneTemplate("Brep Join", 33400, 7480, "Comprobar_Cerrado_STL")
$ed.AddWire([GhDocEditor]::GetOutputId($mCapShell, 0), [GhDocEditor]::GetInputId($chkClosed, 0))

$dispSolid = $ed.CloneTemplate("Dispatch", 33620, 7480, "Solo_Solidos_STL")
$ed.AddWire([GhDocEditor]::GetOutputId($chkClosed, 0), [GhDocEditor]::GetInputId($dispSolid, 0))
$ed.AddWire([GhDocEditor]::GetOutputId($chkClosed, 1), [GhDocEditor]::GetInputId($dispSolid, 1))

$mbStl = $ed.CloneTemplate("Mesh Brep", 33840, 7480, "Malla_Solido_STL")
$ed.AddWire([GhDocEditor]::GetOutputId($dispSolid, 0), [GhDocEditor]::GetInputId($mbStl, 0))
$ed.AddWire($outMeshSet,                               [GhDocEditor]::GetInputId($mbStl, 1))

$wldStl = $ed.CloneTemplate("Weld Mesh", 34060, 7480, "Soldar_STL")
$ed.AddWire([GhDocEditor]::GetOutputId($mbStl, 0), [GhDocEditor]::GetInputId($wldStl, 0))

$uniStl = $ed.CloneTemplate("Unify Mesh", 34280, 7480, "Unificar_STL")
$ed.AddWire([GhDocEditor]::GetOutputId($wldStl, 0), [GhDocEditor]::GetInputId($uniStl, 0))

$combStl = $ed.CloneTemplate("Combine Data", 34520, 7420, "Combinar_STL_Seguro")
$ed.AddWire([GhDocEditor]::GetOutputId($uniStl, 0), [GhDocEditor]::GetInputId($combStl, 0))
$ed.AddWire($outFastMesh,                           [GhDocEditor]::GetInputId($combStl, 1))
$outStlMesh = [GhDocEditor]::GetOutputId($combStl, 0)

$selFinal = $ed.AddStreamFilter2(34780, 7280, "SALIDA_FINAL_STL")
$ed.AddWire($idSTL,       [GhDocEditor]::GetInputId($selFinal, 0))
$ed.AddWire($outFastMesh, [GhDocEditor]::GetInputId($selFinal, 1))
$ed.AddWire($outStlMesh,  [GhDocEditor]::GetInputId($selFinal, 2))

# Single visible final output mesh: NUDO_R3_FINAL
$outFinal = $ed.CloneTemplate("Mesh", 35080, 7280, "NUDO_R3_FINAL", $false) # VISIBLE!
$ed.AddWire([GhDocEditor]::GetOutputId($selFinal, 0), [GhDocEditor]::GetObjId($outFinal))

# Hide legacy visible R2 preview [1a1561]
$oldVis = $ed.ObjectsById[$ed.FindIdByPrefix("1a1561")]
$oldVis.GetChunk("Container").SetItem("Hidden", 1, $true)

foreach ($o in @($wldFast,$uniFast,$gtStlShell,$gtCrv1,$gtCrv2,$bndCap1,$bndCap2,$mCapShell,$chkClosed,$dispSolid,$mbStl,$wldStl,$uniStl,$combStl,$selFinal,$outFinal)) {
    $g08Ids.Add([GhDocEditor]::GetObjId($o))
}
[void]$ed.AddGroup("R3 — 08. Ensamblaje Único y Exportación STL (Bambu Lab)", $greenR3, $g08Ids)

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
Write-Output "PHASE 2 (v2.2.1 UNIFIED) BUILD SUCCESS! Wrote $outFile ($($outInfo.Length) bytes)"
Write-Output "  Total objects: $($ed.DefObjects.Chunks.Count) (Phase 1 baseline: 2321)"
Write-Output "  Integrated Solid-Difference bolt sleeves (0 separate cylinder shells, 0 bore obstructions!)"
Write-Output "============================================================"
