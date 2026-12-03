---
title: Print
---

# `print` Command

Print the contents of a RIM, CoRIM, or CoSWID tag to the command line.

For a signed COSE object, use `-r cose` to inspect its signature envelope. To inspect a CoSWID payload, first extract it with [`get`](get.md), then use `-r coswid`. The `corim_comid` print mode also displays the COSE envelope.

## Usage

```shell
rim print -r <string> -i <file>
```

## Parameters

| Parameter                    | Description                                 | Required | Type   |
|------------------------------|---------------------------------------------|----------|--------|
| `-r`, `--rim-type`           | Specifies the [RIM type](../RIMs/index.md). | Yes      | String |
| `-i`, `--in`                 | Specifies the input file to print.          | Yes      | File   |

## Examples

!!! example "Before Starting"
    After [installation](../getting-started/setup.md#installation), prepare your terminal:
    === "Linux"
        Change into the installed `data` directory:

        ```shell
        cd /opt/rimtool/data
        ```
    === "Windows"
        Double-click the **rim-tool** desktop shortcut to open PowerShell in the installation directory. Run the examples from that directory.

Print a [TCG PC Client Base RIM](../RIMs/tcg-pc-client-rim.md):

=== "Linux"
    ```shell
    rim print -r pcrim --in pcrim/laptop.default.1.swidtag
    ```
=== "Windows"
    ```powershell
    rim print -r pcrim --in data\pcrim\laptop.default.1.swidtag
    ```

Print a [CoRIM](../RIMs/corim.md) containing a CoMID:

=== "Linux"
    ```shell
    rim print -r corim_comid --in corim/corim_1.signed.corim.cose
    ```
=== "Windows"
    ```powershell
    rim print -r corim_comid --in data\corim\corim_1.signed.corim.cose
    ```
