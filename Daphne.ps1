<#
.SYNOPSIS
    Lanceur graphique Windows Forms (Thème Noir Profond - Sinden Lightgun Rouge) pour Daphne & Hypseus Singe.
    100 % portable, compatible compilation EXE (PS2EXE) - Sans dossier var ni Base64.
#>

[CmdletBinding()]
param (
    [string]$EmuPath = ".\hypseus.exe",
    [string]$XmlPath = "",
    [string]$FramefileDir = ".\framefile",
    [string]$SingeDir = ".\singe",
    [string]$XpadderExe = "..\..\Xpadder\Xpadder.exe",
    [string]$XpadderProfile = ".\etc\xpadder\daphne.xpadderprofile",
    [string]$ExtraArgs = "-fullscreen -opengl -noissues -blank_searches -prefer_samples -volume_nonvldp 5 -volume_vldp 20"
)

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()

$AppRoot = if (-not [string]::IsNullOrWhiteSpace($PSScriptRoot)) {
    $PSScriptRoot
} else {
    [System.IO.Path]::GetDirectoryName([System.Diagnostics.Process]::GetCurrentProcess().MainModule.FileName)
}

function Resolve-PortablePath {
    param ([string]$TargetPath)
    if ([string]::IsNullOrWhiteSpace($TargetPath)) { return "" }
    if ([System.IO.Path]::IsPathRooted($TargetPath)) {
        return [System.IO.Path]::GetFullPath($TargetPath)
    }
    return [System.IO.Path]::GetFullPath((Join-Path -Path $AppRoot -ChildPath $TargetPath))
}

function Test-IsFramefile {
    param ([string]$FilePath)
    try {
        $Lines = Get-Content -Path $FilePath -TotalCount 15 -ErrorAction Stop | Where-Object { -not [string]::IsNullOrWhiteSpace($_) }
        if ($Lines.Count -lt 2) { return $false }
        return (($Lines | Where-Object { $_ -match "^\s*\d+\s+.*\.(m2v|mpg|mpeg|ogg|mp4|avi|mkv|webm|dat)" }).Count -gt 0)
    }
    catch { return $false }
}

function Repair-SingeScripts {
    param ([string]$GameDir, [string]$BaseSingeDir)
    if (-not (Test-Path -Path $GameDir -PathType Container)) { return }

    $PortableBase = ($BaseSingeDir -replace '\\', '/').TrimEnd('/')
    $SingeFiles = Get-ChildItem -Path $GameDir -Recurse -File -Filter "*.singe" -ErrorAction SilentlyContinue

    foreach ($File in $SingeFiles) {
        $BakFile = "$($File.FullName).bak"
        $Content = if (Test-Path -Path $BakFile -PathType Leaf) {
            Get-Content -Path $BakFile -Raw -Encoding ASCII -ErrorAction SilentlyContinue
        } else {
            Get-Content -Path $File.FullName -Raw -Encoding ASCII -ErrorAction SilentlyContinue
        }
        if ([string]::IsNullOrEmpty($Content)) { continue }

        $Updated = $Content -replace '(?i)[a-z]:[/\\]Hyperspin[/\\]Games[/\\]Daphne[/\\]', "$PortableBase/"
        $Updated = $Updated -replace '(?i)[a-z]:[/\\][^"''\r\n]*?[/\\]singe[/\\]', "$PortableBase/"
        
        $CurrentDiskContent = Get-Content -Path $File.FullName -Raw -Encoding ASCII -ErrorAction SilentlyContinue
        if ($Updated -ne $CurrentDiskContent) {
            if (-not (Test-Path -Path $BakFile)) { Copy-Item -Path $File.FullName -Destination $BakFile -Force }
            Set-Content -Path $File.FullName -Value $Updated -Encoding ASCII -NoNewline -Force
        }
    }
}

$EtcDir             = Resolve-PortablePath ".\etc\hypseus"
$EtcXpadderDir      = Resolve-PortablePath ".\etc\xpadder"
$LogDir             = Resolve-PortablePath ".\logs"
$FullFramefileDir   = Resolve-PortablePath $FramefileDir
$FullSingeDir       = Resolve-PortablePath $SingeDir
$FullEmuPath        = Resolve-PortablePath $EmuPath
$FullXpadderExe     = Resolve-PortablePath $XpadderExe
$FullXpadderProfile = Resolve-PortablePath $XpadderProfile

