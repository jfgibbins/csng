#requires -Version 5.1
# Greywolfe Root CA installer
# Downloads public AIA certificate objects from UCM01 and installs the two
# pinned Greywolfe root keys into LocalMachine\Root.
#
# SHA-256 pins are hashes of the uncompressed EC public-key points from the
# current R1/R2 certificates recorded during UCM01 provisioning. Re-issuing
# either certificate with the same key is accepted. A root-key replacement
# requires an intentional pin update in this script.

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'

# Self-elevate for the Local Computer certificate store.
$principal = [Security.Principal.WindowsPrincipal]::new([Security.Principal.WindowsIdentity]::GetCurrent())
if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    try {
        $arguments = '-NoProfile -ExecutionPolicy Bypass -File "' + $PSCommandPath + '"'
        Start-Process -FilePath "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe" -Verb RunAs -ArgumentList $arguments
    }
    catch {
        Write-Host "Elevation was cancelled or failed: $($_.Exception.Message)" -ForegroundColor Red
        Read-Host 'Press Enter to close'
    }
    exit
}

$baseUrl = 'http://ucm01.greywolfe.gw'
$storePath = 'Cert:\LocalMachine\Root'
$tempDirectory = Join-Path $env:TEMP ("Greywolfe-Roots-" + [guid]::NewGuid().ToString('N'))

$roots = @(
    [pscustomobject]@{
        Name = 'Greywolfe Root CA R1'
        Slug = 'greywolfe-root-ca-r1'
        PublicKeySha256 = '7A83A2C2D838528A2637166D3C39695AB7C300B9E5F26574F7F7E1AD5D4D4DB1'
    },
    [pscustomobject]@{
        Name = 'Greywolfe Root CA R2'
        Slug = 'greywolfe-root-ca-r2'
        PublicKeySha256 = '8EA3379CB642084614E66BBB96A311E114CE62F3A71AAA49A16A01C784921B13'
    }
)

