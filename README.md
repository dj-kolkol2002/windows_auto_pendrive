# Windows 11 USB Auto Installer 🪟💿

This project generates an `autounattend.xml` answer file for an unattended Windows 11 installation in UEFI mode. The configuration uses Polish regional settings, creates a local administrator account, and erases the selected target disk before installing Windows.

<p align="center">
  <a href="https://learn.microsoft.com/powershell/"><img src="https://img.shields.io/badge/PowerShell-5.1%2B-5391FE?style=flat-square&logo=powershell&logoColor=white" alt="PowerShell 5.1 or later"></a>
  <a href="https://www.microsoft.com/software-download/windows11"><img src="https://img.shields.io/badge/Platform-Windows%2011-0078D4?style=flat-square&logo=windows11&logoColor=white" alt="Windows 11"></a>
  <a href="https://uefi.org/specifications"><img src="https://img.shields.io/badge/Boot-UEFI-4C8CBF?style=flat-square" alt="UEFI boot"></a>
  <a href="https://rufus.ie/"><img src="https://img.shields.io/badge/Media-Bootable%20USB-2376BC?style=flat-square&logo=usb&logoColor=white" alt="Bootable USB"></a>
  <a href="https://learn.microsoft.com/windows-hardware/manufacture/desktop/windows-setup-automation-overview?view=windows-11"><img src="https://img.shields.io/badge/Setup-Autounattend%20XML-2D6DB5?style=flat-square&logo=xml&logoColor=white" alt="Unattended Windows Setup XML"></a>
  <img src="https://img.shields.io/badge/Status-Prototype-f59e0b?style=flat-square" alt="Prototype">
</p>

> [!CAUTION]
> The generated answer file sets `WillWipeDisk` to `true`. Windows Setup will erase every partition on the configured disk without asking again. Verify the disk number and test the complete process in a disposable virtual machine before using it on a real computer.

## Table of Contents