foreach ($Dir in @($EtcDir, $EtcXpadderDir, $LogDir, $FullFramefileDir, $FullSingeDir)) {
    if (-not (Test-Path -Path $Dir -PathType Container)) {
        New-Item -Path $Dir -ItemType Directory -Force | Out-Null
    }
}

if (-not (Test-Path -Path $FullEmuPath -PathType Leaf)) {
    $AutoEmu = Get-ChildItem -Path $AppRoot -Recurse -File -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -in "hypseus.exe", "daphne.exe" } | Select-Object -First 1
    if ($AutoEmu) { $FullEmuPath = $AutoEmu.FullName }
}

$FullXmlPath = if (-not [string]::IsNullOrWhiteSpace($XmlPath)) { Resolve-PortablePath $XmlPath } else { "" }
if ([string]::IsNullOrWhiteSpace($FullXmlPath) -or -not (Test-Path -Path $FullXmlPath -PathType Leaf)) {
    $CandidateXmls = @(
        (Resolve-PortablePath ".\Daphne.xml"),
        (Resolve-PortablePath ".\Databases\Daphne\Daphne.xml"),
        (Resolve-PortablePath "..\..\Databases\Daphne\Daphne.xml"),
        (Resolve-PortablePath "..\..\..\Databases\Daphne\Daphne.xml"),
        (Resolve-PortablePath "..\..\..\HyperSpin\Databases\Daphne\Daphne.xml")
    )
    $FoundXml = $CandidateXmls | Where-Object { Test-Path -Path $_ -PathType Leaf } | Select-Object -First 1
    if ($FoundXml) {
        $FullXmlPath = $FoundXml
    } else {
        $FullXmlPath = Resolve-PortablePath ".\Daphne.xml"
        $DefaultXml = @"
<menu>
	<header><listname>Daphne</listname><lastlistupdate>01/01/2026</lastlistupdate></header>
	<game name="lair" index="true" image="d"><description>Dragon's Lair</description><year>1983</year><enabled>Yes</enabled></game>
	<game name="lair2" index="" image=""><description>Dragon's Lair II: Time Warp</description><year>1991</year><enabled>Yes</enabled></game>
	<game name="ace" index="true" image="s"><description>Space Ace</description><year>1984</year><enabled>Yes</enabled></game>
	<game name="astron" index="true" image="a"><description>Astron Belt</description><year>1983</year><enabled>Yes</enabled></game>
	<game name="badlands" index="true" image="b"><description>Badlands</description><year>1984</year><enabled>Yes</enabled></game>
	<game name="bega" index="" image=""><description>Bega's Battle</description><year>1983</year><enabled>Yes</enabled></game>
	<game name="cliff" index="true" image="c"><description>Cliff Hanger</description><year>1983</year><enabled>Yes</enabled></game>
	<game name="cobra" index="" image=""><description>Cobra Command</description><year>1984</year><enabled>Yes</enabled></game>
	<game name="esh" index="true" image="e"><description>Esh's Aurunmilla</description><year>1984</year><enabled>Yes</enabled></game>
	<game name="galaxy" index="true" image="g"><description>Galaxy Ranger</description><year>1983</year><enabled>Yes</enabled></game>
	<game name="gpworld" index="" image=""><description>GP World</description><year>1984</year><enabled>Yes</enabled></game>
	<game name="interstellar" index="true" image="i"><description>Interstellar</description><year>1983</year><enabled>Yes</enabled></game>
	<game name="mach3" index="true" image="m"><description>M.A.C.H. 3</description><year>1983</year><enabled>Yes</enabled></game>
	<game name="roadblaster" index="true" image="r"><description>Road Blaster</description><year>1985</year><enabled>Yes</enabled></game>
	<game name="sdq" index="" image=""><description>Super Don Quix-ote</description><year>1984</year><enabled>Yes</enabled></game>
	<game name="starblazer" index="" image=""><description>Star Blazer</description><year>1983</year><enabled>Yes</enabled></game>
	<game name="tq" index="true" image="t"><description>Thayer's Quest</description><year>1984</year><enabled>Yes</enabled></game>
	<game name="uvt" index="true" image="u"><description>Us vs Them</description><year>1984</year><enabled>Yes</enabled></game>
</menu>
"@
        Set-Content -Path $FullXmlPath -Value $DefaultXml -Encoding UTF8 -Force
    }
}

