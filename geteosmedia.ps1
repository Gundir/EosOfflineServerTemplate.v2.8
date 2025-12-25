
$audioPath = "./timg"
$tbXlPath = "./timg/tb_xl"

# Define the exit function
# function MyExitFunction {
#     # Display a prompt to press any key
#     Write-Host "Press any key to exit..."
#     $null = $host.UI.RawUI.ReadKey("NoEcho,IncludeKeyUp")
# }

# # Register the exit function
# $exitAction = { MyExitFunction }
# Register-EngineEvent -SourceIdentifier PowerShell.Exiting -Action $exitAction

# Usage:
# Show-ProgressBar -Completed $counter -Total $totalCount -Errors $errorCount
function Show-ProgressBar {
    param(
        [int]$Completed,
        [int]$Total
    )

    if ($Total -eq 0) {
        return
    }

    $progress = [math]::Round($Completed * 100 / $Total, 1)
    $progressBarWidth = 40
    $completedWidth = [math]::Floor($progress * $progressBarWidth / 100)
    $remainingWidth = $progressBarWidth - $completedWidth
    $progressBar = ('#' * $completedWidth) + ('-' * $remainingWidth)

    Write-Progress -Activity "Downloading Files" -Status "Progress" -PercentComplete $progress -CurrentOperation "[$progressBar] $progress% ($Completed/$Total)"
}

function WaitForAnyKey {
    Write-Host ""
    Write-Host "Press any key to continue..."
    while ($true) {
        $key = [System.Console]::ReadKey($true)
        if (-not $key.Modifiers) {
            break
        }
    }
}

# PowerShell is brain-dead and has case-insensitive keys.  We'll try to work-around it.
function TryfixJson {
    param (
        [string]$JsonString
    )

    $duplicateKeyPattern = "the duplicated keys '(.+?)' and '(.+?)'"
    $duplicateKeyCounter = 1
    $emptyKeyPattern = 'value of argument "name" is not valid'
    $emptyKeyCounter = 1

    while ($true) {
        try {
            $jsonObject = $JsonString | ConvertFrom-Json
            return $jsonObject
        }
        catch {
            if ($_ -match $duplicateKeyPattern) {
                $duplicateKey1 = $Matches[1]
                #$duplicateKey2 = $Matches[2]
                $newKey = "$duplicateKey1-dup-$duplicateKeyCounter"
                $JsonString = $JsonString -replace ('"'+$duplicateKey1+'"'), ('"'+$newKey+'"')
                $duplicateKeyCounter++
            } elseif ($_ -match $emptyKeyPattern) {
                $JsonString = $JsonString -replace ('"":'), ('"empty--'+$emptyKeyCounter+'":')
                $emptyKeyCounter++
            } else {
                throw $_
            }
        }
    }
}


function Extract-ID {
    param (
        [Parameter(Mandatory=$true, ValueFromPipeline=$true)]
        [string]$InputString
    )

    process {
        $pattern = '\b(?<=id=)\d+\b'
        $matches = [regex]::Matches($InputString, $pattern)
        if ($matches.Count -gt 0) {
            $matches[0].Value
        }
    }
}

# Get the directory path where the script resides
$scriptPath = Split-Path -Parent $MyInvocation.MyCommand.Path

# Change the current directory to the script directory
Set-Location -Path $scriptPath

# Check if eosscript.json exists in the script's directory
$scriptPath = $PSScriptRoot
$jsonFilePath = Join-Path $scriptPath "eosscript.json"
$configPath = Join-Path $scriptPath "config.ini"

if (Test-Path $jsonFilePath) {
    # Prompt the user if they want to use the existing eosscript.json
    $useExistingJson = Read-Host "An existing eosscript.json file was found. Do you want to use it? (Y/N)"
    if ($useExistingJson -eq "Y") {
        try {
            # Load and parse the JSON data from the existing file
            $jsonString = Get-Content -Path $jsonFilePath -Raw
            $jsonData = $jsonString | ConvertFrom-Json
            # $jsonData = Get-Content $jsonFilePath -Raw | ConvertFrom-Json
        }
        catch {
            $err = "Error details: $_"
            try {
                $jsonData = TryfixJson $jsonString
            } catch {
                Write-Host "Failed to download or parse JSON." -ForegroundColor Red
                Write-Host "$err"
                WaitForAnyKey
                exit 1
            }
        }
    }
}

$title="TEASE TITLE HERE"
$author="TEASE AUTHOR HERE"

