---
title: Get
---

# `get` Command

Retrieves the payload from a signed object and saves the contents to a file.

This command extracts the payload without verifying its signature. Use [`verify`](verify.md) to check the signature.

!!! note

    `get` is only compatible with signed COSE objects at present. See [RIM Types](../RIMs/index.md) for details.

## Usage

```shell
rim get -r <string> -i <file> -o <file>
```

## Parameters

| Parameter           | Description                                         | Required | Type   |
|---------------------|-----------------------------------------------------|----------|--------|
| `-r`, `--rim-type`  | Specifies the [RIM type](../RIMs/index.md).         | Yes      | String |
| `-i`, `--in`        | The signed input file to retrieve the payload from. | Yes      | File   |
| `-o`, `--out`       | The output file to write the payload to.            | Yes      | File   |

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

Retrieve a payload from a signed [CoRIM](../RIMs/corim.md):

=== "Linux"
    ```shell
    rim get -r corim_comid --in corim/corim_1.signed.corim.cose --out ~/corim_1.corim.cose
    ```
=== "Windows"
    ```powershell
    rim get -r corim_comid --in data\corim\corim_1.signed.corim.cose --out $HOME\corim_1.corim.cose
    ```

Retrieve a payload from a signed [CoSWID tag](../RIMs/coswid.md):

=== "Linux"
    ```shell
    rim get -r coswid --in coswid/coswid_rim_1.signed.coswid.cose --out ~/coswid_rim_1.coswid
    ```
=== "Windows"
    ```powershell
    rim get -r coswid --in data\coswid\coswid_rim_1.signed.coswid.cose --out $HOME\coswid_rim_1.coswid
    ```