function Get-GamesCatalog {
    [xml]$XmlData = Get-Content -Path $FullXmlPath -Encoding UTF8
    $Games = @($XmlData.menu.game | Where-Object { $_.enabled -eq "Yes" })

    $AllDaphneTxt  = @(Get-ChildItem -Path $FullFramefileDir -Recurse -File -Filter "*.txt" -ErrorAction SilentlyContinue | Where-Object { Test-IsFramefile -FilePath $_.FullName })
    $AllSingeFiles = @(Get-ChildItem -Path $FullSingeDir -Recurse -File -Filter "*.singe" -ErrorAction SilentlyContinue)
    $AllSingeTxt   = @(Get-ChildItem -Path $FullSingeDir -Recurse -File -Filter "*.txt" -ErrorAction SilentlyContinue | Where-Object { Test-IsFramefile -FilePath $_.FullName })

    $Catalog = @()
    foreach ($G in $Games) {
        $ShortName = $G.name

        $FoundSinge = $AllSingeFiles | Where-Object { $_.BaseName -eq $ShortName -or $_.Directory.Name -eq $ShortName } | Select-Object -First 1
        $FoundSingeFrame = if ($FoundSinge) {
            $AllSingeTxt | Where-Object { $_.BaseName -eq $ShortName -or $_.DirectoryName -eq $FoundSinge.DirectoryName } | Select-Object -First 1
        } else { $null }

        $FoundDaphneTxt = $AllDaphneTxt | Where-Object { $_.BaseName -eq $ShortName } | Select-Object -First 1

        $StatusTag = "[MANQUANT]"
        $EngineMode = "DAPHNE"
        $FramePath = ""
        $SingePath = ""

        if ($FoundSinge -and $FoundSingeFrame) {
            $StatusTag  = "[OK - SINGE]"
            $EngineMode = "SINGE"
            $FramePath  = $FoundSingeFrame.FullName
            $SingePath  = $FoundSinge.FullName
        }
        elseif ($FoundDaphneTxt) {
            $StatusTag  = "[OK - VLDP]"
            $EngineMode = "DAPHNE"
            $FramePath  = $FoundDaphneTxt.FullName
        }

        $Catalog += [PSCustomObject]@{
            Display    = ("{0,-34} ({1})  {2}" -f $G.description, $G.year, $StatusTag)
            ShortName  = $ShortName
            EngineMode = $EngineMode
            Status     = $StatusTag
            FilePath   = $FramePath
            SingePath  = $SingePath
        }
    }
    return $Catalog
}
# Palette Noir Profond & Sinden Rouge
$ColorBgMain   = [System.Drawing.Color]::FromArgb(8, 8, 10)
$ColorBgPanel  = [System.Drawing.Color]::FromArgb(16, 16, 20)
$ColorHeader   = [System.Drawing.Color]::FromArgb(14, 14, 18)
$ColorSinden   = [System.Drawing.Color]::FromArgb(225, 32, 42)
$ColorAccent   = [System.Drawing.Color]::FromArgb(235, 55, 65)
$ColorText     = [System.Drawing.Color]::FromArgb(235, 238, 242)
$ColorLogBg    = [System.Drawing.Color]::FromArgb(5, 5, 7)

$FontTitle     = New-Object System.Drawing.Font("Consolas", 13, [System.Drawing.FontStyle]::Bold)
$FontMono      = New-Object System.Drawing.Font("Consolas", 9.5)
$FontUi        = New-Object System.Drawing.Font("Segoe UI", 9.5)
$FontUiBold    = New-Object System.Drawing.Font("Segoe UI", 9.5, [System.Drawing.FontStyle]::Bold)

