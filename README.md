# LiveOffsetPatcher

![LiveOffsetPatcher UI](assets/image.png)

A flexible live patching tool for iOS applications, allowing you to modify memory offsets on-the-fly with a user-friendly interface.

## Features

- **Live Memory Patching:** Apply patches to memory without restarting the application.
- **Multiple Patch Types:** Supports both raw hexadecimal bytes and ARM64 assembly instructions.
- **Persistent Patches:** Your patch configurations are saved and can be automatically applied on app launch.

## How to Use

1.  **Open the Menu:** Use three fingers to swipe down on the screen to open the LiveOffsetPatcher menu.
2.  **Add a Patch:** Tap on "Add New Patch".
3.  **Configure the Patch:**
    - **Target:** Select the binary to patch (e.g., the main executable or a framework like UnityFramework).
    - **Offset:** Enter the memory offset you want to patch (e.g., `0x123456`).
    - **Value:** Enter the new value. This can be:
        - A hexadecimal string (e.g., `1F2003D5`).
        - ARM64 assembly instructions (e.g., `mov x0, #1; ret`).
4.  **Enable the Patch:** Toggle the switch next to the patch title to apply it.
5.  **View Disassembly:** The area below the offset/value inputs will show the original and new assembly instructions.

## Building

This project is built using [Theos](https://theos.dev/).

1.  Make sure you have Theos set up correctly.
2.  Run the `make.sh` script to build the project:
    ```sh
    ./make.sh
    ```
    This will produce packages for rootful, roothide, and rootless jailbreaks in the `packages` directory.

## Credits

-   **Capstone Engine:** For the powerful disassembly framework.
-   **Keystone Engine:** For the assembler framework.
-   **KittyMemory:** For the memory patching functionality.
