# MemView

A hexadecimal memory viewer and editor for the Commodore 64, written in 6502 assembly language.

![Edit Screen](./screen2.png)

## Overview

MemView is a utility that allows you to browse, examine, and edit the contents of your Commodore 64's memory in real-time. It displays memory contents in both hexadecimal and ASCII format, making it useful for debugging, reverse engineering, and understanding how programs use memory.

## Features

- **Hexadecimal Display**: View memory contents as hex bytes in an organized 8-column layout
- **ASCII Representation**: See the ASCII interpretation of memory bytes alongside hex values
- **Navigation Controls**: 
  - Arrow keys for moving through memory pages
  - Plus/minus keys for fine-grained navigation
  - 'G' command for jumping to specific addresses
- **Edit Memory**:
  - 'E' command for entering edit mode
  - Arrow keys for moving around memory on screen
  - See selected address and its current value on the status bar
  - Input hexadecimal values to edit selected address
  - 'R' command to JMP to and run from current selected address
  - Press return key to exit edit mode
- **Real-time Viewing**: Memory contents update dynamically
- **Clean Interface**: Simple, efficient display optimized for the C64's 40x25 screen

## Controls

| Key | Action |
|-----|--------|
| ← → | Move up/down by one row |
| ↑ ↓ | Move up/down by one screen |
| + - | Move forwards/backwards by 1 byte |
| G | Go to address (prompts for input) |
| E | Edit byte (← → ↑ ↓ to move then enter hex value) |
| Q | Quit program |
| F1 | Show help message |
| F3 | Toggle LORAM (A000-BFFF) |

## Technical Details

- **Language**: 6502 Assembly (KickAssembler syntax)
- **Target**: Commodore 64
- **Memory Usage**: Minimal footprint, uses zero page locations $C9, $CA, $D1, $D2, $FB, and $FC
- **Screen Mode**: Standard text mode (40x25 characters)

## Example

Press `E` to enter edit mode and input the following bytes at a writable memory location (e.g., $C000):

``` EE 20 D0 60 ```

Move the cursor back to the first byte and press `R` to run the code you just entered.

You could also press enter to exit edit mode and `Q` to quit the program, then type `SYS 828` to execute your code (if you put the first byte at $033C).

    EE 20 D0  ; INC $D020 (Set border colour)
    60        ; RTS

Try changing the $20 to a $21.