# Generation vectorielle de l'icone et du logo Sinden Lightgun Rouge (0 Base64)
function New-SindenRedBitmap {
    param([int]$Width = 48, [int]$Height = 32)
    $Bmp = New-Object System.Drawing.Bitmap($Width, $Height)
    $G = [System.Drawing.Graphics]::FromImage($Bmp)
    $G.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $G.Clear([System.Drawing.Color]::Transparent)

    $BrushRed   = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(225, 32, 42))
    $BrushDark  = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(30, 32, 38))
    $BrushBlack = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(12, 12, 14))
    $PenBarrel  = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(255, 90, 95), 1)

    # Canon rouge Sinden + mire avant
    $G.FillRectangle($BrushRed, 6, 6, 36, 8)
    $G.DrawLine($PenBarrel, 7, 7, 41, 7)
    $G.FillRectangle($BrushDark, 38, 4, 3, 2)

    # Camera IR noire sous le canon
    $G.FillRectangle($BrushBlack, 28, 14, 10, 4)

    # Crosse inclinee rouge + plaquette noire
    $GripPoints = @(
        (New-Object System.Drawing.Point(8, 14)),
        (New-Object System.Drawing.Point(18, 14)),
        (New-Object System.Drawing.Point(14, 29)),
        (New-Object System.Drawing.Point(4, 29))
    )
    $G.FillPolygon($BrushRed, $GripPoints)

    $InsetPoints = @(
        (New-Object System.Drawing.Point(10, 16)),
        (New-Object System.Drawing.Point(15, 16)),
        (New-Object System.Drawing.Point(12, 26)),
        (New-Object System.Drawing.Point(7, 26))
    )
    $G.FillPolygon($BrushDark, $InsetPoints)

    # Pontet et detente
    $PenGuard = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(180, 25, 32), 1.5)
    $G.DrawArc($PenGuard, 15, 12, 10, 9, 0, 180)

    $G.Dispose()
    return $Bmp
}

$SindenBmp = New-SindenRedBitmap -Width 48 -Height 32

$Form = New-Object System.Windows.Forms.Form
$Form.Text = "Daphne & Hypseus Singe - Sinden Lightgun"
$Form.Size = New-Object System.Drawing.Size(880, 665)
$Form.StartPosition = "CenterScreen"
$Form.FormBorderStyle = "FixedDialog"
$Form.MaximizeBox = $false
$Form.BackColor = $ColorBgMain
$Form.ForeColor = $ColorText
$Form.Icon = [System.Drawing.Icon]::FromHandle($SindenBmp.GetHicon())

# Bandeau En-tete avec filet rouge Sinden
$HeaderPanel = New-Object System.Windows.Forms.Panel
$HeaderPanel.Location = New-Object System.Drawing.Point(0, 0)
$HeaderPanel.Size = New-Object System.Drawing.Size(880, 52)
$HeaderPanel.BackColor = $ColorHeader

$HeaderLine = New-Object System.Windows.Forms.Panel
$HeaderLine.Location = New-Object System.Drawing.Point(0, 50)
$HeaderLine.Size = New-Object System.Drawing.Size(880, 2)
$HeaderLine.BackColor = $ColorSinden
$HeaderPanel.Controls.Add($HeaderLine)

$PicLogo = New-Object System.Windows.Forms.PictureBox
$PicLogo.Location = New-Object System.Drawing.Point(16, 10)
$PicLogo.Size = New-Object System.Drawing.Size(48, 32)
$PicLogo.Image = $SindenBmp
$PicLogo.BackColor = [System.Drawing.Color]::Transparent
$HeaderPanel.Controls.Add($PicLogo)

$LblHeader = New-Object System.Windows.Forms.Label
$LblHeader.Text = "DAPHNE LASERDISC ARCADE // SINDEN LIGHTGUN"
$LblHeader.Font = $FontTitle
$LblHeader.ForeColor = [System.Drawing.Color]::White
$LblHeader.AutoSize = $false
$LblHeader.Location = New-Object System.Drawing.Point(74, 0)
$LblHeader.Size = New-Object System.Drawing.Size(790, 50)
$LblHeader.TextAlign = "MiddleLeft"
$HeaderPanel.Controls.Add($LblHeader)
$Form.Controls.Add($HeaderPanel)

# Liste des jeux (Gauche)
$LblGames = New-Object System.Windows.Forms.Label
$LblGames.Text = "CATALOGUE DES JEUX DAPHNE / SINGE"
$LblGames.Font = $FontUiBold
$LblGames.ForeColor = $ColorAccent
$LblGames.Location = New-Object System.Drawing.Point(16, 65)
$LblGames.Size = New-Object System.Drawing.Size(480, 20)
$Form.Controls.Add($LblGames)

$ListGames = New-Object System.Windows.Forms.ListBox
$ListGames.Location = New-Object System.Drawing.Point(16, 88)
$ListGames.Size = New-Object System.Drawing.Size(490, 235)
$ListGames.BackColor = $ColorBgPanel
$ListGames.ForeColor = $ColorText
$ListGames.Font = $FontMono
$ListGames.BorderStyle = "FixedSingle"
$Form.Controls.Add($ListGames)

