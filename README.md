# BitLocker Key Presence Validation using Microsoft Entra ID

## Overview

This repository contains a PowerShell automation script that retrieves and validates the presence of **BitLocker recovery keys** for Windows devices registered in **Microsoft Entra ID** (Azure AD). The script uses **Microsoft Graph PowerShell** to query device information and associated BitLocker recovery key metadata.

The primary goal of this script is to help **Endpoint Security**, **SOC**, and **IT Compliance** teams:

* Verify whether BitLocker recovery keys are successfully backed up to Entra ID
* Identify devices missing recovery keys
* Generate audit-ready reports for compliance and troubleshooting

---

## Key Use Cases

* BitLocker compliance validation
* Security audits and investigations
* Incident response (lost/stolen device scenarios)
* Endpoint security posture assessment
* Entra ID / Intune operational reporting

---

## Script Summary

**Script Name:** `Get-BitLockerKeyPresence-Entra.ps1`

The script performs the following high-level actions:

1. Authenticates to Microsoft Graph
2. Reads Entra ID device object IDs from a CSV file
3. Retrieves device metadata from Entra ID
4. Queries BitLocker recovery key information
5. Captures key presence, drive type, and backup timestamp
6. Logs errors and missing keys
7. Exports results into structured CSV reports

---

## Prerequisites

### PowerShell Requirements

* Windows PowerShell 5.1 or PowerShell 7+
* Microsoft.Graph PowerShell module installed

```powershell
Install-Module Microsoft.Graph -Scope CurrentUser
```

### Required Microsoft Graph Permissions

The signed-in account must have the following **delegated permissions**:

* `Device.Read.All`
* `BitLockerKey.Read.All`

> **Note:** Admin consent is required for BitLocker recovery key access.

---

## Input CSV Format

The script expects a CSV file containing **Entra ID Device Object IDs**.

### Devices.csv

```csv
DeviceID
9c1f5e8a-3d72-4b1f-8a22-123456789abc
f1b8a3d4-9c22-4e18-9d7b-abcdef123456
```

### CSV Rules

* Header must be exactly `DeviceID`
* Values must be Entra ID **Device Object IDs** (not Intune IDs)
* One device per row
* No additional columns

---

## Authentication Flow

The script connects to Microsoft Graph using:

```powershell
Connect-MgGraph -Scopes "Device.Read.All","BitLockerKey.Read.All"
```

This establishes a delegated Graph session and allows the script to retrieve device and BitLocker recovery key data.

---

## Code Walkthrough

### 1. Path and Variable Initialization

The script initializes file paths for:

* Input CSV
* Output reports
* Error logs

A timestamp is appended to output files to prevent overwrites and support historical tracking.

---

### 2. Importing Devices

```powershell
$devices = Import-Csv -Path $CsvPath
```

The script reads device object IDs from the CSV file and prepares arrays to store results and errors.

---

### 3. Device Processing Loop

Each device is processed individually:

* Validates that `DeviceID` is present
* Logs missing IDs
* Continues processing remaining devices without stopping execution

This ensures resilience during large batch operations.

---

### 4. Retrieving Device Information

```powershell
Get-MgDevice -DeviceId <ObjectId>
```

The script retrieves:

* Device display name
* Hardware device ID (used to correlate BitLocker keys)

---

### 5. Retrieving BitLocker Recovery Keys

```powershell
Get-MgInformationProtectionBitlockerRecoveryKey -Filter "deviceId eq '<HardwareId>'"
```

The script queries BitLocker recovery key metadata associated with the device.

Captured attributes include:

* BitLocker recovery key ID
* Volume type (OS, Fixed, Removable)
* Key backup timestamp

> **Security Note:** The script does **not** export actual recovery key values.

---

### 6. Volume Type Translation

Numeric volume type values are converted into readable text:

* OperatingSystemVolume
* FixedDataVolume
* RemovableDataVolume

This improves report readability for auditors and security teams.

---

### 7. Error Handling and Logging

The script handles:

* Missing Device IDs
* Devices with no BitLocker keys
* API, permission, or connectivity errors

Errors are written to:

* CSV error report
* Detailed timestamped text log

This dual logging approach supports both automated review and manual troubleshooting.

---

## Output Files

### 1. BitLocker-Keys-<timestamp>.csv

Contains successful BitLocker key metadata:

* Device name
* Entra ID object ID
* Hardware device ID
* BitLocker key ID
* Drive type
* Backup date

---

### 2. BitLockerKeyErrors-<timestamp>.csv

Contains devices where:

* Device ID was missing
* BitLocker key was not found
* API call failed

---

### 3. BitLockerKeyErrors-<timestamp>.txt

Detailed chronological log for troubleshooting and audit trails.

---

## Security Considerations

* Recovery key **values are never exposed**
* Script requires elevated Graph permissions
* Access should be restricted to authorized security administrators

---

## Limitations

* Uses delegated authentication (interactive login)
* Requires admin consent for BitLocker permissions
* Depends on Entra ID device registration accuracy

---

## Ideal Audience

* Endpoint Security Engineers
* SOC Analysts
* Intune / Entra ID Administrators
* Compliance & Audit Teams

---

## License

This project is provided for internal automation and learning purposes. Add a license if publishing publicly.

---

## Author

**Mohamed Umar Farook S**

---