- [Features](#features)
- [Workflow](#workflow)
- [Requirements](#requirements)
- [Quick Start](#quick-start)
- [Operator Guide](#operator-guide)
- [Security](#security)
- [Troubleshooting](#troubleshooting)
- [Project Structure](#project-structure)
- [Current Limitations](#current-limitations)
- [License and Distribution](#license-and-distribution)

## Features

- Generates an unattended Windows Setup answer file for Windows 11 x64.
- Configures Polish language, locale, and keyboard settings.
- Creates a local administrator account with a password entered at generation time.
- Configures the Central European time zone.
- Creates EFI, Microsoft Reserved, and Windows partitions on the selected disk.
- Requires an explicit typed confirmation before generating a destructive answer file.
- Refuses to overwrite an existing output file.
- Ignores the generated `build/` directory in Git.

## Workflow

1. Prepare a bootable Windows 11 USB drive from an official ISO.
2. Run `New-AutoInstall.ps1` and provide the target disk ID and Windows image index.
3. Confirm the destructive disk operation by typing the exact confirmation phrase.
4. Enter the local account name and password when prompted.
5. Copy `build/autounattend.xml` to the root of the Windows installation USB drive.
6. Boot the target computer from the USB drive in UEFI mode.
7. Windows Setup erases the selected disk, installs the selected image, and applies the configured settings.

The confirmation in the script only protects answer-file generation. It does not add a confirmation prompt to Windows Setup.

## Requirements

### Build workstation

- Windows with PowerShell 5.1 or later.
- An official Windows 11 ISO.
- Rufus or another trusted tool for creating bootable Windows installation media.

### Target computer

- Windows 11-compatible x64 hardware and UEFI boot support.
- A USB port and a bootable installation USB drive.
- A verified backup of every disk that must be preserved.

### Windows image

The `ImageIndex` must match an edition present in the ISO. To list the available editions, mount the ISO and run the applicable command in an elevated PowerShell or Command Prompt:

```powershell
dism /Get-WimInfo /WimFile:D:\sources\install.wim
```

Replace `D:` with the mounted ISO drive letter. If the image uses `install.esd`, use that filename instead.

## Quick Start

1. Download an official Windows 11 ISO.
2. Create a bootable USB drive with Rufus. This process erases the USB drive.
3. Check the image index with `DISM /Get-WimInfo` as described above.
4. On the PowerShell workstation, open the project directory and run the generator. For example:

   ```powershell
   .\New-AutoInstall.ps1 -DiskId 0 -ImageIndex 6
   ```

5. Read the warning, verify the disk ID, and type the requested confirmation phrase exactly.
6. Enter a local account name and a password of at least 12 characters. Enter the password again when prompted.
7. Copy `build\autounattend.xml` to the root of the bootable USB drive, next to its `boot` and `sources` directories.
8. Boot the target computer from that USB drive in UEFI mode.

The example values `DiskId 0` and `ImageIndex 6` are not universal. Determine the correct values for the target computer and ISO before generating the answer file.

## Operator Guide

### Disk selection

`DiskId` is the Windows Setup disk number on the target computer, not the USB drive letter. Disk numbering depends on the hardware and on which drives are connected. In Windows PE, inspect disks with:

```text
diskpart
list disk
```

Identify the target by its capacity and, where possible, disconnect other internal or external disks that must not be changed. Do not rely on the default disk ID. Check the disk mapping again in the exact environment that will run Windows Setup.

### Image selection

`ImageIndex` selects the Windows edition from `install.wim` or `install.esd`. Use the index reported by DISM for the ISO being installed. An incorrect index can select the wrong edition or prevent setup from continuing.

### Generated account and settings

The script prompts for a local account name and password. The account is added to the local `Administrators` group; it is not the built-in Windows account named `Administrator`. The answer file also configures Polish locale and keyboard settings and the `Central European Standard Time` time zone.

## Security

- The answer file contains the local account password in plain text because Windows Setup requires it in the unattended configuration.
- Protect the USB drive and generated file. Do not commit or share `autounattend.xml`.
- After installation, delete `autounattend.xml` from the USB drive and remove the local `build/` directory.
- The generator's typed confirmation does not prevent a later unattended wipe. The answer file itself is destructive.
- Disconnect disks that are not installation targets whenever possible, and verify the selected disk immediately before booting the installer.
- Test the answer file and disk layout in a disposable VM. Validate the XML with Windows System Image Manager from the Windows ADK before production use.

## Troubleshooting

### The generated XML selects the wrong Windows edition

Run `DISM /Get-WimInfo` against the ISO's actual `install.wim` or `install.esd`, then regenerate the file with the correct `-ImageIndex`.

### Windows Setup targets the wrong disk

Stop before proceeding if setup reports an unexpected disk or partition layout. Re-check disk numbering on the target computer, disconnect other drives, and regenerate the answer file with the verified `-DiskId`.

### The answer file is not applied

- Confirm the filename is exactly `autounattend.xml`.
- Confirm the file is in the root of the bootable USB drive, not inside `sources`.
- Confirm that the USB media boots in UEFI mode and contains a compatible Windows 11 image.
- Validate the XML with Windows System Image Manager and review Windows Setup logs if setup reports an error.

### The script cannot be run

Run the script from PowerShell in the project directory. If Windows blocks script execution, follow your organization's PowerShell execution policy; do not lower machine-wide security settings just to run this generator.

## Project Structure

```text
.
├── .gitignore
├── New-AutoInstall.ps1
├── README.md
└── build/                 # Generated output; ignored by Git
    └── autounattend.xml   # Contains the local account password
```

## Current Limitations

- The answer file targets one fixed disk ID; it does not identify a disk by model, serial number, or capacity.
- The selected disk is wiped without a confirmation during Windows Setup.
- The generated password is stored as plain text in the answer file.
- The generator does not create bootable USB media or download Windows images.
- The generator does not automatically determine the correct Windows image index.
- Windows 11 OOBE behavior and unattended setup support can vary by release and image edition.
- The XML should be validated with Windows System Image Manager and tested in a virtual machine before real deployment.

## License and Distribution

No license file is currently included. Add an explicit license before distributing this project outside its owner or organization.