# Panneau Controle & Peripheriques Sinden (Droite)
$GrpMode = New-Object System.Windows.Forms.GroupBox
$GrpMode.Text = " Mode de controle & Calibrage "
$GrpMode.Font = $FontUiBold
$GrpMode.ForeColor = $ColorAccent
$GrpMode.Location = New-Object System.Drawing.Point(520, 65)
$GrpMode.Size = New-Object System.Drawing.Size(332, 132)

$RbSinden = New-Object System.Windows.Forms.RadioButton
$RbSinden.Text = "Sinden Lightgun (Overlay bordure blanche)"
$RbSinden.Font = $FontUi
$RbSinden.ForeColor = $ColorText
$RbSinden.Location = New-Object System.Drawing.Point(14, 24)
$RbSinden.Size = New-Object System.Drawing.Size(305, 22)
$RbSinden.Checked = $true

$RbArcade = New-Object System.Windows.Forms.RadioButton
$RbArcade.Text = "Clavier / Stick Arcade (hypinput.ini)"
$RbArcade.Font = $FontUi
$RbArcade.ForeColor = $ColorText
$RbArcade.Location = New-Object System.Drawing.Point(14, 50)
$RbArcade.Size = New-Object System.Drawing.Size(305, 22)

$RbFlightStick = New-Object System.Windows.Forms.RadioButton
$RbFlightStick.Text = "Flight Stick / Analog (flightkey.ini)"
$RbFlightStick.Font = $FontUi
$RbFlightStick.ForeColor = $ColorText
$RbFlightStick.Location = New-Object System.Drawing.Point(14, 76)
$RbFlightStick.Size = New-Object System.Drawing.Size(305, 22)

$RbJoypad = New-Object System.Windows.Forms.RadioButton
$RbJoypad.Text = "Manette / Joypad (Profil Xpadder)"
$RbJoypad.Font = $FontUi
$RbJoypad.ForeColor = $ColorText
$RbJoypad.Location = New-Object System.Drawing.Point(14, 102)
$RbJoypad.Size = New-Object System.Drawing.Size(305, 22)

$GrpMode.Controls.AddRange(@($RbSinden, $RbArcade, $RbFlightStick, $RbJoypad))
$Form.Controls.Add($GrpMode)

# Encart Info Touches Sinden / SDL2
$GrpKeys = New-Object System.Windows.Forms.GroupBox
$GrpKeys.Text = " Controles Sinden & Arcade (SDL2) "
$GrpKeys.Font = $FontUiBold
$GrpKeys.ForeColor = $ColorAccent
$GrpKeys.Location = New-Object System.Drawing.Point(520, 203)
$GrpKeys.Size = New-Object System.Drawing.Size(332, 120)

$LblKeysInfo = New-Object System.Windows.Forms.Label
$LblKeysInfo.Font = $FontMono
$LblKeysInfo.ForeColor = $ColorText
$LblKeysInfo.Location = New-Object System.Drawing.Point(12, 20)
$LblKeysInfo.Size = New-Object System.Drawing.Size(310, 94)
$LblKeysInfo.Text = @"
[5] / [1]      : Credit / Start 1P
[Gachette/G]   : Tirer (BUTTON1)
[Pompe/Clic D] : Recharger (BUTTON2)
[Btn Lateral]  : Action 3 (BUTTON3)
[Echap]        : Quitter l'emulateur
"@
$GrpKeys.Controls.Add($LblKeysInfo)
$Form.Controls.Add($GrpKeys)

# Boutons d'action & Options Sinden
$BtnLaunch = New-Object System.Windows.Forms.Button
$BtnLaunch.Text = "LANCER LE JEU"
$BtnLaunch.Font = $FontUiBold
$BtnLaunch.BackColor = $ColorSinden
$BtnLaunch.ForeColor = [System.Drawing.Color]::White
$BtnLaunch.FlatStyle = "Flat"
$BtnLaunch.FlatAppearance.BorderSize = 0
$BtnLaunch.Location = New-Object System.Drawing.Point(16, 332)
$BtnLaunch.Size = New-Object System.Drawing.Size(340, 36)
$Form.Controls.Add($BtnLaunch)

