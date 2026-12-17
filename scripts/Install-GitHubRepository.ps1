function Install-GitHubRepository {
    param(
        [Parameter(Mandatory = $true)]
        [string]$RepositoryUrl
    )

    # Parse the GitHub owner, repository name, and optional /tree/<branch> from the link.
    $uri = $null
    if (-not [System.Uri]::TryCreate($RepositoryUrl, [System.UriKind]::Absolute, [ref]$uri)) {
        throw "The repository URL is not valid: $RepositoryUrl"
    }

    if ($uri.Host -notin 'github.com', 'www.github.com') { throw "Only github.com repository links are supported." }

    $pathSegments = @($uri.GetComponents([System.UriComponents]::Path, [System.UriFormat]::Unescaped).Split([char[]]'/', [System.StringSplitOptions]::RemoveEmptyEntries))
    $isRepositoryLink = $pathSegments.Count -eq 2
    $isBranchLink = $pathSegments.Count -ge 4 -and $pathSegments[2] -eq "tree"
    if (-not ($isRepositoryLink -or $isBranchLink)) {
        throw "Provide a GitHub link like https://github.com/owner/repository or https://github.com/owner/repository/tree/branch."
    }

    $repositoryName = $pathSegments[1] -replace '\.git$', ''
    $owner = $pathSegments[0]
    # HEAD resolves to the repository's default branch when no branch is given.
    $archiveRef = if ($isBranchLink) { "refs/heads/" + ($pathSegments[3..($pathSegments.Count - 1)] -join '/') } else { "HEAD" }
    $desktopPath = [Environment]::GetFolderPath("Desktop")
    $destinationPath = Join-Path -Path $desktopPath -ChildPath $repositoryName

    # Do not overwrite an existing desktop folder or any of its contents.
    if (Test-Path -LiteralPath $destinationPath) { throw "The destination already exists: $destinationPath" }

    # Keep both the downloaded ZIP and temporary extraction outside the final destination.
    $workingPath = Join-Path -Path $env:TEMP -ChildPath ([Guid]::NewGuid().ToString())
    $zipPath = Join-Path -Path $workingPath -ChildPath "$repositoryName.zip"
    $extractionPath = Join-Path -Path $workingPath -ChildPath "Extracted"
    $readyPath = Join-Path -Path $workingPath -ChildPath $repositoryName
    $zipUrl = "https://github.com/$owner/$repositoryName/archive/$archiveRef.zip"

    try {
        New-Item -Path $workingPath -ItemType Directory -Force | Out-Null

        # Download the branch archive to TEMP, then expand it into a temporary directory.
        $webClient = New-Object System.Net.WebClient
        try {
            $webClient.DownloadFile($zipUrl, $zipPath)
        }
        finally {
            $webClient.Dispose()
        }

        Expand-Archive -LiteralPath $zipPath -DestinationPath $extractionPath

        # GitHub ZIPs have one wrapper directory; use its contents as the repository root.
        $topLevelItems = @(Get-ChildItem -LiteralPath $extractionPath -Force)
        if ($topLevelItems.Count -eq 1 -and $topLevelItems[0].PSIsContainer) {
            $contentPath = $topLevelItems[0].FullName
        }
        else {
            $contentPath = $extractionPath
        }

        # Build the final folder in TEMP first so failed copies leave no partial desktop folder.
        New-Item -Path $readyPath -ItemType Directory | Out-Null
        foreach ($item in Get-ChildItem -LiteralPath $contentPath -Force) {
            Copy-Item -LiteralPath $item.FullName -Destination $readyPath -Recurse -Force
        }

        Move-Item -LiteralPath $readyPath -Destination $destinationPath
        Write-Host "Repository extracted to: $destinationPath"
        Set-Location -LiteralPath $destinationPath
    }
    finally {
        if (Test-Path -LiteralPath $workingPath) {
            Remove-Item -LiteralPath $workingPath -Recurse -Force
        }
    }
}

# Ask for a GitHub link and create a repository-named folder on the Desktop.
$repositoryUrl = Read-Host "Enter a GitHub repository link (e.g. https://github.com/owner/repository)"
if ([string]::IsNullOrWhiteSpace($repositoryUrl)) { throw "No GitHub repository link was entered." }
Install-GitHubRepository -RepositoryUrl $repositoryUrl.Trim()