try {
    New-Item -ItemType Directory -Path $tempDirectory -Force | Out-Null
    $downloads = @()

    Write-Host ''
    Write-Host 'Downloading and validating Greywolfe root certificates...' -ForegroundColor Cyan

    # Validate both downloads completely before modifying the Windows store.
    foreach ($root in $roots) {
        Write-Host "  $($root.Name)"

        # UCM assigns a numeric suffix when a named-URL slug is already in use.
        # Resolve the actual CA by trying those deterministic slug candidates.
        # The public-key pin, not the slug, decides which certificate is accepted.
        $certificate = $null
        $file = $null
        $url = $null
        foreach ($suffix in 1..100) {
            $candidateSlug = if ($suffix -eq 1) { $root.Slug } else { "$($root.Slug)-$suffix" }
            $candidateFile = Join-Path $tempDirectory ($candidateSlug + '.cer')
            $candidateUrl = "$baseUrl/ca/$candidateSlug.cer"

            try {
                Invoke-WebRequest -Uri $candidateUrl -OutFile $candidateFile -UseBasicParsing -TimeoutSec 30
            }
            catch {
                $statusCode = 0
                if ($_.Exception.Response) {
                    $statusCode = [int]$_.Exception.Response.StatusCode
                }
                if ($statusCode -eq 404) {
                    continue
                }
                throw
            }

            $candidateCertificate = [System.Security.Cryptography.X509Certificates.X509Certificate2]::new($candidateFile)
            $candidateName = $candidateCertificate.GetNameInfo([System.Security.Cryptography.X509Certificates.X509NameType]::SimpleName, $false)
            $sha = [System.Security.Cryptography.SHA256]::Create()
            try {
                $candidatePublicKeyHash = [BitConverter]::ToString($sha.ComputeHash($candidateCertificate.PublicKey.EncodedKeyValue.RawData)).Replace('-', '')
            }
            finally {
                $sha.Dispose()
            }

            if ($candidateName -eq $root.Name -and $candidatePublicKeyHash -eq $root.PublicKeySha256) {
                $certificate = $candidateCertificate
                $file = $candidateFile
                $url = $candidateUrl
                break
            }

            $candidateCertificate.Dispose()
            Remove-Item -LiteralPath $candidateFile -Force -ErrorAction SilentlyContinue
        }

        if (-not $certificate) {
            throw "Could not find the individual .cer certificate for $($root.Name). Tried the named URL slug '$($root.Slug)' and its collision suffixes (-2 through -100)."
        }

        try {
            $actualName = $certificate.GetNameInfo([System.Security.Cryptography.X509Certificates.X509NameType]::SimpleName, $false)
            if ($actualName -ne $root.Name) {
                throw "Name mismatch at $url. Expected '$($root.Name)', got '$actualName'."
            }

            if ($certificate.Subject -ne $certificate.Issuer) {
                throw "$($root.Name) is not self-issued."
            }

            $now = Get-Date
            if ($certificate.NotBefore.ToUniversalTime() -gt $now.ToUniversalTime() -or
                $certificate.NotAfter.ToUniversalTime() -le $now.ToUniversalTime()) {
                throw "$($root.Name) is not currently valid."
            }

            if ($certificate.PublicKey.Oid.Value -ne '1.2.840.10045.2.1') {
                throw "$($root.Name) is not an EC certificate."
            }

            $basicConstraints = $certificate.Extensions |
                Where-Object { $_.Oid.Value -eq '2.5.29.19' } |
                Select-Object -First 1
            if (-not $basicConstraints) {
                throw "$($root.Name) has no Basic Constraints extension."
            }
            $constraints = [System.Security.Cryptography.X509Certificates.X509BasicConstraintsExtension]::new($basicConstraints, $basicConstraints.Critical)
            if (-not $constraints.CertificateAuthority) {
                throw "$($root.Name) is not marked as a CA."
            }

            $keyUsage = $certificate.Extensions |
                Where-Object { $_.Oid.Value -eq '2.5.29.15' } |
                Select-Object -First 1
            if (-not $keyUsage) {
                throw "$($root.Name) has no Key Usage extension."
            }
            $usage = [System.Security.Cryptography.X509Certificates.X509KeyUsageExtension]::new($keyUsage, $keyUsage.Critical)
            if (($usage.KeyUsages -band [System.Security.Cryptography.X509Certificates.X509KeyUsageFlags]::KeyCertSign) -eq 0) {
                throw "$($root.Name) is not permitted to sign certificates."
            }

            # EncodedKeyValue is the EC public-key point. Pinning it authenticates
            # the root key even though the AIA download itself uses HTTP.
            $sha = [System.Security.Cryptography.SHA256]::Create()
            try {
                $publicKeyHash = [BitConverter]::ToString($sha.ComputeHash($certificate.PublicKey.EncodedKeyValue.RawData)).Replace('-', '')
            }
            finally {
                $sha.Dispose()
            }

            if ($publicKeyHash -ne $root.PublicKeySha256) {
                throw "Public-key pin mismatch for $($root.Name). Refusing to install it."
            }

            $downloads += [pscustomobject]@{
                Name = $root.Name
                File = $file
                Subject = $certificate.Subject
                Thumbprint = $certificate.Thumbprint
            }

            Write-Host "    Validated; certificate thumbprint $($certificate.Thumbprint)" -ForegroundColor Green
        }
        finally {
            $certificate.Dispose()
        }
    }

    Write-Host ''
    Write-Host 'Installing both validated roots...' -ForegroundColor Cyan
    foreach ($download in $downloads) {
        Import-Certificate -FilePath $download.File -CertStoreLocation $storePath | Out-Null
        Write-Host "  Installed $($download.Name)" -ForegroundColor Green
    }

    # Confirm both new thumbprints exist before removing superseded versions.
    foreach ($download in $downloads) {
        $installed = Get-ChildItem -Path $storePath | Where-Object { $_.Thumbprint -eq $download.Thumbprint }
        if (-not $installed) {
            throw "Store verification failed for $($download.Name). Old certificates have been retained."
        }
    }

    Write-Host ''
    Write-Host 'Removing superseded certificates for these root subjects...' -ForegroundColor Cyan
    foreach ($download in $downloads) {
        $oldCertificates = Get-ChildItem -Path $storePath |
            Where-Object { $_.Subject -eq $download.Subject -and $_.Thumbprint -ne $download.Thumbprint }

        foreach ($oldCertificate in $oldCertificates) {
            Remove-Item -LiteralPath $oldCertificate.PSPath -Force
            Write-Host "  Removed superseded certificate $($oldCertificate.Thumbprint)" -ForegroundColor Yellow
        }
    }

    Write-Host ''
    Write-Host 'Verifying final Trusted Root store state...' -ForegroundColor Cyan
    foreach ($download in $downloads) {
        $installed = Get-ChildItem -Path $storePath | Where-Object { $_.Thumbprint -eq $download.Thumbprint }
        if (-not $installed) {
            throw "Final verification failed for $($download.Name)."
        }
        Write-Host "  $($download.Name): OK" -ForegroundColor Green
    }

    Write-Host ''
    Write-Host 'Greywolfe R1 and R2 are installed in Local Computer > Trusted Root Certification Authorities.' -ForegroundColor Green
}
catch {
    Write-Host ''
    Write-Host "Greywolfe root installation failed: $($_.Exception.Message)" -ForegroundColor Red
}
finally {
    if (Test-Path $tempDirectory) {
        Remove-Item -Path $tempDirectory -Recurse -Force -ErrorAction SilentlyContinue
    }
    Write-Host ''
    Read-Host 'Press Enter to close'
}