$BtnRefresh = New-Object System.Windows.Forms.Button
$BtnRefresh.Text = "Actualiser"
$BtnRefresh.Font = $FontUi
$BtnRefresh.BackColor = $ColorBgPanel
$BtnRefresh.ForeColor = $ColorText
$BtnRefresh.FlatStyle = "Flat"
$BtnRefresh.Location = New-Object System.Drawing.Point(366, 332)
$BtnRefresh.Size = New-Object System.Drawing.Size(140, 36)
$Form.Controls.Add($BtnRefresh)

$ChkSindenBorder = New-Object System.Windows.Forms.CheckBox
$ChkSindenBorder.Text = "Bordure blanche Sinden overlay (18px)"
$ChkSindenBorder.Font = $FontUi
$ChkSindenBorder.ForeColor = $ColorText
$ChkSindenBorder.Location = New-Object System.Drawing.Point(520, 329)
$ChkSindenBorder.Size = New-Object System.Drawing.Size(332, 22)
$ChkSindenBorder.Checked = $true
$Form.Controls.Add($ChkSindenBorder)

$ChkWindowed = New-Object System.Windows.Forms.CheckBox
$ChkWindowed.Text = "Mode fenetre (sans -fullscreen)"
$ChkWindowed.Font = $FontUi
$ChkWindowed.ForeColor = $ColorText
$ChkWindowed.Location = New-Object System.Drawing.Point(520, 351)
$ChkWindowed.Size = New-Object System.Drawing.Size(332, 22)
$Form.Controls.Add($ChkWindowed)

# Zone de Logs en direct
$LblLog = New-Object System.Windows.Forms.Label
$LblLog.Text = "JOURNAL D'EXECUTION EN DIRECT ([EMU])"
$LblLog.Font = $FontUiBold
$LblLog.ForeColor = $ColorAccent
$LblLog.Location = New-Object System.Drawing.Point(16, 385)
$LblLog.Size = New-Object System.Drawing.Size(480, 20)
$Form.Controls.Add($LblLog)

$TxtLog = New-Object System.Windows.Forms.TextBox
$TxtLog.Location = New-Object System.Drawing.Point(16, 407)
$TxtLog.Size = New-Object System.Drawing.Size(836, 205)
$TxtLog.Multiline = $true
$TxtLog.ScrollBars = "Vertical"
$TxtLog.ReadOnly = $true
$TxtLog.BackColor = $ColorLogBg
$TxtLog.ForeColor = $ColorText
$TxtLog.Font = $FontMono
$TxtLog.BorderStyle = "FixedSingle"
$Form.Controls.Add($TxtLog)
# Bordure blanche Sinden native en overlay transparent (compatible Hypseus v2.8.2b)
function Show-SindenBorder {
    param ([int]$Thickness = 18)
    $Screen = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
    $TransKey = [System.Drawing.Color]::FromArgb(1, 0, 1)

    $BorderForm = New-Object System.Windows.Forms.Form
    $BorderForm.FormBorderStyle = "None"
    $BorderForm.StartPosition = "Manual"
    $BorderForm.Location = New-Object System.Drawing.Point($Screen.X, $Screen.Y)
    $BorderForm.Size = New-Object System.Drawing.Size($Screen.Width, $Screen.Height)
    $BorderForm.TopMost = $true
    $BorderForm.ShowInTaskbar = $false
    $BorderForm.BackColor = [System.Drawing.Color]::White
    $BorderForm.TransparencyKey = $TransKey

    $InnerPanel = New-Object System.Windows.Forms.Panel
    $InnerPanel.Location = New-Object System.Drawing.Point($Thickness, $Thickness)
    $InnerPanel.Size = New-Object System.Drawing.Size(($Screen.Width - ($Thickness * 2)), ($Screen.Height - ($Thickness * 2)))
    $InnerPanel.BackColor = $TransKey
    $BorderForm.Controls.Add($InnerPanel)

    $BorderForm.Show()
    return $BorderForm
}

function Write-GuiLog {
    param ([string]$Message)
    if ($TxtLog.InvokeRequired) {
        $TxtLog.Invoke([Action[string]]{ param($m) $TxtLog.AppendText("$m`r`n"); $TxtLog.SelectionStart = $TxtLog.Text.Length; $TxtLog.ScrollToCaret() }, $Message)
    } else {
        $TxtLog.AppendText("$Message`r`n")
        $TxtLog.SelectionStart = $TxtLog.Text.Length
        $TxtLog.ScrollToCaret()
        [System.Windows.Forms.Application]::DoEvents()
    }
}