if (-not $jsonData) {
    # Prompt the user for an ID
    $id = Read-Host "Enter the tease ID you wish to download"

    # Validate the ID as an integer
    if (-not [int]::TryParse($id, [ref]$null)) {
        $id = Extract-ID $id
    }

    # Validate the ID as an integer
    if (-not [int]::TryParse($id, [ref]$null)) {
        Write-Host "Invalid ID format. ID must be an integer or valid webtease URL." -ForegroundColor Red
        WaitForAnyKey
        exit 1
    }

    
    Write-Host ""
    Write-Host ""
    Write-Host ""
    Write-Host ""
    Write-Host ""
    Write-Host ""

    # Construct the URL with the ID parameter
    $url = "https://milovana.com/webteases/geteosscript.php?id=$id"
    $wurl = "https://milovana.com/webteases/showtease.php?id=$id"
    
    

    Write-Host "Downloadeding tease JSON from:"
    Write-Host "$url"

    try {
        # Download the JSON file
        # $TempFile = New-TemporaryFile
        # Invoke-WebRequest -Uri $url -OutFile $TempFile -ErrorAction Stop
        $response = Invoke-WebRequest -Uri $url -ErrorAction Stop
        $jsonContent = $response.Content
    }
    catch {
        # if (Test-Path -Path $TempFile) {
        #     Remove-Item -Path $TempFile -Force
        # }
        Write-Host "Error occurred while downloading the JSON file."  -ForegroundColor Red
        Write-Host "Invalid id, tease not archived by wayback or is not a valid Eos or Flash tease.  Sorry."  -ForegroundColor Red
        Write-Host "Error details: $_"
        WaitForAnyKey
        exit 1
    }

    try {
        # Parse the JSON data
        $jsonData = $jsonContent | ConvertFrom-Json
        # $jsonData = Convertfrom-Json -InputObject (Get-Content $TempFile -raw)
    }
    catch {
        # if (Test-Path -Path $TempFile) {
        #     Remove-Item -Path $TempFile -Force
        # }
        $err = "Error details: $_"
        try {
            $jsonData = TryfixJson $jsonContent
        } catch {
            Write-Host "Failed to download or parse JSON." -ForegroundColor Red
            Write-Host "$err"
            WaitForAnyKey
            exit 1
        }
    }

    try {
        # Try to get author and title
        Write-Host "Downloadeding tease info from:"
        Write-Host "$wurl"
        $htmlContent = Invoke-WebRequest -Uri $wurl | Select-Object -ExpandProperty Content

        # Extract data-title and data-author from the body element
        $title = $htmlContent | Select-String -Pattern 'data-title="([^"]+)"' | ForEach-Object { $_.Matches.Groups[1].Value }
        $author = $htmlContent | Select-String -Pattern 'data-author="([^"]+)"' | ForEach-Object { $_.Matches.Groups[1].Value }
        Write-Host "Found title: $title"
        Write-Host "Found author: $author"
 
    }
    catch {
        # if (Test-Path -Path $TempFile) {
        #     Remove-Item -Path $TempFile -Force
        # }
        Write-Host "Unable to find tease authotor and title" -ForegroundColor Red
    }

    # Save the JSON data to eosscript.json
    try {
        # Move-Item -Path $TempFile -Destination $jsonFilePath -Force
        Set-Content -Path $jsonFilePath -Value $jsonContent -Force
        # $jsonData | ConvertTo-Json -Depth 100 | Out-File -FilePath $jsonFilePath -Force
    }
    catch {
        Write-Host "Error occurred while writing the JSON data to eosscript.json." -ForegroundColor Red
        Write-Host "Error details: $_"
        WaitForAnyKey
        exit 1
    }

    $port = [uint32]$id

    $unsigned16BitMax = [math]::Pow(2, 16) - 1

    if ($port -gt $unsigned16BitMax) {
        $port = [math]::Round($port / 2)
    }

    # Create an array to store the lines of the config file
    $configLines = @()

    # Add each line to the array
    $configLines += "title=$title"
    $configLines += "author=$author"
    $configLines += "preview=false"
    $configLines += "host=127.0.0.1"
    $configLines += "port=$port"

    # Join the lines with CR/LF line endings and ensure trailing CR/LF
    $configContent = ($configLines -join "`r`n") + "`r`n"

    # Write the content to the config.ini file with ASCII encoding
    $configContent | Out-File -FilePath $configPath -Force -Encoding ASCII

    Write-Host "Downloaded tease JSON for: $id"
}

# Create the target directories if they don't exist
if (-not (Test-Path $audioPath)) {
    $createdAudioPath = New-Item -ItemType Directory -Path $audioPath -ErrorAction SilentlyContinue
    if ($null -eq $createdAudioPath) {
        Write-Host "Failed to create directory: $audioPath" -ForegroundColor Red
        WaitForAnyKey
        exit 1
    }
}

if (-not (Test-Path $tbXlPath)) {
    $createdTbXlPath = New-Item -ItemType Directory -Path $tbXlPath -ErrorAction SilentlyContinue
    if ($null -eq $createdTbXlPath) {
        Write-Host "Failed to create directory: $tbXlPath" -ForegroundColor Red
        WaitForAnyKey
        exit 1
    }
}

# Calculate the total count of all images
$totalCount = 0
$galleries = $jsonData.galleries
$galleryCount = 0
$skipCount = 0

