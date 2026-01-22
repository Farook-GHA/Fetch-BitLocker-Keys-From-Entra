# =====================================================================
# Script Name : Get-BitLockerKeyPresence-Entra.ps1
# Description : Retrieves BitLocker recovery key presence and metadata
#               from Microsoft Entra ID for specified devices using
#               Microsoft Graph PowerShell.
#
# Purpose     :
# - Validate whether BitLocker recovery keys are backed up to Entra ID
# - Support security audits, compliance checks, and incident response
#
# Prerequisites:
# - Microsoft.Graph PowerShell module installed
# - Permissions:
#   * Device.Read.All
#   * BitLockerKey.Read.All
#
# Input  : CSV file containing Entra ID Device Object IDs
# Output : CSV reports for successful retrievals and errors
#
# Author : Mohamed Umar Farook
# =====================================================================


# -----------------------------
# File Paths and Variables
# -----------------------------

# Path to input CSV file containing Entra ID Device Object IDs
$CsvPath    = "D:\PS Scrips\BitLocker\Testing.csv"

# Timestamp used to generate unique output file names
$DateStamp  = (Get-Date).ToString('dd-MM-yyyy_HH-mm')

# Output file paths for successful BitLocker key retrievals
$ExportPath = "<Export-Path>-$DateStamp.csv"

# Output file path for error summary in CSV format
$ErrorCsv   = "<Export-Path>-$DateStamp.csv"

# Output file path for detailed error logging in text format
$ErrorLog   = "<Export-Path>-$DateStamp.txt"


# -----------------------------
# Connect to Microsoft Graph
# -----------------------------

# Authenticate to Microsoft Graph with required delegated permissions
Connect-MgGraph -Scopes "Device.Read.All","BitLockerKey.Read.All"


# -----------------------------
# Import Device List
# -----------------------------

# Import device object IDs from CSV
$devices       = Import-Csv -Path $CsvPath

# Array to store successful BitLocker key retrieval results
$results       = @()

# Array to store error and exception details
$errorResults  = @()


# -----------------------------
# Process Each Device
# -----------------------------

foreach ($device in $devices) {

    # Extract Entra ID Device Object ID from CSV
    $objectId = $device.DeviceID

    # Validate presence of DeviceID in CSV row
    if ([string]::IsNullOrWhiteSpace($objectId)) {

        # Log missing DeviceID scenario
        Add-Content -Path $ErrorLog `
            -Value "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') - Missing DeviceID in CSV row."

        # Capture error details for CSV export
        $errorResults += [PSCustomObject]@{
            DeviceName    = "N/A"
            EntraObjectId = "Missing"
            ErrorMessage  = "Missing DeviceID in CSV row."
        }
        continue
    }

    Write-Host "Processing Device Object ID: $objectId"

    try {
        # -----------------------------
        # Retrieve Device Information
        # -----------------------------

        # Fetch Entra ID device object details
        $deviceInfo = Get-MgDevice -DeviceId $objectId -ErrorAction Stop

        # Device display name
        $deviceName = $deviceInfo.DisplayName

        # Hardware device ID used to correlate BitLocker keys
        $hardwareId = $deviceInfo.DeviceId


        # -----------------------------
        # Retrieve BitLocker Recovery Keys
        # -----------------------------

        # Query BitLocker recovery keys associated with the device
        $bitlockerKeys = Get-MgInformationProtectionBitlockerRecoveryKey `
            -Filter "deviceId eq '$hardwareId'"

        if ($bitlockerKeys) {
            foreach ($key in $bitlockerKeys) {

                # Translate volume type enum to readable text
                switch ($key.VolumeType) {
                    1 { $volumeTypeText = "OperatingSystemVolume" }
                    2 { $volumeTypeText = "FixedDataVolume" }
                    3 { $volumeTypeText = "RemovableDataVolume" }
                    4 { $volumeTypeText = "UnknownFutureValue" }
                    default { $volumeTypeText = "Unknown" }
                }

                # Record successful BitLocker key details
                $results += [PSCustomObject]@{
                    DeviceName        = $deviceName
                    EntraObjectId     = $objectId
                    HardwareDeviceId  = $hardwareId
                    BitLockerKeyId    = $key.Id
                    DriveType         = $volumeTypeText
                    BackedUpDate      = $key.CreatedDateTime
                }
            }
        }
        else {
            # -----------------------------
            # Handle Missing BitLocker Keys
            # -----------------------------

            # Capture devices with no BitLocker recovery keys found
            $errorResults += [PSCustomObject]@{
                DeviceName    = $deviceName
                EntraObjectId = $objectId
                ErrorMessage  = "No BitLocker key found"
            }

            # Log missing key scenario to text file
            Add-Content -Path $ErrorLog `
                -Value "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') - No BitLocker key found for DeviceID ${objectId}"
        }
    }
    catch {
        # -----------------------------
        # Exception Handling
        # -----------------------------

        # Capture API or permission-related errors
        $errorResults += [PSCustomObject]@{
            DeviceName    = if ($deviceName) { $deviceName } else { "NoDeviceName" }
            EntraObjectId = $objectId
            ErrorMessage  = $_.Exception.Message
        }

        # Write detailed error information to log file
        Add-Content -Path $ErrorLog `
            -Value "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') - Error for DeviceID ${objectId}: $($_.Exception.Message)"
    }
}


# -----------------------------
# Export Results
# -----------------------------

# Export successful BitLocker key retrievals
$results | Export-Csv -Path $ExportPath -NoTypeInformation -Encoding UTF8

# Export error summary for failed or missing data
$errorResults | Export-Csv -Path $ErrorCsv -NoTypeInformation -Encoding UTF8


# -----------------------------
# Completion Messages
# -----------------------------

Write-Host "BitLocker key information exported to $ExportPath"
Write-Host "Error summary exported to $ErrorCsv"
Write-Host "Detailed error log exported to $ErrorLog"
