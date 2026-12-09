---
title: Getting Started
---

# Getting Started

This tutorial walks you through creating a test PC Client RIM bundle using the `quick_pcrim` helper. The bundle can also be used with HIRS for testing firmware validation. 

The script captures a TPM event log, fills in the device's manufacturer and model, generates test signing certificates, and creates and verifies the bundle.

## Before Starting

- Install the `RIM-Tool`.

!!! tip "Need to install the tool?"

    Follow [Setup](setup.md#installation) to install on Linux or Windows, then return here to create your first bundle.

=== "Linux"
    ```text
    - Have Bash, OpenSSL, `jq`, and `uuidgen` available.
    - Ensure the Linux device has readable manufacturer/model information under `/sys/devices/virtual/dmi/id/`.
    - Have a readable TPM event log at `/sys/kernel/security/tpm0/binary_bios_measurements`, or supply an existing event log (see below)
     The script requires root privileges to read device information and write its output under `/opt/rimtool/data/local/`.
    ```
=== "Windows"
    ```text
    - Have OpenSSL avialable
    ```

## Create the Test Bundle

Run the following to create the test bundle:

=== "Linux"
    ```bash
    sudo bash /opt/rimtool/scripts/linux/quick_pcrim.sh
    ```
=== "Windows"
    Navigate to the RIM-Tool directory (user specified during install)
    ```text
    .\quick_pcrim.ps1
    ```

!!! info

    If your installed package on Linux predates these instructions, use the updated helper from this repository's root instead: `sudo bash scripts/linux/quick_pcrim.sh`. The tool and sample data must still be installed.

On success, verification reports a confirmed Support RIM hash and finishes with:

```text
Overall base RIM validation passed.
Signature verified :-)
```

### Use an Existing Event Log

To optionally use an existing event log instead of capturing the current device's log, supply its absolute path. Keep this input outside `/opt/rimtool/data/local/`, where the helper replaces its previous output:

=== "Linux"
    ```bash
    sudo bash /opt/rimtool/scripts/linux/quick_pcrim.sh -l /absolute/path/to/event-log.bin
    ```
=== "Windows"
    ```text
    quick_pcrim.ps1 -l \absolute\path\to\ event-log.bin
    ```
The script still uses the current device's manufacturer and model.  Use `--help` for options or `-v` for more output.

## Results

=== "Linux"
    ```text
    The output directory is `/opt/rimtool/data/local/`. 
    See table below for contents:
     
    PKI:
     `RIM_Test_RSA_Root.pem`:  Test root CA certificate. 
     `RIM_Test_Signer.pem`:  Test signer certificate embedded in the Base RIM. 

    ```
=== "Windows"
    ```text
    The output directory is the same directory as the script.
    see table below for contents.
    
    PKI contents are under the pki folder contains:
    `pki/cert_chain.pem` : Certificate chain used to verify the Base RIM.
    `rootca.crt`:  Root CA Certificate used to create the subCA.
    `subCA.crt`: Intemediate CA used to create the signing cert.
    `signing.crt`:  Certificate used to verify the Base RIM.

    tmp folder contents:
    `rim_fields.json`:  Modified configuration populated for the device. 
    *.log            :  newest event log foundo on the system
    ```

Output directory contents after success:

| File | Purpose |
|---|---|
| `<manufacturer>.<model>.1.swidtag` | Signed Base RIM describing the reference data. |
| `<manufacturer>.<model>.1.rimel` | Support RIM containing the copied event log. |
| `rim_fields.json` | Configuration file. |

!!! Warning "Running Again"

    The directory also contains private keys used to create the test certificates. Repeating the command replaces the bundle and configuration while reusing existing certificates and keys; save any earlier results you need first.

## HIRS Support

You can use the Base RIM, Support RIM, and test certificate chain with [HIRS :fontawesome-solid-external-link:](https://github.com/nsacyber/HIRS) firmware validation. Follow the HIRS documentation's [Getting Started :fontawesome-solid-external-link:](https://nsacyber.github.io/HIRS/started/) instructions to configure validation and provide the files. For support across HIRS versions and RIM formats, see [Compatibility](../about.md#compatibility).

This bundle records the selected event log as a test baseline. Successful bundle verification checks its signature, certificate chain, and referenced file hash. Note that this remains a test, which does not establish device trustworthiness.

To customize the bundle or use another format, choose a [RIM format](../RIMs/index.md) and prepare its [configuration file](../RIMs/configuration-files.md). See the [command reference](../reference/index.md) for more options and examples.
