#requires -Version 5.1
# Greywolfe Root CA installer
# Downloads named PKCS#7 (.p7b) root bundles from UCM01 and installs the two
# pinned Greywolfe root keys into LocalMachine\Root.
#
# SHA-256 pins are hashes of the uncompressed EC public-key points from the
# current R1/R2 certificates recorded during UCM01 provisioning. Re-issuing
# either certificate with the same key is accepted. A root-key replacement
# requires an intentional pin update in this script.

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$script:ExitCode = 0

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
        $bundleFile = Join-Path $tempDirectory ($root.Slug + '.p7b')
        $certificateFile = Join-Path $tempDirectory ($root.Slug + '.cer')
        $url = "$baseUrl/ca/$($root.Slug).p7b"

        Write-Host "  $($root.Name)"
        try {
            Invoke-WebRequest -Uri $url -OutFile $bundleFile -UseBasicParsing -TimeoutSec 30
        }
        catch {
            # The current UCM AIA API exposes named PKCS#7 bundles as .p7c.
            # Prefer the requested .p7b URL, but use that existing endpoint on 404.
            $statusCode = 0
            if ($_.Exception.Response) {
                try { $statusCode = [int]$_.Exception.Response.StatusCode } catch {}
            }
            if ($statusCode -ne 404) { throw }

            $url = "$baseUrl/ca/$($root.Slug).p7c"
            Write-Host "    .p7b endpoint not present; using named PKCS#7 .p7c endpoint"
            Invoke-WebRequest -Uri $url -OutFile $bundleFile -UseBasicParsing -TimeoutSec 30
        }

        # A P7B/P7C is a PKCS#7 certificate collection, not a single X509 file.
        # Select the self-issued root matching both its name and pinned EC key.
        $bundleCertificates = [System.Security.Cryptography.X509Certificates.X509Certificate2Collection]::new()
        $bundleCertificates.Import($bundleFile)
        $matchingCertificates = @()
        foreach ($candidate in $bundleCertificates) {
            $candidateName = $candidate.GetNameInfo([System.Security.Cryptography.X509Certificates.X509NameType]::SimpleName, $false)
            if ($candidateName -ne $root.Name -or $candidate.Subject -ne $candidate.Issuer) {
                continue
            }

            $candidateSha = [System.Security.Cryptography.SHA256]::Create()
            try {
                $candidatePublicKeyHash = [BitConverter]::ToString($candidateSha.ComputeHash($candidate.PublicKey.EncodedKeyValue.RawData)).Replace('-', '')
            }
            finally {
                $candidateSha.Dispose()
            }

            if ($candidatePublicKeyHash -eq $root.PublicKeySha256) {
                $matchingCertificates += $candidate
            }
        }

        if ($matchingCertificates.Count -ne 1) {
            foreach ($item in $bundleCertificates) { $item.Dispose() }
            throw "Expected exactly one self-issued $($root.Name) with the pinned public key in $url; found $($matchingCertificates.Count)."
        }

        $certificate = [System.Security.Cryptography.X509Certificates.X509Certificate2]::new($matchingCertificates[0])
        foreach ($item in $bundleCertificates) { $item.Dispose() }
        [System.IO.File]::WriteAllBytes($certificateFile, $certificate.Export([System.Security.Cryptography.X509Certificates.X509ContentType]::Cert))
        $file = $certificateFile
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
    $script:ExitCode = 1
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

exit $script:ExitCode