# Write-Output -Object $galleries

$galleries.PSObject.Properties | ForEach-Object {
    $gallery = $_.Value
    $images = $gallery.images
    $totalCount += $images.Count
    $galleryCount += $images.Count
}

Write-Host "Total images in galleries to download: $galleryCount"

# Get the files object
$files = $jsonData.files
$fileCount = 0

# Get the total number of files
$files.PSObject.Properties | ForEach-Object {
    $totalCount++
    $fileCount++
}

Write-Host "Total files to download: $fileCount"

$counter = 0

Write-Host "Downloading galleries..."

# iterate over each gallery
$galleries.PSObject.Properties | ForEach-Object {
    $gallery = $_.Value
    $images = $gallery.images
    foreach ($image in $images) {
        $counter++
        Show-ProgressBar -Completed $counter -Total $totalCount

        $hash = $image.hash

        $tbXlUrl = "https://media.milovana.com/timg/tb_xl/$hash.jpg"
        $tbXlFilePath = Join-Path $tbXlPath "$hash.jpg"

        # Check if the image file already exists and is valid
        if (Test-Path $tbXlFilePath) {
            $skipCount++
            continue
            # try {
            #     $image = [System.Drawing.Image]::FromFile($tbXlFilePath)
            #     $image.Dispose()
            #     continue  # File already exists and is a valid image file
            # }
            # catch {
            #     # Invalid image file, delete and re-download
            #     Remove-Item $tbXlFilePath
            # }
        }

        try {
            # Download the image file
            $ProgressPreference = 'SilentlyContinue'
            Invoke-WebRequest -Uri $tbXlUrl -OutFile $tbXlFilePath -ErrorAction Stop
            $ProgressPreference = 'Continue'
        }
        catch {
            $errorCount++
            continue  # Continue with the next item
        }
    }
}

Write-Host "Completed downloading galleries"

# Write-Host "Total errors: $errorCount"
# Write-Host "Total processed: $counter"
# Write-Host "Total in tease: $totalCount"


Write-Host "Downloading files..."

# Write-Output -Object $files

$files.PSObject.Properties | ForEach-Object {
    $item = $_.Value
    $counter++
    # Write-Host "Downloading file: $counter"
    # Write-Output -Object $item
    Show-ProgressBar -Completed $counter -Total $totalCount

    $hash = $item.hash
    $type = $item.type

    if ($type -eq "audio/mpeg") {
        $audioUrl = "https://media.milovana.com/timg/$hash.mp3"
        $audioFilePath = Join-Path $audioPath "$hash.mp3"

        # Check if the audio file already exists and is valid
        if (Test-Path $audioFilePath) {
            $skipCount++
            # continue
            # $audioFileInfo = Get-Item $audioFilePath

            # if ($audioFileInfo.Length -gt 0 -and $audioFileInfo.Extension -eq ".mp3") {
            #     continue  # File already exists and is a valid audio file
            # }
        }
        else {

            try {
                # Download the audio file
                $ProgressPreference = 'SilentlyContinue'
                Invoke-WebRequest -Uri $audioUrl -OutFile $audioFilePath -ErrorAction Stop
                $ProgressPreference = 'Continue' 
            }
            catch {
                $errorCount++
                continue  # Continue with the next item
            }
        }
    }
    else {
        $tbXlUrl = "https://media.milovana.com/timg/tb_xl/$hash.jpg"
        $tbXlFilePath = Join-Path $tbXlPath "$hash.jpg"

        # Check if the image file already exists and is valid
        if (Test-Path $tbXlFilePath) {
            # try {
            #     $image = [System.Drawing.Image]::FromFile($tbXlFilePath)
            #     $image.Dispose()
            #     continue  # File already exists and is a valid image file
            # } catch {
            #     # Invalid image file, delete and re-download
            #     Remove-Item $tbXlFilePath
            # }
            $skipCount++
        }
        else {

            try {
                # Download the image file
                $ProgressPreference = 'SilentlyContinue'
                Invoke-WebRequest -Uri $tbXlUrl -OutFile $tbXlFilePath -ErrorAction Stop
                $ProgressPreference = 'Continue'
            }
            catch {
                $errorCount++
                continue  # Continue with the next item
            }
        }
    }
}

Write-Host "Completed downloading galleries"
Write-Host ""

$newFiles = $totalCount - $skipCount

Write-Host "Total errors: $errorCount"
Write-Host "Total processed: $counter"
Write-Host "Total existing files skipped: $skipCount"
Write-Host "Total new files: $newFiles"
Write-Host "Total in tease: $totalCount"
Write-Host "Processing ended."
Write-Host ""
Write-Host "*** DON'T FORGET TO EDIT config.ini ****"
Write-Host "*** DON'T FORGET TO EDIT change your icon.png ****"
Write-Host ""
WaitForAnyKey