$Script:CurrentCatalog = @()
function Update-GameListUI {
    $ListGames.Items.Clear()
    $Script:CurrentCatalog = Get-GamesCatalog
    foreach ($Item in $Script:CurrentCatalog) {
        [void]$ListGames.Items.Add($Item.Display)
    }
    if ($ListGames.Items.Count -gt 0) { $ListGames.SelectedIndex = 0 }
}

Update-GameListUI
$BtnRefresh.Add_Click({
    Update-GameListUI
    Write-GuiLog "[DAPHNE-SINDEN] Catalogue actualise ($FullXmlPath)."
})

$StartGameAction = {
    if ($ListGames.SelectedIndex -lt 0) { return }
    $SelectedGame = $Script:CurrentCatalog[$ListGames.SelectedIndex]

    if (-not (Test-Path -Path $FullEmuPath -PathType Leaf)) {
        [System.Windows.Forms.MessageBox]::Show("Binaire introuvable : $FullEmuPath", "Erreur", "OK", "Error")
        return
    }

    if ([string]::IsNullOrWhiteSpace($SelectedGame.FilePath)) {
        Write-GuiLog "[ERREUR] Framefile introuvable pour '$($SelectedGame.ShortName)' dans $FullFramefileDir ou $FullSingeDir"
        return
    }

    $TxtLog.Clear()
    $BtnLaunch.Enabled = $false
    Write-GuiLog "[DAPHNE-SINDEN] Preparation de : $($SelectedGame.ShortName) [$($SelectedGame.EngineMode)]"

    $EmuBinDir = Split-Path -Path $FullEmuPath -Parent
    $KeymapName = "hypinput.ini"

    if ($RbFlightStick.Checked -and (Test-Path -Path (Join-Path $EmuBinDir "flightkey.ini"))) {
        $KeymapName = "flightkey.ini"
        Write-GuiLog "[INPUT] Utilisation de flightkey.ini"
    } else {
        $EtcInputIni = Join-Path -Path $EtcDir -ChildPath "hypinput.ini"
        $BinInputIni = Join-Path -Path $EmuBinDir -ChildPath "hypinput.ini"

        $IniContent = @"
[KEYBOARD]
KEY_UP = 1073741906 114 0
KEY_DOWN = 1073741905 102 0
KEY_LEFT = 1073741904 100 0
KEY_RIGHT = 1073741903 103 0
KEY_COIN1 = 53 0 0
KEY_COIN2 = 54 0 0
KEY_START1 = 49 0 0
KEY_START2 = 50 0 0
KEY_BUTTON1 = 1073742048 97 1
KEY_BUTTON2 = 1073742050 115 2
KEY_BUTTON3 = 32 113 3
KEY_SKILL1 = 1073742049 119 0
KEY_SKILL2 = 122 105 0
KEY_SKILL3 = 120 107 0
KEY_SERVICE = 57 0 0
KEY_TEST = 1073741883 0 0
KEY_RESET = 1073741884 0 0
KEY_SCREENSHOT = 1073741893 0 0
KEY_QUIT = 27 0 0
KEY_PAUSE = 112 0 0
KEY_CONSOLE = 92 0 0
KEY_TILT = 116 0 0
"@
        Set-Content -Path $EtcInputIni -Value $IniContent -Encoding ASCII -Force
        Copy-Item -Path $EtcInputIni -Destination $BinInputIni -Force
    }

    $XpadderStarted = $false
    if ($RbJoypad.Checked -and (Test-Path -Path $FullXpadderExe -PathType Leaf) -and (Test-Path -Path $FullXpadderProfile -PathType Leaf)) {
        Write-GuiLog "[DAPHNE-SINDEN] Chargement profil Xpadder..."
        Start-Process -FilePath $FullXpadderExe -ArgumentList "`"$FullXpadderProfile`" /M" -WorkingDirectory (Split-Path -Path $FullXpadderExe -Parent)
        $XpadderStarted = $true
        Start-Sleep -Milliseconds 500
    }

    # Construction des arguments selon le moteur (DAPHNE VLDP vs SINGE)
    if ($SelectedGame.EngineMode -eq "SINGE") {
        Repair-SingeScripts -GameDir (Split-Path -Path $SelectedGame.SingePath -Parent) -BaseSingeDir $FullSingeDir
        $RawArgs = @("singe", "vldp", "-framefile", $SelectedGame.FilePath, "-script", $SelectedGame.SingePath)
    } else {
        $RawArgs = @($SelectedGame.ShortName, "vldp", "-framefile", $SelectedGame.FilePath)
    }

    $RawArgs += @("-homedir", $EmuBinDir, "-datadir", $EmuBinDir, "-keymapfile", $KeymapName)

    $ActiveExtra = if ($ChkWindowed.Checked) { ($ExtraArgs -replace '-fullscreen', '').Trim() } else { $ExtraArgs }
    if (-not [string]::IsNullOrWhiteSpace($ActiveExtra)) {
        $RawArgs += ($ActiveExtra -split '\s+' | Where-Object { $_ -ne "" })
    }

    $SindenOverlay = $null
    if ($RbSinden.Checked -and $ChkSindenBorder.Checked) {
        $SindenOverlay = Show-SindenBorder -Thickness 18
        Write-GuiLog "[SINDEN] Bordure blanche overlay activee (18px)"
    }

    Write-GuiLog "[EXEC] $FullEmuPath $($RawArgs -join ' ')"

    $BinLogFile = Join-Path -Path $EmuBinDir -ChildPath "hypseus.log"
    if (Test-Path -Path $BinLogFile) { Remove-Item -Path $BinLogFile -Force -ErrorAction SilentlyContinue }

    # Execution asynchrone sans deadlock
    $Psi = New-Object System.Diagnostics.ProcessStartInfo
    $Psi.FileName = $FullEmuPath
    $Psi.Arguments = ($RawArgs | ForEach-Object { if ($_ -match '\s') { "`"$_`"" } else { $_ } }) -join ' '
    $Psi.WorkingDirectory = $EmuBinDir
    $Psi.UseShellExecute = $false
    $Psi.RedirectStandardOutput = $true
    $Psi.RedirectStandardError = $true
    $Psi.CreateNoWindow = $true

    $Proc = New-Object System.Diagnostics.Process
    $Proc.StartInfo = $Psi

    [void]$Proc.Start()
    $OutTask = $Proc.StandardOutput.ReadLineAsync()
    $ErrTask = $Proc.StandardError.ReadLineAsync()

    while (-not $Proc.HasExited) {
        if ($OutTask.IsCompleted) {
            if ($null -ne $OutTask.Result) { Write-GuiLog "  [EMU] $($OutTask.Result)" }
            if (-not $Proc.StandardOutput.EndOfStream) { $OutTask = $Proc.StandardOutput.ReadLineAsync() }
        }
        if ($ErrTask.IsCompleted) {
            if ($null -ne $ErrTask.Result) { Write-GuiLog "  [ERR] $($ErrTask.Result)" }
            if (-not $Proc.StandardError.EndOfStream) { $ErrTask = $Proc.StandardError.ReadLineAsync() }
        }
        if ($SindenOverlay -and -not $SindenOverlay.TopMost) { $SindenOverlay.TopMost = $true }
        [System.Windows.Forms.Application]::DoEvents()
        Start-Sleep -Milliseconds 20
    }

    while (-not $Proc.StandardOutput.EndOfStream) { Write-GuiLog "  [EMU] $($Proc.StandardOutput.ReadLine())" }
    while (-not $Proc.StandardError.EndOfStream)  { Write-GuiLog "  [ERR] $($Proc.StandardError.ReadLine())" }

    if ($SindenOverlay) {
        $SindenOverlay.Close()
        $SindenOverlay.Dispose()
        Write-GuiLog "[SINDEN] Bordure blanche fermee."
    }

    if (Test-Path -Path $BinLogFile -PathType Leaf) {
        Move-Item -Path $BinLogFile -Destination (Join-Path -Path $LogDir -ChildPath "hypseus.log") -Force
    }

    Write-GuiLog "[INFO] Processus termine (Code : $($Proc.ExitCode))"

    if ($XpadderStarted -and (Test-Path -Path $FullXpadderExe -PathType Leaf)) {
        Start-Process -FilePath $FullXpadderExe -ArgumentList "/C" -WorkingDirectory (Split-Path -Path $FullXpadderExe -Parent)
    }
    $BtnLaunch.Enabled = $true
}

$BtnLaunch.Add_Click($StartGameAction)
$ListGames.Add_DoubleClick($StartGameAction)

Write-GuiLog "[DAPHNE-SINDEN] Interface prete. XML actif : $FullXmlPath"
[void]$Form.ShowDialog()
